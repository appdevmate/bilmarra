// Gives or removes the dashboard right (custom claim `admin`) on the LOCAL
// EMULATOR. It refuses every project that is not demo-*. There is no button
// and no callable for this (plan section 4).
//
// Usage (emulators running), from the project folder:
//   npm --prefix functions run make-admin
//       makes the test admin admin@bilmarra.test and prints its password
//   npm --prefix functions run make-admin -- --own you@example.com
//       also records your own app account: the dashboard then refuses
//       decisions about it
//   npm --prefix functions run make-admin -- --remove
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";

process.env.FIRESTORE_EMULATOR_HOST ??= "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= "127.0.0.1:9099";
const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
if (!projectId.startsWith("demo-")) {
  console.error(`Refusing to run on non-demo project ${projectId}`);
  process.exit(1);
}
initializeApp({ projectId });
const auth = getAuth();
const db = getFirestore();

const EMAIL = "admin@bilmarra.test";
/** Only for the emulator: it opens nothing real. */
const PASSWORD = "Admin-Test-2026";

const args = process.argv.slice(2);
const remove = args.includes("--remove");
const own = args.includes("--own") ? args[args.indexOf("--own") + 1] : null;
if (args.includes("--own") && !own) {
  console.error("Write the email of your app account after --own.");
  process.exit(1);
}

// Checked first: a typing mistake must not leave an admin without this record.
const mine = own ? await auth.getUserByEmail(own).catch(() => null) : null;
if (own && !mine) {
  console.error("There is no app account with that email.");
  process.exit(1);
}

let user = await auth.getUserByEmail(EMAIL).catch(() => null);
if (remove && !user) {
  console.log("There is no test admin.");
  process.exit(0);
}
user ??= await auth.createUser({ email: EMAIL, password: PASSWORD, emailVerified: true });
const before = user.customClaims?.admin === true;
const batch = db.batch();
batch.create(db.collection("admin_audit_logs").doc(), {
  adminUid: "make_admin script",
  action: remove ? "remove_admin" : "make_admin",
  target: `auth/${user.uid}`,
  targetUid: null,
  targetUids: [],
  before: before ? "admin" : "none",
  after: remove ? "none" : "admin",
  reason: null,
  note: null,
  at: FieldValue.serverTimestamp(),
});
if (mine) batch.set(db.collection("admin_accounts").doc(mine.uid), { adminUid: user.uid, at: FieldValue.serverTimestamp() });
await batch.commit();

// After the log entry: the right is never given without one.
await auth.setCustomUserClaims(user.uid, remove ? null : { admin: true });
// Every open session of the account ends.
if (before || remove) await auth.revokeRefreshTokens(user.uid);

console.log(remove ? "The test admin has no admin right any more." : `Dashboard sign-in (emulator only): ${EMAIL} / ${PASSWORD}`);
