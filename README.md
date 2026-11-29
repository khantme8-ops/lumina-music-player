# Lumina 🎧

**A professional offline music player built with Flutter, featuring a Liquid Glass UI.**

Lumina scans the audio files already on your device and plays them with a
glassmorphism interface — real backdrop blur, translucent gradients, hairline
borders, specular sheen and smooth, physical animations.

> **မြန်မာဘာသာ:** Lumina သည် device ထဲရှိ local audio ဖိုင်များကို scan လုပ်ပြီး
> Liquid Glass (glassmorphism) UI ဖြင့် ဖွင့်ပေးသော offline music player ဖြစ်သည်။
> APK ထုတ်လုပ်နည်းနှင့် တပ်ဆင်နည်းအပြည့်အစုံကို **[BUILD_GUIDE.md](BUILD_GUIDE.md)**
> တွင် ဖတ်ပါ။

---

## Features

- **Offline-first** — reads local audio (mp3, m4a, aac, flac, wav, ogg, opus, wma, aiff, alac, m4b). Nothing is uploaded or streamed.
- **Liquid Glass UI** — `BackdropFilter` blur, translucent gradient fills, gradient hairline borders and a top sheen on every panel.
- **Animated aurora backdrop** — three slowly drifting radial blobs that the glass panels actually refract.
- **Full player** — album art with breathing glow, draggable liquid seek bar, shuffle, repeat (off / all / one), and a slide-up queue sheet.
- **Mini player** — docked above the glass tab bar, expands into the full player.
- **Background playback** — lock-screen and notification controls via `just_audio_background`.
- **Albums, artists, search** — grid, detail view and instant filtering.
- **Settings** — library stats, playback toggles, artwork cache management.

## Download the APK

A real, installable release APK is built by GitHub Actions and published on
every push to `main`:

**https://github.com/khantme8-ops/lumina-music-player/releases/latest/download/app-release.apk**

- ~26.5 MB · package `com.lumina.lumina` · minSdk 21 · targetSdk 34
- ABIs: arm64-v8a, armeabi-v7a, x86, x86_64
- SHA-256: `94bbbd3ccdd1af8589fbfb252f5acd338591cfe2f6ef53d69a5d21956811f372` (changes on each rebuild)

Install steps are in **[BUILD_GUIDE.md](BUILD_GUIDE.md)**.

## Getting started

```bash
flutter pub get
flutter run
```

## Building the APK

### Option A — GitHub Actions (no local setup, recommended)

This repository ships a ready-made workflow at
[`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) that builds a
real, installable release APK in the cloud:

1. Open the **Actions** tab of this repository.
2. Select **Build APK** on the left, then press **Run workflow**.
3. Wait ~6–10 minutes, open the finished run and download the
   **`lumina-release-apk`** artifact — the zip contains `app-release.apk`.

Every successful build on `main` also refreshes the `apk-latest` release, so
`/releases/latest` always serves the newest APK. Pushing a tag such as `v1.1.0`
attaches the APK to that tag's release as well.

### Option B — build locally

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

Full step-by-step instructions (including how to install the APK on a phone)
are in **[BUILD_GUIDE.md](BUILD_GUIDE.md)**.

## Tech stack

| Package | Purpose |
|---|---|
| `just_audio` | Audio playback engine |
| `just_audio_background` | Lock-screen / notification controls |
| `on_audio_query` | Device media-store scanning |
| `permission_handler` | Runtime permissions |
| `provider` | State management |
| `palette_generator` | Colour extraction from artwork |

## Project structure

```
lib/
├── main.dart                  # entry point, background audio init
├── app.dart                   # MaterialApp + providers
├── theme/glass_theme.dart     # design tokens
├── models/song.dart           # Song, Album, ArtworkCache
├── services/                  # library scan + player engine
├── widgets/                   # glass surface, aurora, seek bar, buttons
└── screens/                  # home, library, player, albums, search, settings
```

## Permissions

Lumina requests audio/storage read access (to find your music), a foreground
service (for background playback) and notification access (for the media
notification). It never sends your data anywhere.

## License

MIT — see [LICENSE](LICENSE).
