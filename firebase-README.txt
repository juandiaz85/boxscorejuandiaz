Firebase & CI Integration - SoftScore Pro Visual
Package identifier: com.juanjosediaz.softscore

This package includes a GitHub Actions workflow that can build the Android APK in the cloud.
IMPORTANT: For Firebase integration you MUST complete the Firebase console steps below BEFORE building the APK.

1) Create Firebase Project
   - Go to console.firebase.google.com and create a new project (e.g. SoftScorePro).
   - Add an Android app with package name: com.juanjosediaz.softscore
   - Download the generated google-services.json and place it into: android/app/google-services.json
   - (Optional but recommended) Add SHA-1 for authentication features (required for Google sign-in).

2) Add Firebase config (Android)
   - Ensure android/build.gradle has the Google services classpath:
     buildscript { dependencies { classpath 'com.google.gms:google-services:4.3.15' } }
   - Ensure android/app/build.gradle applies the plugin at the bottom:
     apply plugin: 'com.google.gms.google-services'

3) Firestore rules & indexes
   - In Firebase console > Firestore, create a database (test or production) and set rules.
   - For production, use secure rules allowing writes only to authenticated anotador users.

4) Environment & Secrets for CI (GitHub Actions)
   - If you need to inject firebase config or API keys, use Github Secrets.
   - The workflow here builds the APK without secrets, but you must include google-services.json in the repository (or store it as a secret and restore it in the workflow).

5) Build locally (after placing google-services.json)
   flutter pub get
   flutter build apk --release

6) Build in GitHub Actions (cloud)
   - Push this repo to GitHub.
   - The workflow file is at .github/workflows/android-build.yml
   - Enable Actions and run the workflow to produce the APK artifact. The workflow will create an artifact named 'app-release.apk' you can download from the run details.

Files added/modified in this ZIP:
- pubspec.yaml (firebase deps added)
- .github/workflows/android-build.yml (CI workflow to build apk)
- firebase-README.txt (these instructions)

If you want, I can also:
- Embed a helper script that injects google-services.json from an encrypted GitHub secret.
- Implement the Firestore data layer in the Flutter app (I can modify lib/main.dart to use Firebase to sync games and roles).

