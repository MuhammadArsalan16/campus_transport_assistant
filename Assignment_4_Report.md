# Campus Transport Assistant

**Namal University Mianwali | CSC-331 | Assignment 4 | CLO-3**

Muhammad Arsalan (NUM-BSCS-2023-34) | 18 Dec 2026

Students use this app to find a campus bus, check pickup times and weather, set a reminder and report transport problems. This version extends the same Flutter project used in Assignments 1 to 3.

**Verification status.** Static analysis and nine automated checks passed. A web release compiled. Android installation, physical screenshots and live service checks remain outstanding. The verification log is in `evidence/a4/verification.txt`.

## 1. Advanced API communication

A missing weather field could previously appear as a zero reading. ApiService now checks the temperature, wind speed, weather code and timestamp before building an advisory. It uses the Dart http package for an asynchronous HTTPS GET to Open-Meteo. The request sends an Accept header for JSON and query parameters for the existing Mianwali coordinates, current weather and Asia/Karachi time. This read needs no request body or paid key.

Each attempt has an eight-second timeout. A network error, timeout or HTTP 500, 502, 503 or 504 gets one retry after 750 milliseconds. Other failures show an error with retry and saved advisory options. Route creation no longer sends route information to a demonstration server.

## 2. Interface and navigation

The Material theme keeps navy headings, teal accents and rounded cards. Home connects routes, weather, account controls, reports and native features. The route heading wraps on narrow screens. AnimatedSize adjusts the weather card as results arrive. StatusNote uses a short transition and a screen reader announcement for feedback in reminders, reports and photo selection. Report loading, empty, pending and error states remain separate.

## 3. Firebase and offline reports

Firebase Authentication routes signed-in users to Home. Android saves issues to SQLite first. Sync checks the current UID, sends pending edits or deletions to `users/{uid}/reports/{id}`, then retrieves the server collection. Stable document IDs prevent duplicate creates. Failed requests leave local changes available for retry. A successful refresh removes records absent from the server. Browser changes remain in memory until sync or tab closure.

The existing project is campus-transport-assistant, with Firestore in asia-south1. The supplied setup uses Spark and excludes Cloud Storage because enabling it would require a billing upgrade. Camera photos stay linked by a local path. Sync sends report text without uploading a file or its path. Existing image URL fields remain compatible. A photo taken on one device will not appear on another through this workflow.

## 4. Native features and notifications

The native screen explains location and camera use. Location calculates approximate distances to stops on the device. The user can attach a JPEG, check accelerometer readings, retry denied access or open app settings. Stop positions are estimates. Route details offers a one-time pickup reminder. Permission Handler requests notifications when a time is chosen. Android posts a private notification with the route number. Tapping it passes the route ID to Flutter, which opens the matching details after sign-in and route loading.

## 5. Background scheduling

The Flutter method channel calls Android AlarmManager. An inexact wake-up alarm triggers a private broadcast receiver even when the app is in the background. The receiver uses a local notification channel and needs no network. Each route can have one pending reminder. A later choice replaces it. A past clock time means the next day. Cancellation and route deletion clear the alarm.

Android can delay delivery in power-saving modes. A reboot or force-stop can clear alarms. Disabled notification permission or a muted channel can prevent delivery. The app requests no exact-alarm or continuous background location permission. Physical delivery and tap behavior remain unverified.

## 6. Debugging and performance

- Removed the Storage dependency from sync. Previously the code opened a Storage reference even for a text-only issue. This could block a valid Firestore operation on the chosen plan.
- Rejected incomplete weather responses before display and removed the simulated error switch. Invalid-input tests passed.
- Provider ignores overlapping weather requests and reuses a successful reading for ten minutes on ordinary refresh. Explicit refresh bypasses the cache. HTTP clients close after each attempt.
- Flutter's debugOnRebuildDirtyWidget hook counted StatusNote builds. After a message changed, the transition ran for multiple test frames with zero additional StatusNote builds. A 280-pixel layout test also passed. This measures widget rebuilds only. Phone frame rate and memory were not measured.

## 7. Testing and security

`flutter analyze` returned `No issues found! (ran in 1.1s)`. The standard `flutter test` server could not bind to localhost and returned `00:00 +0 -3: Some tests failed.` All three files failed to load before assertions ran. The same files were compiled and run directly with Flutter's test engine. It returned `00:01 +9 ~1: All tests passed!` The one skipped item was the optional Assignment 3 screenshot generator.

| Check | Expected result | Observed outcome |
|---|---|---|
| Empty credentials and registration navigation | Show validation and return to login | Both passed |
| Reminder time today and year rollover | Select the next occurrence | Both passed |
| HTTPS request, retry policy and malformed input | Use local time, retry transient failures and reject invalid data | Three passed |
| Narrow screen and transition | Fit content and avoid repeated parent builds | Both passed |
| Valid account and logout | Restore session and return to login on logout | Pending live test |
| Weather online and disconnected | Show live reading or retry with saved records | Pending live test |
| Offline issue, reconnect, edit and delete | Keep local edits and sync each ID once | Pending device test |
| Other account reads a report | Firestore rejects access | Rules reviewed, live denial pending |
| Denied camera, location or notification access | Explain retry or settings | Pending device test |
| Reminder with app backgrounded | Show notification and reopen the selected route | Pending device test |

The Firestore rules require authentication and match the UID in the path. Writes also check ownership and allowed fields. The unused Storage rules restrict files by UID and check JPEG metadata and size. Their deployment is outside this release. Checksums confirmed that firebase_options.dart and firestore.rules were unchanged. The application limits issue fields, disables Android backup and cleartext traffic, and keeps the receiver private. No service account or signing key was added. SQLite is local app storage and is not separately encrypted.

## 8. Deployment and release notes

**Version 1.4.0+4.** Android is the primary target. The app keeps the existing Firebase application ID, uses a bus launcher icon and displays Campus Transport Assistant. Provider manages shared state. SQLite stores routes, advisories and reports. Geolocator, Image Picker, Sensors Plus and Permission Handler support native features. Firebase Core, Auth and Firestore connect the backend. Unused Google Fonts and Firebase Storage dependencies were removed.

Dependencies resolved with `flutter pub get --offline`. The online operation timed out. The release web build succeeded in `build/web`. Android resources linked, Kotlin compiled independently and the ARM64 Flutter release library was generated. Gradle could not obtain a usable wildcard IP, so neither APK assembled. The library is not an installable APK. The existing Android release configuration uses a debug signing key for classroom testing. It is unsuitable for store publication.

For a normal build environment, open the project root, resolve dependencies with `flutter pub get`, and run `flutter analyze` and `flutter test`. The Android release command is `flutter build apk --release`. The existing Firebase configuration and Firestore rules are retained. No Storage deployment is required.

## 9. Final demonstration and evidence

The intended sequence is sign-in, route search, weather refresh, route details, reminder scheduling, notification tap, photo attachment, offline report creation, reconnection and manual sync. ADB could not start its listener and the execution environment exposed no USB device directory. No Android installation or phone capture was possible. No desktop or simulated screenshots are presented as phone evidence.

## Evaluation Rubric Verification Table

| Task | Evidence and remaining checks | Marks |
|---|---|---:|
| 1. Advanced API communication | ApiService and three request and response checks. Live request pending | 1 |
| 2. UI design and integration | StatusNote, animated weather card, navigation and layout tests | 1.5 |
| 3. Firebase backend | UID checks and Spark text sync. Live CRUD pending, Storage excluded | 1.5 |
| 4. Native features and notifications | Permission handling and compiled Android receiver. Device checks pending | 1 |
| 5. Background services | AlarmManager and two time tests. Delivery pending | 1 |
| 6. Debugging and optimization | Analyzer, request controls and rebuild measurement | 1.5 |
| 7. Testing and security | Nine automated checks, rules review and pending test plan | 1.5 |
| 8. Deployment and packages | Web release and Android compilation checks. APK and installation pending | 0.5 |
| 9. Final demonstration | Workflow documented. Physical demonstration and screenshots pending | 0.5 |
| Total available | Rubric weights, not awarded marks | 10 |
