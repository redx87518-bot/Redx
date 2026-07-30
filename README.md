# REDX TOOL 🚀

A powerful Flutter Android utility app by COOLHACKS BOT.

![Version](https://img.shields.io/badge/version-2.0.0-purple)
![Flutter](https://img.shields.io/badge/Flutter-3.24.5-blue)
![Android](https://img.shields.io/badge/Android-5.0%2B-green)

## Features

- 🎨 **Dark Purple Theme** — Stunning COOLHACKS BOT branded design
- 🌐 **Built-in Browser** — Full-featured WebView with navigation controls
- ⚡ **Quick Links** — Telegram, YouTube, Discord, and more
- 🔗 **URL Bar** — Open any website instantly
- 📱 **Navigation Drawer** — Easy access to all sections
- 🎬 **Animated Splash Screen** — Smooth app launch experience
- 🔒 **Secure & Stable** — All Android permission issues fixed

## Building

### Via GitHub Actions (Recommended)

Every push to `main` automatically builds both debug and release APKs. Download them from the [Releases](../../releases) page or [Actions](../../actions) artifacts.

### Locally

```bash
flutter pub get
flutter build apk --debug     # Debug APK
flutter build apk --release   # Release APK (unsigned)
```

APKs are output to: `build/app/outputs/flutter-apk/`

## Requirements

- Flutter 3.24.5+
- Android SDK 21+ (Android 5.0+)
- Java 17

## What was fixed from original

1. ✅ Added `android:exported` attribute to all activities (fixes crashes on Android 12+)
2. ✅ Fixed FileProvider configuration for InAppWebView
3. ✅ Added proper `<queries>` block for URL launching
4. ✅ Correct `minSdk` and `targetSdk` settings
5. ✅ Proper Gradle 8 / AGP 8.3 configuration
6. ✅ Java 17 compatibility

---
Built with ❤️ by COOLHACKS BOT
