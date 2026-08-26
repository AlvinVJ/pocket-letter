# Pocket Letter admin (Flutter web)

Write and publish drops to Firestore `pocket-letter/{userId}Drop`. Google sign-in required. Writes only succeed for the UID in `firestore.rules`.

## Firebase

This app will not build until you generate `lib/firebase_options.dart` (gitignored). From the **repo root**:

```bash
cd admin
flutterfire configure --project=<your-project-id>
```

Put your Auth UID in `firestore.rules` (see the [root README](../README.md)).

## Run

```bash
cd admin
flutter pub get
flutter run -d chrome --dart-define=LETTER_PUBLIC_BASE_URL=https://YOUR_READER_SITE.web.app
```

Sign in with the Google account whose UID is in `firestore.rules`. Recipient name must match the name they enter in the reader.

`LETTER_PUBLIC_BASE_URL` is the public reader Hosting URL. Settings uses it in the copyable “how to open” message.

## Hosting

1. Console → Hosting → Add another site for admin (reader can be a second site).
2. Add those domains under Authentication → Settings → Authorized domains.
3. Bind and deploy from the repo root:

```bash
firebase target:apply hosting admin YOUR_ADMIN_SITE_ID --project <your-project-id>

cd admin
flutter build web --release --dart-define=LETTER_PUBLIC_BASE_URL=https://YOUR_READER_SITE.web.app

cd ..
firebase deploy --only hosting:admin --project <your-project-id>
```

Also deploy rules if client writes fail:

```bash
firebase deploy --only firestore:rules --project <your-project-id>
```
