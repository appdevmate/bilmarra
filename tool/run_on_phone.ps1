# Runs the app on a real Android phone over USB, using the Firebase
# emulators on this PC (debug build, test data only).
# Before: emulators running (firebase emulators:start --project demo-bilmarra),
# phone connected by USB with USB debugging on.
# Usage (from the project folder): .\tool\run_on_phone.ps1
param(
  [string]$Adb = "C:\Android\SDK\platform-tools\adb.exe"
)
$ErrorActionPreference = "Stop"

# First connected device that is not an emulator.
$serial = & $Adb devices |
  Select-String -Pattern "^(\S+)\s+device$" |
  ForEach-Object { $_.Matches[0].Groups[1].Value } |
  Where-Object { $_ -notlike "emulator-*" } |
  Select-Object -First 1
if (-not $serial) {
  Write-Error "No phone found. Connect it by USB and allow USB debugging."
}

# The phone reaches the PC emulators through the cable (auth, firestore,
# functions, storage). This resets when the cable is unplugged.
foreach ($port in 9099, 8080, 5001, 9199) {
  & $Adb -s $serial reverse "tcp:$port" "tcp:$port" | Out-Null
}
Write-Host "Phone $serial connected to the emulators on this PC."

flutter run -d $serial --dart-define=EMULATOR_HOST=127.0.0.1
