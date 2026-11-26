<div align="center">
  <img src="fastlane/metadata/android/en-US/images/icon.png" alt="Slay icon" width="120" />
  <h2>Slay</h2>
  <h4>Your day, your focus and your money in one place</h4>

  <p>
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">
      <img src="https://img.shields.io/badge/Download-APK-1A1A1A?style=for-the-badge&logo=android&logoColor=white" alt="Download APK" />
    </a>
  </p>

  <p>
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">
      <img src="https://img.shields.io/github/v/release/y0ner/slay-flutter?label=Release&color=3B6CF6" alt="Latest release" />
    </a>
    <a href="LICENSE">
      <img src="https://img.shields.io/badge/License-GPLv3-3E63DD" alt="License: GPLv3" />
    </a>
    <img src="https://img.shields.io/badge/Android-7.0%2B-30A46C" alt="Android 7.0+" />
    <img src="https://img.shields.io/badge/Flutter-3.47-02569B" alt="Built with Flutter 3.47" />
    <img src="https://img.shields.io/badge/Supabase-Auth%20%7C%20Postgres%20%7C%20Realtime-3ECF8E?logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Tracking-None-1A1A1A" alt="No tracking" />
  </p>

  <p>
    English &middot; <a href="README.es.md">Español</a>
  </p>

  <p>
    <a href="#screenshots">Screenshots</a> &bull;
    <a href="#features">Features</a> &bull;
    <a href="#download--installation">Download</a> &bull;
    <a href="#privacy">Privacy</a> &bull;
    <a href="#building-from-source">Building</a> &bull;
    <a href="#contributing">Contributing</a> &bull;
    <a href="#license">License</a>
  </p>

  <p>
    <a href="https://slay-tareas.vercel.app">Website</a> &bull;
    <a href="https://github.com/y0ner/slay-flutter/releases/latest">Releases</a> &bull;
    <a href="CHANGELOG.md">Changelog</a>
  </p>

  <p>Current version: <strong>1.0.0</strong> &mdash; <a href="CHANGELOG.md">release notes</a></p>
</div>

---

## Screenshots

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/featureGraphic.png" alt="Slay feature graphic" width="820" />
</p>

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/1.png" alt="My Day screen in light mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" alt="Categories overview in light mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" alt="Category tasks in light mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/4.png" alt="Focus Pomodoro timer running in light mode" width="200" />
  <br/>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/5.png" alt="Calendar view in light mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/6.png" alt="Finances transactions in dark mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/7.png" alt="Finances statistics and charts in dark mode" width="200" />
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/8.png" alt="My Day screen in dark mode" width="200" />
</p>

## Description

Slay brings your day, your focus, and your personal finances together in one place. Built with Flutter, backed by Supabase, and engineered with offline persistence via SQLite (Drift), Slay provides a unified workspace across Android, Linux, and Windows to help you master your daily workflow without privacy compromises.

## Features

### Tasks & Categories

- **My Day**: Smart view dedicated to tasks scheduled for today or with a reminder set for today. Includes a real-time pending counter, drag-and-drop reordering, pull-to-refresh, swipe right to mark complete, and swipe left to edit.
- **Category management**: 8 customizable color palettes with drag-and-drop ordering, creation, editing, and deletion.
- **Subtasks & batch actions**: Create, mark, and remove subtasks per item. View completed tasks with one-tap reactivation or permanent deletion, plus batch cleanup of completed items within any category.
- **Enriched task cards**: Card displays sequential position index, subtask completion count, due date / reminder chips, and accumulated focus time. Includes one-tap title copying to clipboard and direct "Send to Focus".

### Focus (Pomodoro)

- **3-step setup wizard**: Configure total session duration (with 5, 15, and 30-minute quick presets), interval count (1 to 12 intervals), and break duration (0 to 30 minutes) with a live summary of total real time.
- **Automatic phase progression**: Work &rarr; break phases transition automatically, with controls to pause, resume, skip breaks, or stop early.
- **Wall-clock precision**: Timer tracks elapsed real-world time and survives device backgrounding, system sleep, and app process termination.
- **Session wrap-up**: Upon timer completion, choose to mark the associated task as done, request extra focus time, or restart the timer.
- **Local session history**: Detailed "Registro" history view grouped by task, stored strictly on your local device.
- **Persistent notification**: Runs an Android foreground service showing ongoing timer status and live countdown.

### Calendar & Reminders

- **Flexible views**: Month, 2-week, and week calendar views with a quick "Today" jump button, visual dots indicating days with active tasks, and an agenda list for the selected day.
- **Exact Android alarms**: Schedules exact system alarms with inexact fallback, automatically re-registered after device reboots (`RECEIVE_BOOT_COMPLETED`).
- **Device calendar synchronization**: Optional integration with your phone's native calendar. Automatically creates calendar events with alarms at event time and 10 minutes prior, and removes them when the task is completed.

### Finances (Dark Theme)

- **Comprehensive ledger**: Track income, expenses, and account transfers (with optional transfer fee recording). Always rendered in dark theme for visual comfort.
- **Multi-account structure**: Cash, Bank, and Credit Card accounts with customizable initial balances (supporting negative amounts for liabilities), hide toggles, and custom ordering.
- **Customizable categories**: Income and expense categories with emoji icon pickers, custom ordering, and editing.
- **Custom keypad & calculator**: Integrated on-screen numeric keypad with thousands separators and full calculator capabilities (+, −, ×, ÷ with operator precedence), fully mapped to physical keyboards on desktop.
- **Timeline views**: Daily, Calendar, and Monthly transaction navigation with a sticky summary banner displaying Income, Expenses, and Net Balance.
- **Search & multi-selection**: Instant text search, multi-criteria filtering by account, category, and date range, plus multi-selection mode with batch deletion.
- **Visual analytics**: Expense distribution pie chart by category across week, month, year, or custom range, plus total overview analytics showing a 6-month balance trend and comparative income vs. expense bar charts.
- **Currency**: Colombian Peso (COP).

### Sync & Offline

- **Account authentication**: Email and password authentication backed by Supabase Auth.
- **Offline-first cache**: Tasks and categories load instantly from the local SQLite database via Drift and update seamlessly via real-time WebSocket subscriptions.
- **Reliable offline queue**: All task, category, and finance changes made while offline are safely queued locally in `pending_ops` and synchronized automatically upon network restoration.
- **Live connection pill**: Dynamic status badge displaying connection health ("No internet · N pending", "Syncing…", "Synced").

### Settings & Desktop

- **Theme options**: System, Light, and Dark mode support for task management (Finances remains in dark mode by design).
- **Session safety**: Logout securely wipes local device finance cache.
- **Desktop optimizations**: Responsive layout with proportional width distribution across navigation bars, compact category list on Linux, 1280×720 default window dimensions, and desktop keyboard shortcuts for financial entries.

## Known limitations

- Task reminders only trigger system audio and notification banners on Android (desktop notifications are not supported on Linux and Windows).
- Subtasks and task reordering currently require an active internet connection.
- The Finances module operates exclusively in Colombian Peso (COP) and does not utilize real-time WebSocket subscriptions (data refreshes upon opening the screen, network reconnection, or tapping "Sync now").
- The application user interface is available only in Spanish; system date dialogs adhere to system platform defaults (English).
- Creating a free account (email and password) is required to access the application.

## Download & installation

- **Latest APK**: Download [`slay-v1.0.0-arm64.apk`](https://github.com/y0ner/slay-flutter/releases/latest) from [GitHub Releases](https://github.com/y0ner/slay-flutter/releases/latest).
- **Web direct download**: Available from the official web page at [https://slay-tareas.vercel.app/slay-v1.0.0-arm64.apk](https://slay-tareas.vercel.app/slay-v1.0.0-arm64.apk).
- **Package size**: {{TAMANO}} (arm64).
- **Requirements**: Android 7.0 or higher (`minSdk 24`, `targetSdk 36`).
- **Desktop**: Linux and Windows can be built and run directly from source (`./run.sh linux`, `./run.sh install-linux`, `flutter run -d windows`).

### Installing on Android

1. Download `slay-v1.0.0-arm64.apk` onto your Android phone.
2. Open the downloaded APK file. Allow installation from unknown sources for your browser or file manager if prompted.
3. Launch Slay, create a free account or sign in with your credentials, and start organizing your tasks and finances.

### APK signing certificate

Official release builds are signed with a dedicated release key. You can verify the integrity and authenticity of the downloaded APK using the Android SDK `apksigner` tool:

```bash
apksigner verify --print-certs slay-v1.0.0-arm64.apk
```

Expected certificate details:
- **Certificate**: `CN=Slay, OU=y0ner, C=CO`
- **SHA-256 fingerprint**:
```
57:DD:98:D3:9A:88:70:EF:23:6D:36:E8:62:23:A7:F0:0E:8C:C5:60:C8:5D:39:84:CC:E6:86:89:29:29:61:6D
```

## Permissions

| Permission | Purpose |
| :--- | :--- |
| `INTERNET` | Connect to Supabase backend for authentication, database synchronization, and Realtime events. |
| `ACCESS_NETWORK_STATE` | Detect network transitions to switch between offline queue buffering and cloud synchronization. |
| `POST_NOTIFICATIONS` | Deliver task reminders and active Pomodoro countdown notifications on Android 13+. |
| `SCHEDULE_EXACT_ALARM` | Schedule exact alarms for task reminders at the precise user-specified time. |
| `USE_EXACT_ALARM` | Allow exact alarm scheduling on Android 14+ (`targetSdk 34+`). |
| `RECEIVE_BOOT_COMPLETED` | Automatically reschedule pending task reminders when the device finishes rebooting. |
| `READ_CALENDAR` | Read device calendar entries when the user explicitly enables optional calendar synchronization. |
| `WRITE_CALENDAR` | Create and remove device calendar events corresponding to scheduled tasks. |
| `FOREGROUND_SERVICE` | Keep the Pomodoro countdown timer alive in the background with an active notification. |
| `FOREGROUND_SERVICE_SPECIAL_USE` | Declare specialized foreground service usage compliance on Android 14+. |
| `WAKE_LOCK` | Wake the processor briefly to ensure timely delivery of alarms and notifications. |
| `VIBRATE` | Vibrate the device when task reminders and timer alerts trigger. |

## Privacy

- **Zero telemetry & zero trackers**: No Firebase, Sentry, Crashlytics, Google Analytics, or AdMob. The application contains no tracking SDKs or remote advertising libraries.
- **Protected cloud storage**: The only external connection established is to your configured Supabase project. Personal account information, tasks, categories, subtasks, and financial records are protected by PostgreSQL Row Level Security (RLS) policies ensuring each user can only read and write their own data.
- **Local-first data**: Focus timer session history, active timer states, app theme preferences, calendar sync flags, and the offline SQLite mutation queue remain strictly on your local device.
- **Calendar privacy**: Calendar events are written only to local device calendars if and when you turn on calendar synchronization in settings.

## Building from source

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install/linux) 3.47.1 (Dart ^3.8).
- Android SDK with platform tools (`minSdk 24`, `targetSdk 36`) or Linux development packages:
  ```bash
  sudo apt install clang cmake ninja-build libgtk-3-dev
  ```

### Build instructions

1. Clone the repository and install dependencies:
   ```bash
   git clone https://github.com/y0ner/slay-flutter.git
   cd slay-flutter
   flutter pub get
   ```

2. Generate code (Drift database schema, Freezed models, JSON serialization):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

3. Configure Supabase backend:
   - Create a project on [supabase.com](https://supabase.com).
   - In the **SQL Editor**, execute the following migration files in order:
     - `supabase/migrations/001_init.sql` (initial schema, tables, and triggers)
     - `supabase/migrations/002_rls.sql` (Row Level Security policies)
     - `supabase/migrations/004_auto_user_id.sql` (trigger for automatic `user_id` assignment)
     - `supabase/migrations/006_realtime_publication.sql` (Realtime publication setup)
     - `supabase/migrations/007_finance_module.sql` (finance schema, enums, triggers, and RLS)
     *(Note: `003` and `005` are intended exclusively for legacy data migration from Google Sheets).*
   - Copy `.env.example` to `.env` and configure your API credentials:
     ```bash
     cp .env.example .env
     ```
     Provide `SUPABASE_URL` and `SUPABASE_ANON_KEY`.

4. Run the application:
   - **Linux desktop**:
     ```bash
     ./run.sh linux
     ```
   - **Install on Linux Mint / Ubuntu** (`~/.local/opt` and desktop shortcut):
     ```bash
     ./run.sh install-linux
     ```
   - **Android (connected device)**:
     ```bash
     ./run.sh android
     ```
   - **Compile Release APK**:
     ```bash
     ./run.sh apk
     ```
   - **Windows**:
     ```bash
     flutter run -d windows
     ```
   - **Run tests & static analysis**:
     ```bash
     ./run.sh test
     ./run.sh analyze
     ```

### Release signing configuration

To sign release builds with your own keystore, create an `android/key.properties` file (ignored by git):

```properties
storeFile=/path/to/keystore.jks
storePassword=your_keystore_password
keyAlias=your_key_alias
keyPassword=your_key_password
```

If `android/key.properties` is absent, release builds will be signed with the default debug key.

### Troubleshooting

| Symptom | Cause / Resolution |
| :--- | :--- |
| `SocketException: Failed host lookup` | Verify `SUPABASE_URL` in `.env` (ensure it is not the placeholder `xxxxx.supabase.co`). |
| Permanent red status pill | The device is offline. Local modifications are safely queued in SQLite and will sync once connection returns. |
| `JdkImageTransform` / `core-for-system-modules.jar` | Android Gradle Plugin < 8.2.1 incompatibility with JDK 21. Ensure AGP 8.2.1+ is configured in `android/settings.gradle`. |
| `requires core library desugaring to be enabled` | Ensure `coreLibraryDesugaringEnabled true` and `desugar_jdk_libs:2.0.4` are enabled in `android/app/build.gradle`. |
| `BUILD FAILED` in Android due to SDK licenses | Run `flutter doctor --android-licenses` in terminal and accept the Android SDK licenses. |
| Notifications do not sound or display | On Android 13+, open System Settings &rarr; Apps &rarr; Slay &rarr; Notifications and verify notification permissions are granted. |

## Tech stack & architecture

### Stack

- **Framework**: Flutter 3.47.1 (Dart ^3.8)
- **State management**: Riverpod 2.6.1 (`flutter_riverpod`, `riverpod_annotation`)
- **Routing**: `go_router` 14.8.1 with session authentication guards
- **Backend & database**: `supabase_flutter` 2.15.4 (Auth, PostgreSQL, Row Level Security, Realtime)
- **Local persistence & offline queue**: Drift 2.35.3 (`drift_flutter`, SQLite)
- **Charts & visualizations**: `fl_chart` 0.69.2
- **Calendar widgets**: `table_calendar` 3.1.3
- **Notifications & background tasks**: `flutter_local_notifications` 17.2.4, `device_calendar` 4.3.3, `flutter_foreground_task` 8.17.0
- **System & network**: `connectivity_plus` 6.1.5, `shared_preferences` 2.5.3, `wakelock_plus` 1.2.8
- **Typography**: Geist Mono and Geist Pixel fonts (SIL Open Font License)

### Architecture overview

```
slay-flutter/
├── lib/
│   ├── main.dart, app.dart            # Application entry point, router bootstrap, and theme configuration
│   ├── core/                          # Router with auth guard, Supabase config, warm terminal theme tokens
│   ├── data/                          # Models, repositories, Drift database (app_database.dart), sync queue
│   ├── features/                      # Feature modules: my_day, tasks, pomodoro, calendar, finance, settings
│   │   └── finance/                   # Finances structured in distinct data / domain / presentation layers
│   ├── notifications/                 # Local notifications, exact alarm manager, device calendar sync
│   └── widgets/                       # Shared UI widgets (task cards, category cards, network pill)
├── supabase/migrations/               # PostgreSQL migrations, triggers, and Row Level Security definitions
├── bin/migrate.dart                   # One-shot data migration script from Google Sheets CSVs
└── run.sh                             # Development and build orchestration script
```

## How it was built

Slay replaces two previous standalone applications developed by the author (an Android app written in Kotlin with Jetpack Compose, and a desktop companion written in Compose Multiplatform) with a single unified Flutter codebase.

The project was developed with programming AI agents under the author's direct technical leadership and rigorous code review:
- The **Finances module** was implemented by a DeepSeek agent in 7 progressive layers (branches `feature/finance-capa-0` through `feature/finance-capa-6`) based on a formal written specification (`docs/desarrollo/guia-finanzas.md`).
- The **v1.0.0 release preparation** was orchestrated by a lead agent (Claude Code) delegating tasks to worker agents (Gemini CLI `agy`), each isolated in dedicated git worktrees with strict code review, static analysis, and automated test validation before merging into `dev`.

Every feature and bug fix was verified on a physical Android device and Linux desktop before publication.

## Contributing

Contributions are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) for guidelines on branch naming, code style, commit conventions, and pull request workflows.

AI agents working in this repository must strictly adhere to the operational directives in [`AGENTS.md`](AGENTS.md).

## Third-party

- **Fonts**: Geist Mono and Geist Pixel, licensed under the [SIL Open Font License (OFL)](http://scripts.sil.org/OFL).
- **Libraries**: All third-party Flutter packages utilized are open-source and governed by their respective permissive licenses (MIT, BSD-3-Clause, Apache 2.0).

## License

This project is licensed under the **GNU General Public License v3.0** (GPLv3).

```
Slay — Cross-platform task manager, focus timer, and personal finances.
Copyright (C) 2026 Yoner (https://github.com/y0ner)

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.
```
