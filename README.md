# Bilmarra (بالمرّة)

People already going somewhere bring items for others and earn a fee.
Flutter + Firebase app for Android and iOS. Launch market: Qatar. Arabic + English.
No payments in the app: users agree the fee and payment themselves.

- Rules for contributors and Claude Code: [CLAUDE.md](CLAUDE.md)
- What to build: [docs/SPEC.md](docs/SPEC.md)
- Status: [docs/PROGRESS.md](docs/PROGRESS.md)

## Status
- Phase 1 (UI foundation): done. Trips are still **sample data**.
- Phase 2 (sign-in and accounts): runs on the **Firebase Local Emulator
  Suite** (test servers on your PC, project `demo-bilmarra`). No real
  Firebase project yet, no cost, no real SMS.

## Run on an Android emulator (Windows PC)
1. Install Flutter 3.50.3 stable and Android Studio (with an Android emulator).
   In Android Studio's SDK Manager, also install NDK 28.2.13676358.
   Run `flutter doctor` and fix anything red.
2. Start an emulator from Android Studio (Device Manager).
3. In this folder run:
   ```
   flutter pub get
   flutter gen-l10n
   flutter run
   ```
4. Check: splash → language → onboarding → home; switch Arabic/English and
   dark mode in Profile; open "I'm Going" and publish a trip.

## Run the test servers (Firebase emulators) on the PC
Sign-in needs the emulators running. You need Node.js 22, Java 21+ and the
Firebase CLI (`npm install -g firebase-tools`).
```
npm --prefix functions install
npm --prefix functions run build
firebase emulators:start --project demo-bilmarra
```
Then, in a second terminal, `flutter run` as above. Debug builds connect to
the emulators automatically (Android emulator: 10.0.2.2).
- Emulator UI: http://localhost:4000 (users, data, phone codes, email links).
- Seed the emulator (policy versions + SAMPLE places, travelers and 40 trips;
  demo projects only): `npm --prefix functions run seed`. Run it again to refresh trip times.
- Real Android phone by USB (simplest): `.\tool\run_on_phone.ps1` (Windows
  PowerShell; emulators running, USB debugging on). The phone reaches the
  emulators through the cable, so no firewall or firebase.json change.
- Real phone on the same Wi-Fi: `flutter run --dart-define=EMULATOR_HOST=<PC IPv4>`.
  The emulators listen on 127.0.0.1 only (safer). For a real phone, change
  each `host` in firebase.json to `0.0.0.0` on your PC for that test only, and
  do not commit that change. Also allow ports 9099, 8080, 5001 and 9199 in
  the Windows firewall.
- Phone sign-in: no SMS is sent. Open
  http://127.0.0.1:9099/emulator/v1/projects/demo-bilmarra/verificationCodes
  to see the code. Email links: same address ending in `/oobCodes`.
- Google / Apple buttons open a "test account" dialog in debug builds.

## Checks
```
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
npm --prefix functions run lint
npm --prefix functions run build
firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
flutter test integration_test   # device or emulator + running emulators
```
