# Campus Messenger

BIM493 Mobile Programming I, Assignment 3. Join with a display name and a shared room code. Cloud Firestore streams the latest 100 messages in that room, and Anonymous Authentication gives each participant a UID. The room code acts as an invitation. Share it with the people you want to join.

## Local demo

Use Flutter 3.47.6 Stable, Node.js and Java 21 or later. Run both commands from `hw3/` in separate terminals.

```sh
npx firebase-tools emulators:start --only auth,firestore --project demo-campus-messenger
flutter run -d chrome --dart-define=FIREBASE_EMULATORS=true
```

Open a private browser window for the second participant so the two sessions have separate anonymous accounts. Sign in with different display names and use the same 12-character room code. The Android emulator can connect with the same Dart define using its device ID from `flutter devices`.

## Run with Cloud Firestore

The Android and web builds read their Firebase client configuration from local
`firebase.android.local.json` and `firebase.web.local.json` files. These files
are ignored by Git. See the configuration steps below before building.

Install the APK on two Android devices, enter different display names and join the same room with its 12-character room code. Both devices need internet access.

## Configure a Firebase project

Create a Firebase project, register the Android app as `edu.estu.campus_messenger` and register a Web app for the browser build. Enable Anonymous sign-in under Authentication and create the default Cloud Firestore database. Deploy the included rules from `hw3/`:

```sh
npx firebase-tools login
npx firebase-tools deploy --only auth,firestore:rules --project YOUR_PROJECT_ID
```

Use the Firebase SDK config for the platform you are building. Create `firebase.web.local.json` for Chrome and `firebase.android.local.json` for Android. Map the fields from the matching platform's Firebase client config:

```json
{
  "FIREBASE_PROJECT_ID": "projectId",
  "FIREBASE_API_KEY": "apiKey",
  "FIREBASE_APP_ID": "appId",
  "FIREBASE_SENDER_ID": "messagingSenderId"
}
```

For Android, the corresponding fields in the Firebase config are `project_info.project_id`, `client[].api_key[].current_key`, `client[].client_info.mobilesdk_app_id` and `project_info.project_number`. Choose the client entry for `edu.estu.campus_messenger`.

```sh
flutter pub get
flutter run -d chrome --dart-define-from-file=firebase.web.local.json
flutter build apk --release --dart-define-from-file=firebase.android.local.json
```

The Firestore rules restrict message queries to room members. An authenticated user can register their own membership using the room code. Messages require the sender's own UID and validated text, with a server timestamp. Participants can read and send messages. Editing and deletion are disabled.

Firebase Flutter setup and reference: https://firebase.google.com/docs/flutter/setup
