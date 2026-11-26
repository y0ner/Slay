# Changelog

All notable changes to **Slay** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-25

### Added

- **Unified cross-platform application**: first public release for Android, Linux, and Windows, replacing previous standalone implementations (Android in Kotlin/Jetpack Compose and desktop in Compose Multiplatform) with a single Flutter codebase.
- **Tasks & My Day**:
  - My Day view with automatic filtering of tasks due or scheduled for today, pending task counter, drag-and-drop reordering, swipe right to complete, swipe left to edit, and pull-to-refresh.
  - Categories with 8 colors, full management (create, edit, delete, reorder), subtasks support, and batch deletion of completed category tasks.
  - Enriched task cards featuring item ordering index, subtask progress, due date / reminder badges, focus time spent, quick title copying, and direct "Send to Focus" action.
  - Dedicated completed tasks view with reactivation and permanent deletion options.
- **Focus timer (Pomodoro)**:
  - 3-step setup wizard (total duration with 5, 15, and 30-minute presets; 1–12 intervals; 0–30 minute break duration) with live duration calculation.
  - Automatic work-to-break phase transitions, pause, resume, break skip, and manual stop.
  - Wall-clock time tracking that persists accurately through app backgrounding and process termination.
  - Session completion actions: mark associated task as done, request extra focus time, or restart.
  - Local session history ("Registro") grouped by task.
  - Persistent Android foreground service notification keeping the session alive and showing the active task.
- **Calendar & reminders**:
  - Month, 2-week, and week calendar views with daily task indicators and quick "Today" shortcut.
  - Exact Android alarm scheduling with inexact fallback, restored on device reboot (`RECEIVE_BOOT_COMPLETED`).
  - Optional device calendar synchronization with events scheduled at task time and 10 minutes prior, automatically removed when tasks are marked done.
- **Personal finances (dark theme)**:
  - Income, expense, and account transfer tracking (including transfer fees).
  - Cash, Bank, and Card accounts with initial balance configuration (supports negative balances for debt), visibility toggles, and custom ordering.
  - Custom categories with emoji icons.
  - Custom on-screen numeric keypad with thousands separator and built-in calculator (+, −, ×, ÷ with operator precedence), compatible with physical keyboards on desktop.
  - Daily, Calendar, and Monthly transaction views with top summary banner (Income, Expenses, Net Balance).
  - Search and filtering by account, category, and date range, alongside multi-selection batch deletion.
  - Category expense breakdown pie chart and 6-month balance trend analytics in Colombian Pesos (COP).
- **Offline-first synchronization**:
  - Supabase authentication with email and password.
  - Local SQLite persistence via Drift (`app_database.dart`) providing instant startup and cached offline reads.
  - Resilient offline queue (`pending_ops`) that buffers task, category, and finance mutations and automatically uploads them upon network reconnection.
  - Real-time updates for tasks and categories across connected clients.
  - Animated network status pill indicating connection state and pending operation count.
- **Desktop adaptations**:
  - Proportional width distribution across navigation bars, compact category list on Linux, 1280×720 default desktop window, and physical keyboard support for numeric keypad inputs.

### Changed

- **Release signing**: release builds are signed with a dedicated project release keystore certificate (`CN=Slay, OU=y0ner, C=CO`).
- **Open-source license**: distributed under the GNU General Public License v3.0 (GPLv3).
- **Localized finance defaults**: initial default accounts (Efectivo, Banco, Tarjeta) and categories (Salario, Comida, Transporte, etc.) configured in neutral Spanish.
- **Desktop branding**: window title unified to "Slay" on both Linux and Windows runners.

### Fixed

- **Reminder time zone**: task and subtask times read back from Supabase are now treated as local wall-clock time. Before, a reminder set for 18:00 was scheduled at 18:00 UTC (13:00 in Colombia), or skipped as already past.
- **Notification permissions on Android 13+**: task reminders now explicitly request runtime notification permissions (`POST_NOTIFICATIONS`).
- **Authentication screen cleanup**: removed non-functional GitHub login button from login screen.
- **Finance settings cleanup**: removed unused "Subcategorías" toggle switch from finance preferences.
- **Storage accuracy in finances**: corrected disclaimer in finance screen to reflect cloud synchronization and offline queue capabilities instead of claiming local-only storage.

[1.0.0]: https://github.com/y0ner/slay-flutter/releases/tag/v1.0.0
