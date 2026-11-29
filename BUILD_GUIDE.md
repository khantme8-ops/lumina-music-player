# Lumina — Offline Music Player (Flutter)

Lumina သည် device ထဲရှိ local audio ဖိုင်များကို scan လုပ်ပြီး ဖွင့်နိုင်သော
**offline music player** တစ်ခု ဖြစ်သည်။ UI/UX ကို **Liquid Glass (glassmorphism)**
စတိုင်ဖြင့် ရေးထားပြီး — blur, transparency, gradient border, specular sheen နှင့်
smooth animation များ ပါဝင်သည်။

---

## ⬇️ အသင့်ရ APK ကို download လုပ်ခြင်း (Ready-built APK)

APK ကို GitHub Actions ဖြင့် တကယ် build လုပ်ပြီးဖြစ်သည် — အောက်ပါလင့်မှ တိုက်ရိုက်
download လုပ်နိုင်သည်။

**တိုက်ရိုက် download (အမြဲနောက်ဆုံး version):**

```
https://github.com/khantme8-ops/lumina-music-player/releases/latest/download/app-release.apk
```

- **ဖိုင်အရွယ်အစား:** ~26.5 MB
- **Package:** `com.lumina.lumina`
- **minSdk:** 21 (Android 5.0+) · **targetSdk:** 34
- **ABI:** arm64-v8a, armeabi-v7a, x86, x86_64 (အားလုံးပါသည်)
- **SHA-256:** `94bbbd3ccdd1af8589fbfb252f5acd338591cfe2f6ef53d69a5d21956811f372`

> **မှတ်ချက်:** APK ကို ပြန်လည် build လုပ်တိုင်း (code ပြောင်းလျှင်) SHA-256 ပြောင်းလဲသည်။
> နောက်ဆုံး hash ကို release page တွင် ကြည့်ပါ။

> ဤ APK ကို debug key ဖြင့် sign လုပ်ထားသည် — ထို့ကြောင့် ဖုန်းထဲ တိုက်ရိုက်
> install လုပ်နိုင်သည်။ Google Play တင်ရန် သင့်ကိုယ်ပိုင် keystore လိုအပ်မည်။

---

## ✨ အင်္ဂါရပ်များ (Features)

| အင်္ဂါရပ် | ရှင်းလင်းချက် |
|---|---|
| **Offline library scan** | Device ထဲရှိ mp3, m4a, aac, flac, wav, ogg, opus, wma, aiff, alac, m4b ဖိုင်များကို scan လုပ်သည် |
| **Liquid Glass UI** | Backdrop blur + translucent gradient + hairline border + sheen — စစ်မှန်သော glassmorphism |
| **Animated aurora backdrop** | နောက်ခံတွင် ရွေ့လျားနေသော radial blob များ — glass panel များက ၎င်းကို refract လုပ်သည် |
| **Full player screen** | Album art, draggable liquid seek bar, shuffle / repeat (off·all·one), queue sheet |
| **Mini player** | Tab bar အပေါ်တွင် အမြဲပေါ်နေသော dock — နှိပ်လျှင် player screen သို့ ချောမွေ့စွာ ကူးသွားသည် |
| **Background playback** | Lock screen / notification controls (just_audio_background) |
| **Albums & Artists** | Album grid, album detail, artist browse |
| **Search** | Title / artist / album အလိုက် ရှာဖွေနိုင်သည် |
| **Settings** | Library stats, playback toggles, artwork cache clear |

---

## 🧱 နည်းပညာ (Tech stack)

- **Flutter 3.24+ / Dart 3.4+**
- `just_audio` + `just_audio_background` — audio engine နှင့် background playback
- `on_audio_query` — device media store မှ audio ဖိုင်များ ရှာဖွေခြင်း
- `permission_handler` — runtime permission
- `provider` — state management
- `palette_generator`, `shared_preferences`, `path_provider`

---

## 📁 ဖိုင်ဖွဲ့စည်းပုံ (Project structure)

```
lumina/
├── lib/
│   ├── main.dart                     # entry point + background audio init
│   ├── app.dart                      # MaterialApp + providers
│   ├── theme/glass_theme.dart        # design tokens (palette, blur, motion)
│   ├── models/song.dart              # Song / Album / ArtworkCache
│   ├── services/
│   │   ├── library_service.dart      # device scan + artwork
│   │   └── player_service.dart       # audio engine + queue
│   ├── widgets/
│   │   ├── glass_surface.dart        # core Liquid Glass panel
│   │   ├── aurora_background.dart    # animated backdrop + breathing glow
│   │   ├── album_art.dart            # artwork + fallback + glass chip
│   │   ├── liquid_seek_bar.dart      # draggable seek bar
│   │   ├── glass_buttons.dart        # glass icon button / toggle
│   │   └── mini_player.dart          # docked mini player
│   └── screens/
│       ├── home_screen.dart          # shell + glass tab bar
│       ├── library_screen.dart       # songs + hero + shelf
│       ├── player_screen.dart        # full player + queue sheet
│       ├── albums_screen.dart        # album grid
│       ├── album_detail_screen.dart  # album detail
│       ├── search_screen.dart        # search + artist browse
│       ├── settings_screen.dart      # settings
│       ├── screen_scaffold.dart      # shared header/spacing
│       └── widgets/                  # song_tile, empty_state
├── android/                          # permissions + foreground service
└── .github/workflows/build-apk.yml   # cloud APK build (GitHub Actions)
```

---

## 🚀 APK ထုတ်လုပ်နည်း (Build the APK)

APK ထုတ်ရန် နည်းလမ်း **၂ မျိုး** ရှိသည်။ ကွန်ပျူတာတွင် Flutter/Android SDK
မတပ်ဆင်လိုပါက **နည်းလမ်း A (GitHub Actions)** ကို သုံးပါ — အခမဲ့ဖြစ်ပြီး
~၁၀ မိနစ်အတွင်း APK ရမည်။

### ✅ နည်းလမ်း A — GitHub Actions (ကွန်ပျူတာတွင် setup မလိုပါ) ⭐ အကြံပြု

ဤ repository တွင် `.github/workflows/build-apk.yml` ကို အသင့်ထည့်ပေးထားပြီးဖြစ်သည်။

1. GitHub တွင် repository ကို ဖွင့်ပါ → **Actions** tab ကို နှိပ်ပါ။
2. ဘယ်ဘက်ရှိ **Build APK** ကို ရွေးပြီး **Run workflow** ကို နှိပ်ပါ။
3. ~၆–၁၀ မိနစ် စောင့်ပါ။ Run ပြီးသွားလျှင် ၎င်းကို ဖွင့်ပြီး
   **`lumina-release-apk`** artifact ကို download လုပ်ပါ — zip ထဲတွင်
   `app-release.apk` ပါသည်။
4. ထို APK ကို phone သို့ ကူးပြီး အောက်ပါ install အဆင့်များအတိုင်း တပ်ဆင်ပါ။

> **အလိုအလျောက်:** `main` သို့ code ပြောင်းလဲမှု push တစ်ခုတိုင်း APK ကို build လုပ်ပြီး
> `apk-latest` release ကို အလိုအလျောက် update လုပ်ပေးမည် (စာရွက်စာတမ်း .md ပြောင်းလျှင်
> build မလုပ်ပါ)။ `v1.1.0` ကဲ့သို့ tag တစ်ခု push လုပ်လျှင် ထို tag ၏ release တွင်လည်း
> APK ကို တင်ပေးမည်။

### 🛠 နည်းလမ်း B — ကိုယ်တိုင် build လုပ်ခြင်း (local)

#### လိုအပ်ချက်များ (Prerequisites)

1. **Flutter SDK 3.24 သို့မဟုတ် အထက်** — https://docs.flutter.dev/get-started/install
2. **Android Studio** (Android SDK + platform-tools အထွက်) — https://developer.android.com/studio
3. **JDK 17** (Android Studio နှင့်အတူ ပါလာသည်)

တပ်ဆင်ပြီးလျှင် စစ်ဆေးပါ —

```bash
flutter --version
flutter doctor
```

`flutter doctor` တွင် Android toolchain အပိုင်း ✓ ဖြစ်ရမည်။

#### အဆင့် ၁ — Project ကို ဖွင့်ပါ

```bash
git clone https://github.com/khantme8-ops/lumina-music-player.git
cd lumina-music-player
flutter pub get
```

#### အဆင့် ၂ — APK ထုတ်ပါ

```bash
flutter build apk --release
```

ထွက်လာသော ဖိုင် —

```
build/app/outputs/flutter-apk/app-release.apk
```

> **မှတ်ချက်:** `android/app/build.gradle` တွင် release build ကို debug key ဖြင့်
> sign လုပ်ထားသည် — ထို့ကြောင့် ချက်ချင်း install လုပ်နိုင်သည်။ Google Play သို့
> တင်လိုပါက သင့်ကိုယ်ပိုင် keystore ဖြင့် ပြောင်းလဲ sign လုပ်ပါ။

#### အဆင့် ၃ (ရွေးချယ်နိုင်) — Split APK များ

ဖိုင်အရွယ်အစား သေးငယ်စေလိုပါက —

```bash
flutter build apk --split-per-abi
```

`app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk` စသည်ဖြင့် ထွက်လာမည်။
များသောအားဖြင့် **arm64-v8a** ကို သုံးပါ။

---

## 📲 APK ကို Phone ထဲ တပ်ဆင်နည်း (Install steps)

1. **APK ဖိုင်ကို phone သို့ ကူးပါ** — USB cable, Google Drive, Telegram/Email
   စသည်ဖြင့် ကူးနိုင်သည်။
2. **Unknown sources ကို ဖွင့်ပါ** —
   `Settings → Apps → Special access → Install unknown apps` သို့မဟုတ်
   `Settings → Security → Unknown sources` သို့ သွားပြီး သင်အသုံးပြုသော
   file manager / browser ကို **Allow** ပေးပါ။
   (Android 8+ တွင် app တစ်ခုချင်းစီအတွက် ခွင့်ပြုရသည်။)
3. **APK ဖိုင်ကို နှိပ်ပါ** — File manager ထဲမှ `app-release.apk` ကို နှိပ်လျှင်
   install prompt ပေါ်လာမည်။ **Install** ကို နှိပ်ပါ။
4. **Play Protect သတိပေးချက်** ပေါ်လာပါက — `Install anyway` ကို နှိပ်ပါ
   (ဤ APK ကို သင်ကိုယ်တိုင် build လုပ်ထားသောကြောင့် ဖြစ်သည်)။
5. **Lumina ကို ဖွင့်ပါ** — ပထမဆုံးဖွင့်ချိန်တွင် **Music/Audio access** ခွင့်ပြုရန်
   တောင်းလာမည်။ **Allow** ကို နှိပ်ပါ။
6. Library ကို အလိုအလျောက် scan လုပ်မည်။ သီချင်းများ ပေါ်မလာပါက
   ညာဘက်အပေါ်ရှိ ⟳ (refresh) ကို နှိပ်ပါ။

> **မှတ်ချက်:** Lumina သည် device ထဲရှိ audio ဖိုင်များကိုသာ ဖွင့်သည်။
> မည်သည့်အရာကိုမျှ upload / stream / track မလုပ်ပါ။

---

## 🔐 Permissions ရှင်းလင်းချက်

| Permission | အကြောင်းရင်း |
|---|---|
| `READ_MEDIA_AUDIO` (Android 13+) | Local audio ဖိုင်များ ဖတ်ရန် |
| `READ_EXTERNAL_STORAGE` (≤ Android 12) | အဟောင်း Android များအတွက် |
| `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Screen ပိတ်ထားချိန် သီချင်းဆက်ဖွင့်ရန် |
| `POST_NOTIFICATIONS` | Media notification ပြရန် |
| `WAKE_LOCK` | Playback အတွင်း device မအိပ်စေရန် |

---

## 🛠 ပြဿနာဖြေရှင်းခြင်း (Troubleshooting)

| ပြဿနာ | ဖြေရှင်းနည်း |
|---|---|
| `flutter doctor` တွင် Android license error | `flutter doctor --android-licenses` ကို run ပြီး အားလုံး accept လုပ်ပါ |
| Gradle download နှေးခြင်း | VPN သုံးပါ သို့မဟုတ် `android/gradle.properties` တွင် proxy သတ်မှတ်ပါ |
| သီချင်းများ မပေါ်ခြင်း | Settings → Apps → Lumina → Permissions တွင် Music/Audio ကို ခွင့်ပြုပြီး app ကို ပြန်ဖွင့်ပါ |
| Build error: minSdk | `android/app/build.gradle` တွင် `minSdk = 21` ရှိကြောင်း စစ်ပါ |
| GitHub Actions build fail | Actions log ကို ဖွင့်ပြီး error စာသားကို ကြည့်ပါ — များသောအားဖြင့် `flutter pub get` သို့မဟုတ် JDK version ဖြစ်သည် |

---

## 📄 License

MIT — လွတ်လပ်စွာ အသုံးပြု၊ ပြင်ဆင်၊ ဖြန့်ဝေနိုင်သည်။
