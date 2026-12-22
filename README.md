# Fieldlog

Fieldlog records shop visits on a phone. Log a shop name, outcome and optional
note, then see today’s visits and their sync status. Visits are saved locally
before sync is attempted.

## Live demo

[Open the Fieldlog web demo](https://rishikesh-dev.github.io/fieldlog/)

Log a visit to try the fake server and retry flow. Demo visits are stored in
your browser on this device. No visit data is sent to a server.

## Run

Install Flutter 3.50.3 (Dart 3.14.3) and have a device or emulator available.
From the repository root, run

```sh
./run.sh
```

The script fetches dependencies and starts Flutter. Pass Flutter run arguments
when needed, for example `./run.sh -d <device-id>`.

To see a failed upload and automatic retry, run

```sh
./run.sh --dart-define=FIELDLOG_FAIL_FIRST=true
```

The bundled endpoint is an in-memory fake server. It acknowledges duplicate
visit IDs and never sends data over the network. Its received records disappear
when the app restarts or the web page reloads. A “Synced” badge means the fake
endpoint acknowledged the visit. It does not indicate durable server storage.
The local Hive record and its sync status still survive restarts.

The flag makes the first attempt for each visit fail.

## Architecture

| Directory | Responsibility |
| --- | --- |
| `lib/domain` | Visit entity and repository interface |
| `lib/application` | Log and sync use cases, plus the endpoint interface |
| `lib/data` | Hive persistence and the local endpoint |
| `lib/presentation` | Screens, labels, and the Cubit and state that schedule retries |
| `lib/main.dart` | Creates and connects the implementations |

The UI uses a `VisitsCubit` with immutable `VisitsState` snapshots. The screens
subscribe through `flutter_bloc` and call Cubit methods for actions.

The Hive adapter preserves the visit ID, UTC timestamp, sync status and retry
time across restarts. The home screen filters by the device’s local date.
Failed uploads use exponential backoff starting at two seconds, capped at
five minutes. Pending visits are retried on launch and resume. The sync button
retries immediately. Timers run while the app is active and may pause when the
operating system suspends the app. Pending work resumes when the app opens.

## Checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Tests cover form validation, Hive reopening and older records, retry timing,
manual retry, concurrent sync requests and the local endpoint. GitHub Actions
runs the checks on pushes and pull requests.

## One thing I would change

For production, I would add platform background work so pending visits can
sync while the app is closed. The current scheduler resumes when the app opens.

## Web deployment

The GitHub Pages workflow builds the Flutter web app on pushes to `main`.
To build it locally for the project path, run

```sh
flutter build web --base-href /fieldlog/ --dart-define=FIELDLOG_FAIL_FIRST=true
```
