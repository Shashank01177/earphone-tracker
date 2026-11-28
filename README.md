# 🎧 Earphone Tracker

Track earphone usage time and volume on **Android** (phone) and **Windows** (desktop) — built with Flutter.

## Features
- 🏠 **Dashboard** — Circular usage ring, live volume gauge, session card, hearing safety banner
- 📊 **History** — Weekly bar chart + volume trend line
- 🕐 **Sessions** — Full history grouped by day with volume bars
- 🔔 **Alerts** — Notifications when volume is too high or daily limit reached
- 💾 **Local storage** — All data stored in SQLite on-device, no cloud

## Setup

### 1. Install Flutter
Download from [flutter.dev](https://flutter.dev/docs/get-started/install)

```bash
flutter config --enable-windows-desktop
flutter doctor
```

### 2. Generate database code
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

### 3. Run
```bash
# Android phone (USB connected)
flutter run -d android

# Windows desktop
flutter run -d windows
```

### 4. Build APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### 5. Build Windows exe
```bash
flutter build windows --release
# Output: build/windows/x64/runner/Release/
```

## Tech Stack
| | |
|---|---|
| Framework | Flutter / Dart |
| State | Riverpod |
| Database | drift (SQLite) |
| Charts | fl_chart |
| Notifications | flutter_local_notifications |
| Android audio | Kotlin AudioPlugin (platform channel) |

## Hearing Safety
| Volume | Level |
|---|---|
| 0–50% | 🟢 Safe |
| 51–70% | 🟡 Moderate |
| 71–85% | 🟠 High |
| 86–100% | 🔴 Dangerous |
