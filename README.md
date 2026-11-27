<div align="center">
  <img src="assets/icons/app_icon.png" alt="PlanIt Logo" width="128" height="128" />
  <h1>PlanIt</h1>
  <p>A fast, clean task manager and calendar app built with Flutter.</p>

  [![Flutter](https://img.shields.io/badge/Flutter-3.8+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.8+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
  [![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-blue)]()
  [![Languages](https://img.shields.io/badge/Languages-EN%20%7C%20RU%20%7C%20DE-green)]()
</div>

---

## Screenshots

| Tasks | Calendar |
| :---: | :---: |
| ![Tasks Screen](docs/screenshots/tasks_screen.png) | ![Calendar Screen](docs/screenshots/calendar_screen.png) |

| Trash | Settings |
| :---: | :---: |
| ![Trash Screen](docs/screenshots/trash_screen.png) | ![Settings Screen](docs/screenshots/settings_screen.png) |

> _Note: Place actual application screenshots in [`docs/screenshots/`](docs/screenshots/) matching the filenames above._

---

## Features

- **Unified Task Management**: Access all tasks in one list with quick filters (*All tasks*, *Scheduled*, *No date*), search, sorting, and completion tracking.
- **Multi-Selection & Batch Actions**: Enter selection mode via long-press or checkboxes to bulk delete tasks to Trash with safety confirmation dialogs.
- **Calendar Integration**: Month view synced with scheduled tasks, customizable today and selected-day highlight colors, and one-click reset to theme accent.
- **Flexible Reminders & Notes**: Independent task due dates and notification alerts (at time, relative intervals from 5 minutes to 7 days, or custom date/time) with expandable note previews.
- **Trash & Restoration**: Dedicated Trash screen with an accessible navigation header button, restoration guidance, and permanent deletion controls.
- **Appearance Modes**: Four distinct visual themes (System, Light, Dark, and true-black OLED) with dynamic system accent colors or custom color choices.
- **Data Backup & Restore**: Export and import complete task data and settings via JSON files, offering non-destructive *Merge* and full *Replace* modes.
- **Fully Localized**: Available in English, Russian, and German with locale-aware date and time formatting.

---

## Supported Platforms & Languages

- **Platforms**: Windows (desktop x64), Android (mobile)
- **Languages**: English (`en`), Russian (`ru`), German (`de`)

---

## Installation

### Windows
1. Build the release installer with Inno Setup using [`installer.iss`](installer.iss).
2. Run the generated `PlanIt-Setup-1.0.0.exe` installer for a per-user installation without administrative prompt requirements.

### Android
1. Build the release APK from source:
   ```bash
   flutter build apk --release
   ```
2. Install `build/app/outputs/flutter-apk/app-release.apk` on your device.

---

## Build from Source

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.8 or higher)
- [Git](https://git-scm.com/)
- Visual Studio 2022 with C++ desktop development workload (for Windows desktop builds)
- Android Studio / Android SDK (for Android builds)

### Clone & Setup
```bash
git clone https://github.com/VoidCorew/Task-Scheduler-App.git
cd Task-Scheduler-App
flutter pub get
flutter gen-l10n
```

### Run
```bash
# Run on Windows desktop
flutter run -d windows

# Run on connected Android device
flutter run -d android
```

### Build Releases
```bash
# Build Windows desktop bundle
flutter build windows --release

# Build Android release APK
flutter build apk --release
```

### Windows Installer (Inno Setup)
To generate the standalone Windows installer:
1. Ensure the Windows release bundle is built (`flutter build windows --release`).
2. Install [Inno Setup 6](https://jrsoftware.org/isinfo.php).
3. Open [`installer.iss`](installer.iss) in the Inno Setup Compiler and click **Compile**, or run via CLI:
   ```cmd
   "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer.iss
   ```
4. The output installer will be saved to `build\installer\PlanIt-Setup-1.0.0.exe`.

---

## Testing & Quality

Run static analysis and the automated test suite:
```bash
flutter analyze
flutter test
```
