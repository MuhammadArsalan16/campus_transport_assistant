# Namal University Mianwali | CSC-331 | Assignment 3 | Campus Transport Assistant | Muhammad Arsalan (NUM-BSCS-2023-34) | 18 Dec 2026

## Task 1. Debugging and performance

The first Flutter analysis reported 24 issues. The old counter test called a missing MyApp class. I replaced it with a login validation test. I removed an unused screen width variable and checked mounted before reading the provider in the home screen callback. This protects the callback if the screen closes before the next frame.

I changed dropdown value to initialValue in Add Route and Edit Route, activeColor to activeThumbColor on the home switch, and withOpacity to withValues in the cards, theme and Add Route screen. I also removed a redundant SQLite import and used stdout for the Dart console demo.

Home selects routes and the favourite and bulletin counts. A Consumer updates the weather card when the API status changes. This avoids rebuilding the route list for weather updates. Photo previews use a limited decode width. The theme uses system fonts to avoid fetching fonts offline.

![Home with existing routes and new actions](screenshots/a3/home.png)

## Task 2. Native features

Open Native features from Home. Geolocator checks the location service and permission before reading coordinates. It estimates straight-line distances to Namal Main Gate and Mianwali City using approximate example coordinates. The stop positions need field verification.

Image Picker opens the camera or photo chooser. Permission Handler requests camera access on Android. The iOS usage descriptions explain access. To attach a JPEG, open New issue, tap Attach photo, select a picture and tap Use photo. The picker checks the JPEG signature and a 10 MB limit.

Sensors Plus displays accelerometer readings in metres per second squared. A stream updates only the readings. On Linux, camera, mobile location and motion readings are unavailable. The screen offers file selection and explains missing hardware. Denial, cancellation and sensor timeouts have fallback states.

![Desktop permissions and hardware availability](screenshots/a3/native.png)

## Task 3. Firebase Authentication

AuthService initializes Firebase before the app uses it. Login checks the email and password length. Registration also checks password confirmation. The form handles wrong credentials, duplicate emails, weak passwords and connection errors. The authStateChanges stream opens Home for a signed-in user and Login after logout. Firebase restores the session on supported devices.

The supplied options are placeholders. Linux and unconfigured devices use a separate local profile. Local mode does not sign in or upload data.

![Login in local mode](screenshots/a3/login.png)

![Invalid credentials form feedback](screenshots/a3/validation.png)

![Registration form](screenshots/a3/register.png)

## Task 4. SQLite extension

I fixed the invalid reports return type to use a list of maps. The web build skips SQLite calls and uses a separate import so it never loads the desktop FFI library.

DatabaseHelper upgrades namal_transport.db from version 1 to 2. It adds reports without dropping routes or saved advisories. Each row has a unique id, userId, routeNumber, description, localImagePath, imageUrl, synced and deleted. The paths identify local and remote photos. The flags record pending changes and deletions. Required fields reject blank text.

![Local report loading state](screenshots/a3/loading.png)

![New issue form with photo control](screenshots/a3/crud.png)

![Empty list after deletion](screenshots/a3/empty.png)

## Task 5. Firestore CRUD

Each report uses users/{uid}/reports/{id}. The UID identifies the owner. The document stores userId, routeNumber, description and imageUrl. The local file path stays on the device. The service creates or updates by document ID, deletes queued records and reads the user's collection from the server. The screen shows errors and allows retry. Firestore rules check the signed-in UID against the path and validate ownership on writes.

## Task 6. Offline sync

On Android and Linux, create and edit save to SQLite first. On the web, the current tab keeps reports in memory. Sync before refreshing or closing the tab. Unsynced web changes are lost on reload. Signed-in users can work with cached reports offline. Deleting hides a report and queues its ID for cloud removal. After reconnecting, tap Sync to Cloud. The app sends pending changes and refreshes SQLite from the server in a transaction. Retrying uses the same document IDs. A failed request leaves changes available for retry. There is no automatic merge of conflicting edits. A pending local edit can overwrite a remote change. Local-mode reports stay separate from Firebase accounts.

![Pending SQLite report and unavailable cloud feedback](screenshots/a3/sync.png)

## Task 7. Storage and Cloud Functions

The app copies a selected JPEG into the documents directory. Sync uploads it to reports/{uid}/{id}.jpg and shows upload progress. It saves the download URL in Firestore. The report displays the local photo when available and otherwise loads the URL. Storage rules check the owner, type and size. Download links should be kept private.

A Cloud Function could run when a report document is created. The backend could check the route, look up the transport officer and send a notification once per report ID. Flutter collects input and displays progress. The backend can use protected credentials and continue after the phone closes. This function is a proposal only.

## Task 8. Part A

1. Debugging finds and corrects faults. The Debug Console shows exceptions and stack traces that help locate the failing line.
2. A selector rebuilds a widget only when selected data changes. A const widget can be reused when its parent rebuilds.
3. Runtime permissions let users control access to private data and hardware. Requirements depend on the platform and sensor. Ordinary accelerometer readings often need no prompt.
4. Firebase Authentication verifies identity and manages sessions. A UID is a stable account identifier used to link a user to records.
5. SQLite stores tables on one device. Firestore stores documents online and allows authorized devices to share data.
6. A collection groups related documents. A document has an ID and named fields. Each report is one document in a user's reports collection.
7. Security rules prevent unauthorized reads and changes even if someone bypasses the app interface.
8. Firebase Storage holds files such as photos. Flutter can use a download URL to display a stored picture.
9. A Cloud Function runs on managed servers after an event or request. Flutter code runs on the user's device. The server can safely perform privileged work.
10. Local storage keeps previous records available without internet. It can queue new changes until the next successful sync.

## Part B. Verification and setup

The project resolved dependencies from the local cache with `flutter pub get --offline`. The command `flutter build web --debug --no-pub --no-wasm-dry-run` returned `Built build/web`. This checks compilation. A live Chrome session was not tested.

- Flutter analysis returned `No issues found! (ran in 0.9s)`.
- The sandbox blocked the local server used by `flutter test`. The runner reported `Failed to create server socket (OS Error: Operation not permitted, errno = 1)` before either test could start. Its summary was `00:00 +0 -2: Some tests failed.`
- Running both test files together directly with Flutter's `flutter_tester` engine returned `00:04 +2: All tests passed!`.

The nine 1440 by 2100 screenshots use AppTheme and the actual Flutter widgets in Linux local mode. Home uses seeded routes and a simulated offline weather error. The tests checked login validation and used in-memory SQLite to create, edit and delete a report. They also checked local sync feedback. These images do not demonstrate a live Firebase connection.

### Firebase setup and device checks

1. Install the Firebase CLI and run `firebase login`. Install the FlutterFire CLI with `dart pub global activate flutterfire_cli`.
2. In the project directory, run `flutterfire configure`. Select the intended Firebase project, Android and Web. Allow the CLI to replace the placeholders in `lib/firebase_options.dart`. Keep service account keys outside the app.
3. In Firebase Console, enable Email/Password under Authentication. Create the Firestore database and Storage bucket. If the bucket was created after configuration, run `flutterfire configure` again to include it.
4. Run `firebase use --add`, select the same project and give it the alias `default`. Run `firebase deploy --only firestore:rules,storage` from the directory containing firebase.json.
5. Run `flutter pub get`, `flutter analyze` and `flutter test`. Start Chrome with `flutter run -d chrome`. On a connected Android device, run `flutter run` and select the device.
6. Register, log out and log back in. Check location and camera permissions on Android and move the phone to check the accelerometer. Attach a JPEG to a report while offline. Reconnect and tap Sync to Cloud. Check upload progress, the stored image and the Firestore URL. Edit and sync twice to check for duplicates. Delete and sync again. Check access using a second account. These live checks are pending.

## Evaluation Rubric Verification Table

| Task | Verification | Marks out of 10 |
| --- | --- | ---: |
| 1. Debugging and performance optimization | Final analysis found no issues. Both tests passed | 1 |
| 2. Native features | Desktop fallback rendered, mobile test pending | 1.5 |
| 3. Firebase setup and authentication | Forms rendered, live sign-in pending | 1.5 |
| 4. Local storage extension | SQLite report CRUD tested | 1 |
| 5. Firestore structure and CRUD | Service and owner rules written, cloud test pending | 1.5 |
| 6. Integrating local storage with Firebase | Local pending state tested, cloud retry pending | 1 |
| 7. Storage and Cloud Functions | Upload code and function explanation, live upload pending | 1 |
| 8. Conceptual understanding and demonstration | Ten answers and nine local screenshots | 1.5 |
