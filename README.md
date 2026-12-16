# Wildfire Alerts: Mobile App

Android app of a graduation project for early wildfire detection. It shows live video from the cameras, notifies people when smoke or flames are detected, and lets them review each alert.

The app talks only to the project's Spring Boot backend, which gets its detections from a YOLO model.

**Backend:** [wildfire-detection](https://github.com/hasan-yasar/wildfire-detection)

## Features

- **Live cameras:** four feeds in a grid. A camera in alarm gets a red frame, and a double tap opens it in landscape full screen
- **Push notifications:** delivered in the foreground, in the background, or when the app is closed. Tapping one opens the alert
- **Alerts:** grouped by day, filtered by status, with photo and details. Mark an alert as acknowledged or as a false alarm
- **Statistics:** detections per day and per camera, false alarm rate, detection and response times
- **Accounts:** sign-up with an invite code. Admins can manage users and invite codes, reopen alerts and delete them
- **Appearance:** dark and light themes

## Tech stack

Flutter 3.50 · Dart 3.14 · Riverpod 3 · dio · Firebase Cloud Messaging · flutter_secure_storage · fl_chart

## Getting started

You need Flutter 3.50 or newer, an Android device or emulator, and a running [backend](https://github.com/hasan-yasar/wildfire-detection#getting-started).

**1. Install the packages:**

```bash
flutter pub get
```

**2. Connect the phone to the backend.** The app uses `http://localhost:8080` by default. This command forwards that address from the phone to your computer:

```bash
adb reverse tcp:8080 tcp:8080
```

The forwarding is lost when adb reconnects. On macOS, `./tools/adb_reverse.sh --watch` restores it automatically.

**3. Run the app:**

```bash
flutter run
```

Sign in with the admin account defined in the backend's `.env` file. From there you can create invite codes for other users.

To use another address, change it on the sign-in screen or pass it at build time:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
```

Plain HTTP works only in debug builds. A release build needs a backend with HTTPS.

### Push notifications

The included `google-services.json` belongs to this project's Firebase app. To receive notifications from your own backend, create a Firebase project, replace that file, and give the backend a service account from the same project. Everything else works without this step.

## Project structure

```
lib/
  main.dart
  core/            HTTP client, token handling, theme, shared widgets
  features/
    account/       profile, notification permission, theme, sign-out
    admin/         users and invite codes
    alerts/        list, details, status actions, deletion
    auth/          sign-in and registration
    cameras/       live grid, full screen, video player
    notifications/ push token, channel, opening alerts from notifications
    settings/      server address
    shell/         bottom navigation
    stats/         summary cards and charts
test/              unit and widget tests
tools/             adb forwarding and icon generation scripts
```

Features depend on `core`, never the other way around.

## Design notes

- **Sessions:** the access token is kept only in memory, and the refresh token in encrypted storage. When a request gets a 401, the app refreshes the token once and repeats the request. Parallel requests share the same refresh.
- **Video:** a small custom MJPEG player that streams only while the camera is visible and reconnects on its own.
- **Permissions:** hiding a button is only a convenience. The backend checks every action.

## Tests

```bash
flutter analyze
flutter test
```

## Credits

The [Inter](https://rsms.me/inter/) typeface is bundled under the [SIL Open Font License](assets/fonts/OFL.txt).
