# DYN Vinyl — v0.0.1

A fresh Flutter Android offline music player starter. This project is separate from the old m0xplaylitz web/Capacitor project.

## Included
- Flutter app shell and animated intro
- Local device music scanning with `on_audio_query`
- Playback queue with `just_audio`
- Android media notification / lock-screen metadata with `just_audio_background`
- Liquid-glass mini-player and full player
- Home, Library and Search tabs
- The supplied official DYN Vinyl SVG icon and a 1024×1024 PNG export for Android launcher icon generation

## Important setup

This ZIP contains the Flutter application source and Android manifest, but not generated Gradle wrapper/platform boilerplate. This avoids shipping stale Android build files. Install Flutter, unzip this project, open a terminal in this folder, then run:

```bash
flutter create . --platforms=android
```

If Flutter asks to overwrite `lib/main.dart`, choose **No** (the project already contains it). Then run:

```bash
flutter pub get
```

The official icon is already included as both `assets/dyn-vinyl-icon-v3.svg` (splash/app artwork) and `assets/dyn-vinyl-icon-v3.png` (1024×1024 launcher source). Generate Android launcher icons by running:

```bash
dart run flutter_launcher_icons
```

Build:

```bash
flutter build apk --debug
```

## Android permissions

The Android manifest template is at `android/app/src/main/AndroidManifest.xml`. If `flutter create .` replaces or regenerates it, make sure the permissions and `AudioService` activity/service declarations from that file are retained.

## Notes
- Playback is local-only; no streaming service is included.
- Android media access permission behavior varies by Android version and device vendor.
- Album artwork is read from the device media library using `QueryArtworkWidget`.
- This is a clean starter, not a finished production release. Test scanning and background playback on the target phone.
