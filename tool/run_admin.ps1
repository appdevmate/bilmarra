# Runs the admin dashboard in Chrome on this PC, using the Firebase
# emulators (test data only).
# Before: emulators running (firebase emulators:start --project demo-bilmarra)
# and the test admin made once: npm --prefix functions run make-admin
# Usage (from the project folder): .\tool\run_admin.ps1
$ErrorActionPreference = "Stop"
flutter run -d chrome -t lib/main_admin.dart --web-port 5055
