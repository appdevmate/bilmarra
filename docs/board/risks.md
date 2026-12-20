# BLM risks

| ID | Risk | Impact | Owner | Mitigation | Status |
|---|---|---|---|---|---|
| BLM-R-0001 | Cloud machine cannot install the Android SDK; the app has not run on a device yet | Platform-specific bugs found late | mobile-release-engineer | Owner runs the emulator check each phase; widget tests cover layout in ar/en | Open (Phase 1 check passed 15 Dec 2026) |
| BLM-R-0002 | No iOS build possible without a Mac | iOS issues found late | ios-native-developer | Mac or CI with macOS before Phase 11 | Open |
| BLM-R-0003 | App ID can only change before first release | Store identity locked | Owner | Confirm final ID before first upload (ADR 0003) | Open |
| BLM-R-0004 | Firestore region cannot change after creation | Latency / data residency | Owner | Confirm me-central1 before creating the project | Open |
| BLM-R-0005 | Users arrange payment outside the app | Fraud, disputes | Product / legal | Safety tips in app, ToS wording, report/block, reviews | Open |
| BLM-R-0006 | Company agents and skills are on Sami's PC, not in cloud sessions | Reviews use repo stand-in agents | Orchestrator | Sync .claude/agents with company versions | Open |
| BLM-R-0007 | Real Google / Apple sign-in and real SMS untested until a real Firebase project exists | Sign-in bugs found late | mobile-integrations-specialist | Emulator tests now; real-device test right after the owner approves a project | Open |
| BLM-R-0008 | Photo EXIF removal happens only in the app; a modified client could upload a photo with location data (profile photos, and request photos seen by strangers from Phase 5) | Privacy | firebase-backend-engineer | Server-side re-encode (Storage trigger) before real users: a release blocker | Open (blocker) |
| BLM-R-0009 | Contact-detail filter in names, bios, trip notes and request text (item, description, brand, instructions, offer notes) is soft (can be bypassed with words) | Users share contacts publicly | mobile-security-specialist | Report button and moderation (Phase 9) | Open |

| BLM-R-0010 | travelerSummary copied onto trips can go stale (name, photo) or stay visible after deletion/suspension | Wrong or removed person shown | firebase-backend-engineer | Phase 4: onUserProfileWritten refreshes summaries, cancels trips on suspension; deletion removes trips | Closed (Phase 4) |
| BLM-R-0011 | Guests can read exact trip times of a named traveler (when they are away) | Privacy / safety | mobile-security-specialist | Phase 4: guests read only trips_public with rounded times, no notes | Closed (Phase 4) |
| BLM-R-0012 | Search limits: non-default sorts see only the first 100 trips; a search matching more than 30 places is cut | Users miss trips as the catalog grows | flutter-architect | Shown on screen; revisit in Phase 10 (BLM-T-0044) | Open |
| BLM-R-0013 | Composite indexes are not checked by the emulator | Queries fail on a real project | firebase-backend-engineer | indexes.test.ts checks the list; check after first deploy | Open |
| BLM-R-0014 | Guest copy keeps travelerId and traveler name/photo (guests can group trips by person) | Privacy (small: no contact details, guests cannot open profiles) | mobile-security-specialist | Owner to accept before release, or drop the fields from trips_public | Open (owner) |
| BLM-R-0015 | Any signed-in user reads exact trip times and notes; one sign-up gets past guest rounding | Privacy / safety | mobile-security-specialist | Consider needing a profile + phone to read trips (later phase) | Open (owner) |
| BLM-R-0016 | iOS: phone preferences (trip draft, searches) go into iCloud/device backup | Privacy (own account only) | ios-native-developer | Store in a file excluded from backup, later phase | Open |
| BLM-R-0017 | Profile edits rewrite up to 5 trips and their guest copies each time | Cost | firebase-backend-engineer | Writes only when public fields change; watch costs after launch | Open |
| BLM-R-0018 | audit_log keeps only the actor type, not the user id | Phase 9 abuse checks cannot trace who did what | mobile-security-specialist | Add actor uid (admin-only) before Phase 9 | Open |
| BLM-R-0019 | Product link block list can be bypassed (new or unknown domains) | Contact details passed through links | mobile-security-specialist | App shows only the host and copies the link (never opens it); trailing-dot hosts handled; report button; moderation (Phase 9) | Open (accepted for Phase 5) |
| BLM-R-0020 | Item photos are not re-encoded on the server: createRequest checks type, size, age and JPEG start bytes, but the file is stored as uploaded (a modified app could leave EXIF/GPS or malformed data) | Privacy / device safety | firebase-backend-engineer | Re-encode and strip metadata server-side before public launch (BLM-T-0064) | Open (Medium) |
