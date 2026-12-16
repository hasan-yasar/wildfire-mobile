<p align="center">
  <img src="docs/images/logo.png" width="112" alt="Wildfire Alerts logo">
</p>

<h1 align="center">Wildfire Alerts</h1>

<p align="center">
  Android app for early smoke and flame detection: live cameras, instant alerts, quick review.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50">
  <img src="https://img.shields.io/badge/Dart-3.14-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart 3.14">
  <img src="https://img.shields.io/badge/Riverpod-3-3D5AFE?style=flat-square" alt="Riverpod 3">
  <img src="https://img.shields.io/badge/Firebase-Cloud_Messaging-DD2C00?style=flat-square&logo=firebase&logoColor=white" alt="Firebase Cloud Messaging">
  <img src="https://img.shields.io/badge/Platform-Android-34A853?style=flat-square&logo=android&logoColor=white" alt="Android">
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="https://github.com/hasan-yasar/wildfire-detection">Backend</a>
</p>

---

A YOLO model watches four camera feeds for smoke and flames. When it detects something, the [Spring Boot backend](https://github.com/hasan-yasar/wildfire-detection) sends a push notification, and people use this app to see the camera and review the alert. Both repositories are part of a graduation project.

<table align="center">
  <tr>
    <td align="center"><img src="docs/images/cameras.png" width="230" alt="Camera grid with one camera in alarm"></td>
    <td align="center"><img src="docs/images/push-notification.png" width="230" alt="Push notification for a new alarm over the camera grid"></td>
    <td align="center"><img src="docs/images/alerts.png" width="230" alt="Alert list grouped by day"></td>
  </tr>
  <tr>
    <td align="center"><b>Live cameras</b></td>
    <td align="center"><b>Push notification</b></td>
    <td align="center"><b>Alerts</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/alert-detail.png" width="230" alt="Alert details with photo"></td>
    <td align="center"><img src="docs/images/statistics.png" width="230" alt="Statistics charts"></td>
    <td align="center"><img src="docs/images/sign-in.png" width="230" alt="Sign-in screen"></td>
  </tr>
  <tr>
    <td align="center"><b>Alert details</b></td>
    <td align="center"><b>Statistics</b></td>
    <td align="center"><b>Sign in</b></td>
  </tr>
</table>

<p align="center">
  <img src="docs/images/full-screen.png" width="720" alt="Full screen live video of one camera"><br>
  <b>Full screen live video</b>
</p>

## Features

| Feature | Description |
|---|---|
| **Live cameras** | Four feeds in a grid. A camera in alarm gets a red frame, and a double tap opens it in landscape full screen |
| **Push notifications** | Delivered in the foreground, in the background, or when the app is closed. Tapping one opens the alert |
| **Alerts** | Grouped by day and filtered by status, with photo and details. Acknowledge an alert or mark it as a false alarm |
| **Statistics** | Detections per day and per camera, false alarm rate, detection and response times |
| **Accounts** | Sign-up with an invite code. Admins can manage users and invite codes, reopen alerts and delete them |
| **Appearance** | Dark and light themes |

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

## Architecture

State is managed with Riverpod, without code generation. Every request goes through a single HTTP client, so authentication and error handling live in one place.

```mermaid
flowchart LR
    U["Screens"] --> R["Riverpod<br/>providers"]
    R --> C["API client<br/>dio"]
    C --> T["Token refresh"]
    C -- "REST, live video" --> B["Backend"]
    F["Firebase Cloud<br/>Messaging"] -- "push notification" --> U
```

### Design decisions

| Problem | Solution |
|---|---|
| Access tokens expire while the app is in use | After a 401 the app refreshes the token once and repeats the request. Parallel requests share the same refresh |
| Tokens on a lost phone | The access token is kept only in memory, and the refresh token in encrypted storage |
| Live video uses data and battery | A small custom MJPEG player streams only while the camera is visible, and reconnects on its own |
| A notification may open the app before sign-in is restored | The alert waits until the session is ready, then opens |
| Hidden buttons are not security | The app hides what a role cannot do, and the backend checks every action |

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

## Tests

```bash
flutter analyze
flutter test
```

## Credits

The [Inter](https://rsms.me/inter/) typeface is bundled under the [SIL Open Font License](assets/fonts/OFL.txt).

The camera footage in the screenshots carries the mark of the Nevada Seismological Laboratory ("Nevada Seismo Lab") and belongs to its owners.
