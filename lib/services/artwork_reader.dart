import 'dart:io';
import 'dart:typed_data';

/// Reads the artwork that is embedded *inside* an audio file.
///
/// Android's MediaStore usually exposes embedded art through
/// `on_audio_query`, but that depends on the media scanner having indexed the
/// file and on the album id being present. Files copied over USB, files on an
/// SD card, and files whose tags were edited after the last scan frequently
/// come back with no artwork at all.
///
/// This reader goes straight to the bytes, so a track always shows its own
/// cover even when the media database has nothing for it. It understands the
/// three container families that actually carry covers in the wild:
///
///   * **ID3v2** (`.mp3`) — `APIC` frames (v2.3 / v2.4) and `PIC` (v2.2)
///   * **FLAC** — `PICTURE` metadata blocks
///   * **MP4 / M4A / M4B** — the `covr` atom inside `moov.udta.meta.ilst`
///
/// Everything is defensive: a malformed tag returns `null` instead of throwing,
/// and the caller falls back to a generated placeholder.
class ArtworkReader {
  ArtworkReader._();

  /// Upper bound on how much of a file is read while hunting for a cover.
  /// Covers are normally a few hundred KB; this keeps a 200 MB audiobook from
  /// being pulled into memory.
  static const int _maxScan = 24 * 1024 * 1024;

  static Future<Uint8List?> read(String path) async {
    RandomAccessFile? raf;
    try {
      final File file = File(path);
      if (!await file.exists()) return null;

      raf = await file.open();
      final int length = await raf.length();
      if (length < 16) return null;

      final Uint8List head = await raf.read(16);
      await raf.setPosition(0);

      // ID3v2 tag at the very start (mp3, and some aac/flac hybrids).
      if (head.length >= 3 && head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33) {
        final Uint8List? art = await _readId3(raf, length);
        if (art != null) return art;
      }

      // Native FLAC stream marker.
      if (head.length >= 4 &&
          head[0] == 0x66 &&
          head[1] == 0x4C &&
          head[2] == 0x61 &&
          head[3] == 0x43) {
        final Uint8List? art = await _readFlac(raf, length);
        if (art != null) return art;
      }

      // MP4 family: the cover lives in an atom tree, not a tag block.
      final String ext = _extension(path);
      if (const <String>{'m4a', 'm4b', 'mp4', 'aac', 'alac', 'm4p'}.contains(ext)) {
        final Uint8List? art = await _readMp4(raf, length);
        if (art != null) return art;
      }

      // Last resort: an ID3 tag that does not start at byte 0 (some rippers
      // prepend padding). Only worth trying for the formats that use ID3.
      if (const <String>{'mp3', 'aac', 'wav', 'aiff', 'aif'}.contains(ext)) {
        final Uint8List? art = await _scanForId3(raf, length);
        if (art != null) return art;
      }

      return null;
    } catch (_) {
      return null;
    } finally {
      try {
        await raf?.close();
      } catch (_) {
        // Closing a file that was never opened is not an error worth surfacing.
      }
    }
  }

  // ---------------------------------------------------------------------------
  // ID3v2
  // ---------------------------------------------------------------------------
  static Future<Uint8List?> _readId3(RandomAccessFile raf, int fileLength) async {
    await raf.setPosition(0);
    final Uint8List header = await raf.read(10);
    if (header.length < 10) return null;

    final int major = header[3];
    if (major < 2 || major > 4) return null;

    final int tagSize = _syncSafe(header, 6);
    if (tagSize <= 0) return null;

    final int bodyLength = tagSize.clamp(0, _maxScan);
    final Uint8List body = await raf.read(bodyLength);
    if (body.isEmpty) return null;

    return _parseId3Frames(body, major);
  }

  static Future<Uint8List?> _scanForId3(RandomAccessFile raf, int fileLength) async {
    final int window = fileLength < 256 * 1024 ? fileLength : 256 * 1024;
    await raf.setPosition(0);
    final Uint8List buf = await raf.read(window);
    for (int i = 1; i + 10 < buf.length; i++) {
      if (buf[i] == 0x49 && buf[i + 1] == 0x44 && buf[i + 2] == 0x33) {
        final int major = buf[i + 3];
        if (major < 2 || major > 4) continue;
        final int size = _syncSafe(buf, i + 6);
        if (size <= 0) continue;
        final int start = i + 10;
        final int end = (start + size).clamp(0, buf.length);
        if (end - start < 20) continue;
        final Uint8List? art =
            _parseId3Frames(Uint8List.sublistView(buf, start, end), major);
        if (art != null) return art;
      }
    }
    return null;
  }

  static Uint8List? _parseId3Frames(Uint8List body, int major) {
    int pos = 0;

    while (pos < body.length) {
      if (major == 2) {
        if (pos + 6 > body.length) break;
        final String id = _ascii(body, pos, 3);
        if (id.trim().isEmpty || !_isFrameId(id)) break;
        final int size = (body[pos + 3] << 16) | (body[pos + 4] << 8) | body[pos + 5];
        pos += 6;
        if (size <= 0 || pos + size > body.length) break;
        if (id == 'PIC') {
          final Uint8List? art = _parsePic(body, pos, size);
          if (art != null) return art;
        }
        pos += size;
      } else {
        if (pos + 10 > body.length) break;
        final String id = _ascii(body, pos, 4);
        if (id.trim().isEmpty || !_isFrameId(id)) break;
        final int size = major == 4
            ? _syncSafe(body, pos + 4)
            : (body[pos + 4] << 24) |
                (body[pos + 5] << 16) |
                (body[pos + 6] << 8) |
                body[pos + 7];
        pos += 10;
        if (size <= 0 || pos + size > body.length) break;
        if (id == 'APIC') {
          final Uint8List? art = _parseApic(body, pos, size);
          if (art != null) return art;
        }
        pos += size;
      }
    }
    return null;
  }

  /// `APIC`: encoding(1) mime\0 type(1) description\0 data
  static Uint8List? _parseApic(Uint8List b, int start, int size) {
    final int end = start + size;
    if (start + 4 > end) return null;

    final int encoding = b[start];
    int p = start + 1;

    // MIME type is always Latin-1, NUL terminated.
    final int mimeEnd = _indexOfByte(b, 0x00, p, end);
    if (mimeEnd < 0) return null;
    p = mimeEnd + 1;

    if (p >= end) return null;
    p += 1; // picture type

    // Description is terminated by a NUL of the frame's encoding width.
    if (encoding == 1 || encoding == 2) {
      // UTF-16: two zero bytes, aligned to the string start.
      while (p + 1 < end) {
        if (b[p] == 0x00 && b[p + 1] == 0x00) {
          p += 2;
          break;
        }
        p += 2;
      }
    } else {
      final int descEnd = _indexOfByte(b, 0x00, p, end);
      if (descEnd < 0) return null;
      p = descEnd + 1;
    }

    if (p >= end) return null;
    return _imageSlice(b, p, end);
  }

  /// `PIC` (ID3v2.2): encoding(1) format(3) type(1) description\0 data
  static Uint8List? _parsePic(Uint8List b, int start, int size) {
    final int end = start + size;
    if (start + 5 > end) return null;

    final int encoding = b[start];
    int p = start + 1 + 3; // skip encoding + 3-char image format
    p += 1; // picture type

    if (encoding == 1 || encoding == 2) {
      while (p + 1 < end) {
        if (b[p] == 0x00 && b[p + 1] == 0x00) {
          p += 2;
          break;
        }
        p += 2;
      }
    } else {
      final int descEnd = _indexOfByte(b, 0x00, p, end);
      if (descEnd < 0) return null;
      p = descEnd + 1;
    }

    if (p >= end) return null;
    return _imageSlice(b, p, end);
  }

  // ---------------------------------------------------------------------------
  // FLAC
  // ---------------------------------------------------------------------------
  static Future<Uint8List?> _readFlac(RandomAccessFile raf, int fileLength) async {
    await raf.setPosition(4); // skip "fLaC"

    int guard = 0;
    while (guard++ < 64) {
      final Uint8List h = await raf.read(4);
      if (h.length < 4) return null;

      final bool last = (h[0] & 0x80) != 0;
      final int type = h[0] & 0x7F;
      final int size = (h[1] << 16) | (h[2] << 8) | h[3];

      if (type == 6) {
        // PICTURE block.
        final Uint8List block = await raf.read(size.clamp(0, _maxScan));
        return _parseFlacPicture(block);
      }

      if (size > 0) await raf.setPosition(await raf.position() + size);
      if (last) return null;
    }
    return null;
  }

  static Uint8List? _parseFlacPicture(Uint8List b) {
    int p = 0;
    if (b.length < 8) return null;

    p += 4; // picture type
    if (p + 4 > b.length) return null;
    final int mimeLen = _u32be(b, p);
    p += 4;
    if (p + mimeLen > b.length) return null;
    p += mimeLen;

    if (p + 4 > b.length) return null;
    final int descLen = _u32be(b, p);
    p += 4;
    if (p + descLen > b.length) return null;
    p += descLen;

    p += 16; // width, height, depth, colours
    if (p + 4 > b.length) return null;

    final int dataLen = _u32be(b, p);
    p += 4;
    if (dataLen <= 0 || p + dataLen > b.length) return null;

    return _imageSlice(b, p, p + dataLen);
  }

  // ---------------------------------------------------------------------------
  // MP4 / M4A
  // ---------------------------------------------------------------------------
  static Future<Uint8List?> _readMp4(RandomAccessFile raf, int fileLength) async {
    final int limit = fileLength < _maxScan ? fileLength : _maxScan;
    await raf.setPosition(0);
    final Uint8List buf = await raf.read(limit);
    if (buf.length < 8) return null;

    // Walk the top-level atoms looking for `moov`, then descend.
    int pos = 0;
    while (pos + 8 <= buf.length) {
      final int size = _u32be(buf, pos);
      final String type = _ascii(buf, pos + 4, 4);
      if (size < 8) break;
      final int end = (pos + size).clamp(0, buf.length);
      if (type == 'moov') {
        final Uint8List? art = _findCovr(buf, pos + 8, end);
        if (art != null) return art;
      }
      pos += size;
    }
    return null;
  }

  /// Recursively searches a container atom for `covr`.
  static Uint8List? _findCovr(Uint8List b, int start, int end) {
    int pos = start;
    while (pos + 8 <= end) {
      final int size = _u32be(b, pos);
      final String type = _ascii(b, pos + 4, 4);
      if (size < 8) return null;
      final int childEnd = (pos + size).clamp(0, end);

      if (type == 'covr') {
        return _parseCovr(b, pos + 8, childEnd);
      }

      // Containers worth descending into. `meta` has a 4-byte version/flags
      // header before its children, everything else starts immediately.
      const Set<String> containers = <String>{
        'udta', 'meta', 'ilst', 'trak', 'mdia', 'minf', 'stbl', 'moov',
      };
      if (containers.contains(type)) {
        final int inner = type == 'meta' ? pos + 12 : pos + 8;
        if (inner < childEnd) {
          final Uint8List? art = _findCovr(b, inner, childEnd);
          if (art != null) return art;
        }
      }
      pos += size;
    }
    return null;
  }

  /// `covr` holds one or more `data` atoms; the first is the front cover.
  static Uint8List? _parseCovr(Uint8List b, int start, int end) {
    int pos = start;
    while (pos + 8 <= end) {
      final int size = _u32be(b, pos);
      final String type = _ascii(b, pos + 4, 4);
      if (size < 8) return null;
      if (type == 'data') {
        // 4 bytes type indicator + 4 bytes locale, then the image.
        final int dataStart = pos + 16;
        final int dataEnd = (pos + size).clamp(0, end);
        if (dataStart < dataEnd) return _imageSlice(b, dataStart, dataEnd);
      }
      pos += size;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  /// Trims leading bytes that are not part of an image, so a stray tag byte
  /// never produces a corrupt `Image.memory`.
  static Uint8List? _imageSlice(Uint8List b, int start, int end) {
    int s = start;
    // Skip whitespace / NUL padding.
    while (s < end && (b[s] == 0x00 || b[s] == 0x0A || b[s] == 0x0D || b[s] == 0x20)) {
      s++;
    }
    if (end - s < 32) return null;

    // JPEG
    if (b[s] == 0xFF && b[s + 1] == 0xD8) {
      return Uint8List.sublistView(b, s, end);
    }
    // PNG
    if (b[s] == 0x89 && b[s + 1] == 0x50 && b[s + 2] == 0x4E && b[s + 3] == 0x47) {
      return Uint8List.sublistView(b, s, end);
    }
    // GIF
    if (b[s] == 0x47 && b[s + 1] == 0x49 && b[s + 2] == 0x46) {
      return Uint8List.sublistView(b, s, end);
    }
    // WebP (RIFF....WEBP)
    if (b[s] == 0x52 && b[s + 1] == 0x49 && b[s + 2] == 0x46 && b[s + 3] == 0x46) {
      return Uint8List.sublistView(b, s, end);
    }
    // BMP
    if (b[s] == 0x42 && b[s + 1] == 0x4D) {
      return Uint8List.sublistView(b, s, end);
    }
    return null;
  }

  static bool _isFrameId(String id) {
    for (int i = 0; i < id.length; i++) {
      final int c = id.codeUnitAt(i);
      final bool ok = (c >= 0x41 && c <= 0x5A) || (c >= 0x30 && c <= 0x39);
      if (!ok) return false;
    }
    return true;
  }

  static int _indexOfByte(Uint8List b, int value, int start, int end) {
    for (int i = start; i < end && i < b.length; i++) {
      if (b[i] == value) return i;
    }
    return -1;
  }

  static int _u32be(Uint8List b, int p) {
    if (p + 4 > b.length) return 0;
    return (b[p] << 24) | (b[p + 1] << 16) | (b[p + 2] << 8) | b[p + 3];
  }

  /// ID3 sizes are "syncsafe": 7 bits per byte, high bit always clear.
  static int _syncSafe(Uint8List b, int p) {
    if (p + 4 > b.length) return 0;
    return ((b[p] & 0x7F) << 21) |
        ((b[p + 1] & 0x7F) << 14) |
        ((b[p + 2] & 0x7F) << 7) |
        (b[p + 3] & 0x7F);
  }

  static String _ascii(Uint8List b, int start, int length) {
    final StringBuffer sb = StringBuffer();
    for (int i = start; i < start + length && i < b.length; i++) {
      sb.writeCharCode(b[i]);
    }
    return sb.toString();
  }

  static String _extension(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }
}
