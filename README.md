# Pocket Letter

Two Flutter web apps that share one Firebase project:

- `reader/` — public letter viewer
- `admin/` — write, history, and settings (Google sign-in)

Letters live in Firestore at `pocket-letter/{userId}Drop`.

## Clone setup (required)

`admin/lib/firebase_options.dart` and `reader/lib/firebase_options.dart` are **gitignored**. The repo will not compile until you generate your own.

1. Create a Firebase project (Firestore + Authentication with Google + Hosting).
2. From this repo root, generate options for **both** apps:

```bash
dart pub global activate flutterfire_cli
firebase login

cd reader
flutterfire configure --project=<your-project-id>

cd ../admin
flutterfire configure --project=<your-project-id>
```

That writes `lib/firebase_options.dart` in each app. Keep those files local; do not commit them.

3. In `firestore.rules`, replace the hardcoded admin UID with your Google account’s Firebase Auth UID (Authentication → Users after you sign in once).
4. Create `.firebaserc` (not committed if you gitignore it) so the CLI knows your project and Hosting targets. See [firebase.json](firebase.json) for targets `reader` and `admin`.

```bash
firebase use --add
firebase target:apply hosting reader YOUR_READER_SITE_ID --project <your-project-id>
firebase target:apply hosting admin YOUR_ADMIN_SITE_ID --project <your-project-id>
```

## Run

```bash
cd reader && flutter pub get && flutter run -d chrome
```

```bash
cd admin && flutter pub get && flutter run -d chrome \
  --dart-define=LETTER_PUBLIC_BASE_URL=https://YOUR_READER_SITE.web.app
```

Admin Settings copies that URL into the share message. Recipient names in admin must match what the reader types (letters and digits, `_` and `-` only).

## Deploy

```bash
cd reader && flutter build web --release
cd ../admin && flutter build web --release \
  --dart-define=LETTER_PUBLIC_BASE_URL=https://YOUR_READER_SITE.web.app
cd ..
firebase deploy --only hosting,firestore:rules --project <your-project-id>
```

Add both Hosting domains under Authentication → Settings → Authorized domains so Google sign-in works on the admin site.

More detail: [reader/README.md](reader/README.md), [admin/README.md](admin/README.md).
