// Tests for the embedded-artwork reader.
//
// These build real tag structures byte by byte (an ID3v2.3 APIC frame, an
// ID3v2.2 PIC frame and a FLAC PICTURE block) and check that the reader pulls
// the image out of them. That is the part of the artwork feature that can be
// verified without a device: the parsing, not the file system.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumina/services/artwork_reader.dart';

/// A minimal but structurally valid 1x1 PNG.
final Uint8List _png = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, // IDAT
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, // IEND
  0x42, 0x60, 0x82,
]);

Uint8List _syncSafe(int value) => Uint8List.fromList(<int>[
      (value >> 21) & 0x7F,
      (value >> 14) & 0x7F,
      (value >> 7) & 0x7F,
      value & 0x7F,
    ]);

Uint8List _u32(int value) => Uint8List.fromList(<int>[
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ]);

/// Builds an ID3v2.3 tag containing one APIC frame with [_png] as the image.
Uint8List _id3v23WithApic() {
  final List<int> mime = 'image/png'.codeUnits;
  final List<int> body = <int>[
    0x00, // text encoding: ISO-8859-1
    ...mime, 0x00, // mime type, NUL terminated
    0x03, // picture type: front cover
    0x00, // empty description, NUL terminated
    ..._png,
  ];

  final List<int> frame = <int>[
    ...'APIC'.codeUnits,
    ..._u32(body.length),
    0x00, 0x00, // flags
    ...body,
  ];

  return Uint8List.fromList(<int>[
    ...'ID3'.codeUnits,
    0x03, 0x00, // version 2.3.0
    0x00, // flags
    ..._syncSafe(frame.length),
    ...frame,
  ]);
}

/// Builds an ID3v2.2 tag containing one PIC frame.
Uint8List _id3v22WithPic() {
  final List<int> body = <int>[
    0x00, // encoding
    ...'PNG'.codeUnits, // 3-char image format
    0x03, // picture type
    0x00, // empty description
    ..._png,
  ];

  final List<int> frame = <int>[
    ...'PIC'.codeUnits,
    (body.length >> 16) & 0xFF,
    (body.length >> 8) & 0xFF,
    body.length & 0xFF,
    ...body,
  ];

  return Uint8List.fromList(<int>[
    ...'ID3'.codeUnits,
    0x02, 0x00,
    0x00,
    ..._syncSafe(frame.length),
    ...frame,
  ]);
}

/// Builds a FLAC stream: marker + STREAMINFO + PICTURE block.
Uint8List _flacWithPicture() {
  final List<int> mime = 'image/png'.codeUnits;
  final List<int> picture = <int>[
    ..._u32(3), // picture type: front cover
    ..._u32(mime.length),
    ...mime,
    ..._u32(0), // empty description
    ..._u32(1), ..._u32(1), // width, height
    ..._u32(24), ..._u32(0), // depth, colours
    ..._u32(_png.length),
    ..._png,
  ];

  // STREAMINFO (type 0, not last) with 34 zero bytes of payload.
  final List<int> streamInfo = <int>[0x00, 0x00, 0x00, 34, ...List<int>.filled(34, 0)];

  // PICTURE (type 6, last block).
  final List<int> pictureHeader = <int>[
    0x80 | 6,
    (picture.length >> 16) & 0xFF,
    (picture.length >> 8) & 0xFF,
    picture.length & 0xFF,
  ];

  return Uint8List.fromList(<int>[
    ...'fLaC'.codeUnits,
    ...streamInfo,
    ...pictureHeader,
    ...picture,
  ]);
}

Future<Uint8List?> _readBytes(Uint8List bytes, String name) async {
  final Directory dir = await Directory.systemTemp.createTemp('lumina_art_test');
  final File file = File('${dir.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  try {
    return await ArtworkReader.read(file.path);
  } finally {
    await dir.delete(recursive: true);
  }
}

void main() {
  group('ArtworkReader', () {
    test('extracts an APIC frame from an ID3v2.3 tag', () async {
      final Uint8List? art = await _readBytes(_id3v23WithApic(), 'track.mp3');
      expect(art, isNotNull);
      expect(art!.sublist(0, 8), _png.sublist(0, 8));
      expect(art.length, _png.length);
    });

    test('extracts a PIC frame from an ID3v2.2 tag', () async {
      final Uint8List? art = await _readBytes(_id3v22WithPic(), 'old.mp3');
      expect(art, isNotNull);
      expect(art!.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
    });

    test('extracts a PICTURE block from a FLAC stream', () async {
      final Uint8List? art = await _readBytes(_flacWithPicture(), 'track.flac');
      expect(art, isNotNull);
      expect(art!.length, _png.length);
    });

    test('returns null for a file with no artwork', () async {
      final Uint8List? art = await _readBytes(
        Uint8List.fromList(List<int>.filled(512, 0x41)),
        'plain.mp3',
      );
      expect(art, isNull);
    });

    test('returns null for a missing file instead of throwing', () async {
      final Uint8List? art = await ArtworkReader.read('/nope/missing.mp3');
      expect(art, isNull);
    });

    test('returns null for a truncated tag', () async {
      final Uint8List full = _id3v23WithApic();
      final Uint8List cut = Uint8List.sublistView(full, 0, 20);
      final Uint8List? art = await _readBytes(cut, 'cut.mp3');
      expect(art, isNull);
    });
  });
}
