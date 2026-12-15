# Bilmarra (بالمرّة)

People already going somewhere bring items for others and earn a fee.
Flutter + Firebase app for Android and iOS. Launch market: Qatar. Arabic + English.
No payments in the app: users agree the fee and payment themselves.

- Rules for contributors and Claude Code: [CLAUDE.md](CLAUDE.md)
- What to build: [docs/SPEC.md](docs/SPEC.md)
- Status: [docs/PROGRESS.md](docs/PROGRESS.md)

## Status
Phase 1 (UI foundation) uses **sample data only**. No backend is connected yet.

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

## Checks
```
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```
