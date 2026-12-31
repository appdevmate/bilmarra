#!/bin/bash
# Every check of the project, one after the other (Linux or macOS; about 15
# minutes). Stops at the first failure. Stop running emulators first: some
# steps use the same ports. Journeys need Playwright with Chromium.
#   tool/check_all.sh            everything
#   tool/check_all.sh quick      without the emulators
set -euo pipefail
cd "$(dirname "$0")/.."
step() { printf '\n== %s\n' "$1"; }

step "Format";          dart format --output=none --set-exit-if-changed lib test integration_test
step "Analyze";         flutter analyze
step "App tests";       flutter test -j 3
step "Backend lint";    npm --prefix functions run lint
[ "${1:-}" = quick ] && exit 0
step "Backend tests";   npm --prefix functions run test:emulators
step "Full server tests"; npm --prefix functions run test:e2e
step "Journeys";        flutter build web --debug --no-web-resources-cdn --no-wasm-dry-run -t integration_test/journeys_test.dart -o build/journeys
npm --prefix functions run build
firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage,functions \
  "npm --prefix functions run seed && node tool/journeys/run.mjs build/journeys"
