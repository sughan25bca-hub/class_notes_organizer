# Source-Code/

The Flutter application lives here. All `flutter` commands run from this folder.

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
```

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

# Class Notes Organizer

An offline-first Flutter app for organizing class subjects and notes. Subjects
and notes are stored locally in SQLite, with a Material 3 interface for
Android and Chrome.

## Objectives

- Keep class subjects and their notes organized in one place.
- Provide fast local search and note organization without a backend.
- Preserve user data in the platform's local database.

## Features

- Create, edit, list, and delete subjects.
- View a subject's details and its associated notes.
- Create, edit, and delete notes.
- Pin and unpin notes; pinned notes appear before regular notes.
- Sort notes by newest or oldest creation date.
- Search subject names/descriptions and note titles/content.
- Show loading, empty, validation, and error feedback states.

## Technology

- Flutter and Dart with Material 3.
- `sqflite` for Android SQLite.
- `sqflite_common_ffi_web` for SQLite compiled to WebAssembly on Chrome, with
  IndexedDB persistence.
- `path` for database path handling.

## Getting Started

Install Flutter, clone or download this project, and open a terminal in the
`class_notes_organizer` directory.

```shell
flutter pub get
```

The web SQLite worker and WebAssembly runtime are included in `web/`. If they
need to be regenerated after updating `sqflite_common_ffi_web`, run:

```shell
dart run sqflite_common_ffi_web:setup
```

Run on Chrome:

```shell
flutter run -d chrome --web-port 8765
```

The explicit port is required for terminal runs; plain `flutter run -d chrome`
chooses a port that can change between runs. In VS Code, select
**Class Notes Organizer (Chrome)** in Run and Debug to use port `8765`.

Run on a connected Android device or emulator:

```shell
flutter run -d android
```

Chrome stores `class_notes_organizer.db` in the `sqflite_databases` IndexedDB
store for the current origin. The app explicitly uses that store and opens the
same `/class_notes_organizer.db` path on each run. An origin includes the host
and port, so starting Flutter on a different port opens a different browser
database and can look like data was lost. Always use the fixed port above when
reopening the app.

Data saved on an earlier port remains associated with that earlier origin; it
is not deleted or automatically copied to another port. To check for it, open
the app at the exact previous URL (including its port) in the same browser
profile. If subjects and notes appear there, they remain recoverable from that
origin. The app does not automatically migrate them: browser origin isolation
prevents the app at `localhost:8765` from reading another port's database.

## Project Structure

```text
lib/
  database/       SQLite initialization and schema
  models/         Subject and Note data models
  repositories/   Subject and Note CRUD operations
  screens/        Home, subject list/details, and note editor
  theme/          Material 3 application theme
  widgets/        Shared Home Screen widgets
test/
  models/         Model serialization tests
  repositories/   SQLite-backed repository tests
  widget_test.dart Screen, workflow, navigation, and search tests
web/
  sqflite_sw.js   SQLite web shared worker
  sqlite3.wasm    SQLite WebAssembly runtime
```

## Database

The database is named `class_notes_organizer.db`, schema version 1:

- `subjects`: name, optional description, and timestamps.
- `notes`: subject ID, title, content, pin state, and timestamps.
- `notes.subjectId` references `subjects.id` with `ON DELETE CASCADE`.

Foreign-key constraints are enabled when the database is configured. The
`isPinned` column is already part of version 1; the app does not run a
destructive migration or recreate an existing database.

## Tests and Analysis

```shell
flutter analyze
flutter test
```

Repository tests use an isolated temporary SQLite database; they do not touch
the app's stored user database.
