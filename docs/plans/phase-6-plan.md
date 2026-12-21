# Phase 6 plan: chat between the two people of a request

- Status: v2.1, company plan review done (section 10). Waiting for the
  owner's OK. Nothing is
  built yet.
- Date: 21 Dec 2026
- Board: BLM-T-0066 (plan). Build tasks start only after the owner's OK.
  Carry-over: BLM-R-0020 / BLM-T-0064 (item photo not re-encoded on the
  server), see D4.
- Spec sections (SPEC 29 phase map): 14 (real-time chat).
- Exit check (Fact, from SPEC 29): only the two people of a request can
  read its conversation (rules test); report and block work; a phone
  number is shared only by its owner.
- Staff (doers): product-manager + business-analyst (plan),
  firebase-backend-engineer (callables, rules, Storage rules, photo
  re-encode), senior-flutter-developer (data layer, controllers),
  flutter-ui-developer (chat screen, badges), mobile-qa-automation-engineer
  (test plan). Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer,
  mobile-qa-automation-engineer (senior-flutter-developer checks QA's
  tests).

Labels: **Fact** = checked in the spec, repo or an official source.
**Assumption** = believed true, to be checked during the build.
**Proposal** = our recommendation, needs the owner's OK.

## 1. Cost and safety

- Fact: everything runs on the Firebase Emulator Suite (`demo-bilmarra`).
  No real project, no Blaze plan, no cost, no deploy.
- Fact: no payment or money feature. Chat has no "pay", "send money" or
  invoice buttons. The safety note stays: "Agree how and when you pay.
  Bilmarra does not handle payments."
- Fact: the Emulator Suite has no Cloud Messaging (FCM) emulator (the
  official list covers Auth, Firestore, Realtime Database, Storage,
  Functions, Hosting, Pub/Sub, Eventarc, Extensions, Data Connect, App
  Hosting: https://firebase.google.com/docs/emulator-suite). So real push
  messages cannot be tested in Phase 6. Push is Phase 8 (notifications);
  Phase 6 shows unread counts inside the app.
- Fact: a phone number is shown only if its owner shares it in an order
  chat (owner rule, CLAUDE.md, SPEC 14). Never automatic.

## 2. What the user will be able to do

Both people of a request (the customer and the traveler):
1. Open "Chat" from the request page. The button shows the unread count,
   for example "Chat (3)".
2. Send text messages (1-1000 characters). Messages appear live, with the
   time (for example "10:42"), grouped by day ("Today", "Yesterday",
   "18 Dec").
3. Send a photo (one per message, from camera or gallery) with an
   optional caption. The traveler can mark a photo as a "Receipt" after
   the fee is agreed (SPEC 14 "purchase receipt images").
4. See "Seen" under their last message once the other person has read it
   (read receipts).
5. See unread counts: on the request page "Chat (3)", on each row in
   "My requests" (a dot and number), and on the "My requests" tab icon
   (total).
6. After the fee is agreed, tap "Share my number". A confirm dialog shows
   the number and says "Only <name> will see it. You can stop sharing at
   any time." The number appears as a message card with "Call" and
   "Copy". "Stop sharing" removes it from the chat (Fact: what the other
   person already saw cannot be taken back; the dialog says so).
7. Block the other person (menu): "Block <name>?" with what happens (D3).
   Unblock from Settings > Blocked people.
8. Report the conversation (menu): reason (scam, offensive, contact info,
   prohibited item, other) and an optional note (0-300).
9. A short safety bar at the top of every chat: "Never pay before you
   agree. Do not share bank or card details." (information only).

When the chat is closed (D1), the messages stay readable, the input bar
is replaced by a short line, for example "This request was cancelled. The
chat is now read-only."

## 3. When chat is open (Proposal D1)

| Request status | Chat |
|---|---|
| submitted, reviewing, negotiating | open (text and photos). No "Share my number" yet |
| (Fact) | the conversation document is made by `createRequest` in the same transaction, so the chat exists (empty) from the first moment |
| quote_accepted (fee agreed) | open, plus "Share my number" and "Receipt" photos |
| rejected, cancelled, expired | read-only |
| blocked by either person | read-only for both (D3) |
| quote_accepted, then Phase 7 order | stays open; Phase 7 closes it when the order ends |

Server field `conversations.state` (open / read_only) and a neutral
`closedReason` (one neutral value, `closed`, whatever the cause) decide this. Request close, block,
suspension and (Phase 7) order end all set it. The app and the callables
read only this field, so Phase 7 needs no change to chat code.

Reason: the two people must talk before they agree a fee and how to pay
(owner rule: "in chat or by phone"). The phone number waits until the fee
is agreed, so it never goes to someone who has not committed.

## 4. Backend (Cloud Functions, TypeScript, 2nd gen)

All chat writes go through callables. The app never writes chat documents
(golden rule style; lets the server check status, block, limits and text).
Reading is live with Firestore listeners.

| Callable | What it does |
|---|---|
| `sendMessage` | {requestId, clientMessageId, text?, withPhoto?, kind: text/photo/receipt}. Caller is a party, has a profile and phone, not suspended, `conversations.state` is open. Text 1-1000 (0-300 caption with a photo), trimmed. Message id = `{uid}_{clientMessageId}` (strict format), so a retry or double tap is one document get and sends once. A photo is always taken from `chat_uploads/{callerUid}/pending.jpg`; the app never sends a path. In one transaction: message + conversation `lastMessageAt`, `lastMessage` preview (80 chars; fixed labels "Photo" / "Phone number shared", never the number), the other person's `unread +1`, and their `chat_state/{uid}.unreadTotal +1` |
| `markConversationRead` | Sets the caller's `unread` to 0, lowers `chat_state.unreadTotal` by the same amount, sets `lastReadAt`. The app calls it only when its unread count is above 0, debounced |
| `sharePhone` | Only when status is quote_accepted. Reads the caller's phone from `user_private` (never from input), adds a `phone` message and sets `phoneShared[uid]=true`. A second call does nothing |
| `stopSharingPhone` | Removes the number from the caller's phone message(s) (text becomes empty, `removed: true`), sets `phoneShared[uid]=false` |
| `blockUser` / `unblockUser` | Input `{requestId}` only (never a raw uid): the server finds the other person from the request; the caller must be a party. Writes `blocks/{uid}_{otherUid}`. Effects in D3. `unblockUser` takes `{blockId}` (strict format); the server checks `blocks/{blockId}.uid` is the caller, else not-found. Unblock does not reopen anything |
| `reportContent` (extended) | New `targetType: "conversation"` (targetId = requestId). Caller must be a party. The server copies the last 30 messages into the report as evidence (message id, senderId, kind, text, photo path, createdAt). Phone messages are copied as `kind: phone` only, never the number. One report per person per conversation |

Every chat callable: the shared callable options (App Check on outside
the emulator), one error ("not-found") for a missing request and for
"not a party", strict key lists.

Phone safety (all tested): the number lives only in the `phone` message.
It is never in `lastMessage`, report evidence, `audit_log` or function
logs. When a request closes (rejected, cancelled, expired, suspension) or
either person blocks, the server removes both shared numbers (same as
Stop sharing).

Text rules (Fact from earlier phases: the soft filter `hasContactOrLink`
in validation.ts): chat text that looks like a phone number, email or link
is refused with "Use Share my number to share your phone. Links and
emails are not allowed in chat." This keeps one path for phone numbers
(owner rule) and stops off-app contact before an agreement. Known limit:
the filter can be bypassed with words (BLM-R-0009, unchanged).

Photos: the same one-slot upload as Phase 5 (one photo at a time; the
photo button waits while an upload runs) (`chat_uploads/{uid}/pending.jpg`, like `request_uploads`),
the app strips location data, the server checks type, size (max 5 MB),
age and JPEG bytes, then (Proposal D4) decodes and re-encodes it with
`sharp` (pixel limit 24 MP, fail on bad data, always JPEG out), which drops
all metadata, and stores it at
`chat_photos/{requestId}/{messageId}.jpg` with no download token. Only the
two people can read it. The Storage read rule copies the Phase 5
`requestAllowsPhoto` pattern: strict id formats, the caller is a party,
and the message still names that photo and is not removed or deleted.
New `chat_uploads` upload rule copies `request_uploads`.

Limits (Proposal, part of D2): 200 messages a day per person, 30 photos a
day per person, 20 messages a minute (burst), 10 blocks a day, 10
reports a day. Rate limits use the existing `rate_limits` counters with
one key per window (`sendMessage_min`, `sendMessage_day`,
`sendPhoto_day`); `markConversationRead`, `sharePhone`,
`stopSharingPhone`, `blockUser` and `unblockUser` are also limited. Keys
listed in config.ts and tested.

Other backend changes:
- Account deletion: the deleted person's messages lose text and photos
  (`deleted: true`), their `lastMessage` previews are cleared, their
  chat photo files are deleted, phone messages are removed, their blocks
  and `chat_state` are removed (BulkWriter, bounded, tested with many
  messages); the other person keeps the conversation with "Deleted
  user". Report evidence is kept for moderation (legal hold, written in
  ADR 0009 and the privacy notes).
- Suspension: chats of a suspended user become read-only (through the
  request close that Phase 5 already does).
- Every close path (reject, cancel, the expiry job, trip close, suspension,
  block, account deletion) sets the conversation `state=read_only` and
  `closedReason=closed` and removes both shared numbers, in the same
  transaction as the request change. One test for each path.
- Every chat action that changes access (share, stop, block, unblock,
  report) is written to `audit_log` without message text or numbers.
  The actor uid is added to `audit_log` now (admin-only), which closes
  BLM-R-0018, so a block that cancels an agreed request is traceable.
- New ADR 0009 (chat): pinned versions and reasons for `url_launcher`
  (tel: only) and `sharp`; no backfill for older requests (emulator data
  only); callables for writes, listeners for reads,
  conversation id = request id, Storage layout, re-encode.

## 5. Data model and security rules

| Collection | Key fields (all server only) | Client write | Read |
|---|---|---|---|
| `conversations/{requestId}` | requestId, tripId, participantIds[2], customerId, travelerId, state (open/read_only), closedReason (neutral), lastMessage{preview, kind, senderId}, lastMessageAt, unread{uid: n}, lastReadAt{uid: time}, phoneShared{uid: bool}, createdAt | none | the two people only (rule: `request.auth.uid in resource.data.participantIds`); lists must filter `participantIds array-contains` own uid, at most 20 |
| `conversations/{id}/messages/{messageId}` (id = `{uid}_{clientMessageId}`) | senderId, kind (text/photo/receipt/phone/system), text, photoPath, phone (phone kind only), removed, deleted, createdAt | none | the two people only (rule reads the parent conversation); lists at most 50 |
| `chat_state/{uid}` | unreadTotal | none | owner only (one listener for the tab badge) |
| `blocks/{uid}_{otherUid}` | uid, blockedUid, blockedSummary{displayName}, createdAt | none | the blocker only (get when `resource.data.uid` is the caller; lists filter `uid ==` own uid, at most 20). The blocked person cannot read it |
| `reports` | add targetType `conversation`, `evidence[]` (max 30) | none | none from the app |

Fact: the conversation id is the request id, so one request has exactly
one chat and the rules can name it.

Indexes: `conversations` (participantIds array-contains, lastMessageAt
desc) for the My requests unread dots (paged like My requests); messages ordered by `createdAt` (single field,
automatic). Added to firestore.indexes.json and indexes.test.ts.

Paging: one live listener on the newest 50 messages (createdAt desc,
limit 50); older pages are one-time `startAfter` reads, merged by id like
`MyRequestsController`.

data-model.md: add `blocks`, `chat_state`, the state fields and the index;
replace the Phase 6 draft rows (they said "limited (read
receipts)" client writes and "create own" messages; both become "none",
callables only).

## 6. App changes

- `lib/features/chat/` (domain, data, application, presentation), same
  layers as `requests`: `ChatRepository` (reads) and `ChatActions`
  (callables), both replaceable in tests (this also settles the split
  left open in ADR 0008).
- Chat screen: route `/orders/requests/:id/chat`, added to the protected
  routes and the return-path allow-list (new exact regex; redirect tests
  incl. a deep link while signed out). Bubbles at start/end (never left/right),
  time and "Seen", day headers, photo bubbles (tap to view full screen),
  phone card (Call opens the phone dialer with `tel:`; Copy), input bar
  with photo button, sending / failed ("Tap to retry") states, Load older
  messages (50 a page), loading / empty ("Say hello and agree the
  details") / error states, read-only line, safety bar, menu (Share my
  number, Stop sharing, Block, Report).
- Request page: "Chat (n)" button. My requests rows: unread dot, from
  one shared conversations list (not one listener per row). Tab badge:
  `chat_state.unreadTotal` ("9+" above 9).
- Receipt photo hint: "Hide card numbers before you send" (information).
- Settings > Blocked people (list, Unblock).
- All new text in ARB (ar + en), RTL, 2x text, screen reader labels
  ("Message from Ahmed, 10:42, seen").
- One new app package: `url_launcher` (Fact: not in pubspec.yaml yet),
  only to open the phone dialer from the shared number card (`tel:`).
  It never opens web links (Phase 5 rule kept).

## 7. Tests

- Rules (emulator): a stranger, a guest and a third user cannot read the
  conversation, its messages, photos or blocks; nobody can write them
  from the app; list without the `array-contains` filter is refused; a
  party can read the empty chat of a new request; the blocked person
  cannot read the block; Storage photo read stops once the message is
  removed.
- Backend: every callable's checks (party, profile, phone, suspended,
  status D1, block D3, limits, text filter, key lists); `clientMessageId`
  sends once; unread counts with two senders at once; share phone only
  after agreement and only the caller's own number (input phone ignored);
  stop sharing removes it; block effects; report evidence copied and one
  report per person, evidence without numbers; the number never appears
  in previews, audit_log or logs; numbers removed when the request closes
  or on block; the blocked person sees only a neutral reason;
  unread total right after two senders at once; one error for missing
  and not-a-party; account deletion scrub with many messages; photo
  re-encode drops EXIF GPS (test photo with GPS tags), refuses a
  non-image and a huge image; the app cannot choose the photo path.
- e2e (emulators + functions): two users chat, read receipt, share and
  stop sharing, block closes the chat.
- App: unit (mappers, day grouping, unread badge text), widget (chat in
  en and ar, RTL bubble sides, 2x text, read-only, failed send retry,
  phone card only for the shared number, blocked list).
- Not testable in the cloud: push (no FCM emulator; Phase 8), real device
  camera (owner phone check).

## 7a. Phase 6 exit check mapping

| Exit check | Test |
|---|---|
| Only the two people read the chat | rules test "conversation privacy" (stranger, guest, third user) |
| Report and block work | backend "block" and "report conversation"; e2e block; widget block / report dialogs |
| Phone shared only by its owner | backend "sharePhone uses own number, only after agreement"; rules: no client writes; widget phone card |

## 8. Decisions for the owner

- D1 When chat is open (Proposal): from the moment the request is sent
  until it is closed; read-only after. Alternative: only after the fee is
  agreed (less spam, but no way to talk before agreeing).
- D2 Limits (Proposal, becomes a business rule): text 1-1000 characters,
  photo caption 0-300, photo max 5 MB, 200 messages and 30 photos a day,
  20 messages a minute; phone numbers, emails and links typed in chat are
  refused (use "Share my number"); "Share my number" only after the fee is
  agreed.
- D3 What Block does (Proposal): the chat becomes read-only for both; the
  blocked person cannot send new requests to the blocker's trips, and the
  blocker cannot send requests to theirs; open requests between them close
  as `cancelled`; an agreed request also closes (trip place freed),
  because without chat the two cannot arrange the handover. The other
  person is not told they were blocked: they see only "This chat is
  closed" and the request says "closed" (the real reason is kept for
  admins only). From Phase 7, blocking during an active order goes
  through the order state machine, not a direct cancel. Alternative:
  block only stops chat; requests stay.
- D4 Photos (Proposal): photos and receipt photos in chat, seen by the two
  people only, and the server re-encodes every photo (chat and Phase 5
  item photos and profile photos), which closes risks BLM-R-0020 /
  BLM-T-0064 and the release blocker BLM-R-0008. Adds one
  backend image package (`sharp`, Assumption: works in Cloud Functions
  Node 22; checked against official docs in the build). Alternative: text
  only in Phase 6, photos later.

## 9. Out of scope (later phases)

Push notifications and the notifications inbox (8), order statuses and
handover (7), admin view of reports and message removal (9), voice
messages, typing indicator, message edit/delete (not in SPEC 14), chat
retention period (Phase 10, new risk).

## 10. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (3 high, 6 medium, 5 low) | conversation made in `createRequest`; `chat_state` unread total; `conversations.state` + neutral `closedReason`; neutral block reason; chat route protected; message id = uid + client id; `ChatRepository` / `ChatActions` split; paging written; no numbers in evidence; debounced read calls; versions in ADR 0009; BulkWriter deletion; one upload at a time; data-model rows |
| mobile-security-specialist | CHANGES REQUESTED (3 high, 6 medium, 5 low) | block by request id only; number never in previews, evidence, audit or logs; numbers removed on close and block; neutral block reason; actor uid in audit_log (BLM-R-0018); fixed upload path, sharp limits, avatars re-encoded too, `chat_uploads` rule; Storage read rule like Phase 5; deletion clears previews and photo files, evidence kept (legal hold); one rate-limit key per window and more callables limited; one error for missing / not a party; blocks rule; receipt hint; App Check options; evidence keeps ids and times |

Round 2 (v2): both CHANGES REQUESTED for text fixes only, applied in v2.1:
every close path sets `state=read_only` and removes shared numbers in the
same transaction (both reviewers); one neutral `closedReason`; unblock by
`blockId` with an owner check; ADR 0009 scope lists versions and no
backfill; index wording. Architect said it approves once these are made,
security listed them as the only must-fix items. Low notes kept for the
build: clientMessageId format (UUID v4) in config.ts; account deletion
sets the person's chats read-only; evidence photos point to deleted files
after account deletion (accepted, written in ADR 0009); rules test that
another user cannot read `chat_state`; App Check limited-use tokens for
sharePhone and reportContent; sharePhone logs error codes only.
