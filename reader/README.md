# Pocket Letter reader (Flutter web)

Public drop viewer. Asks for a name, then reads Firestore `pocket-letter/{name}Drop`.

## Firebase

This app will not build until you generate `lib/firebase_options.dart` (gitignored). From the **repo root**:

```bash
cd reader
flutterfire configure --project=<your-project-id>
```

See the [root README](../README.md) for the full clone setup.

## Run

```bash
cd reader
flutter pub get
flutter run -d chrome
```

Enter the recipient name (same as the Firestore drop id, without the `Drop` suffix). Spaces and punctuation are stripped.

If reads fail with permission-denied, deploy rules from the repo root:

```bash
firebase deploy --only firestore:rules --project <your-project-id>
```
