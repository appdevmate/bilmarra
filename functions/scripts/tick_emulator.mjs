// Runs the scheduled jobs once on the LOCAL EMULATOR (never a real
// project). The Functions emulator does not run schedules by itself.
// Usage (emulators running): npm --prefix functions run tick
// Test help: `npm --prefix functions run tick -- 25` runs the ORDER job as if
// 25 hours had passed, so a delivered order completes without the real wait.
//
// `npm --prefix functions run tick "--" months=7` runs only the job that
// removes old data, as if 7 months had passed. It cannot be undone, but
// `npm --prefix functions run seed` brings the sample data back.
import { runOrderLifecycle } from "../lib/orders.js";
import { runNotificationCleanup, runReminders } from "../lib/reminders.js";
import { runRequestLifecycle } from "../lib/requests.js";
import { runReviewPublishing } from "../lib/reviews.js";
import { runEvidenceCleanup } from "../lib/evidence.js";
import { runRetention } from "../lib/retention.js";
import { runSafetySignals } from "../lib/signals.js";
import { runSuspensionCleanup } from "../lib/suspension.js";
import { runDailyTrust } from "../lib/trust.js";
import { runTripLifecycle } from "../lib/trips.js";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
}
if (!process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
  process.env.FIREBASE_STORAGE_EMULATOR_HOST = "127.0.0.1:9199";
}
const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
if (!projectId.startsWith("demo-")) {
  console.error(`Refusing to run on non-demo project ${projectId}`);
  process.exit(1);
}
process.env.GCLOUD_PROJECT = projectId;
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= "127.0.0.1:9099";

const months = /^months=(\d{1,2})$/.exec(process.argv[2] ?? "")?.[1];
if (months) {
  const then = new Date();
  then.setUTCMonth(then.getUTCMonth() + Number(months));
  console.log(`Old data, ${months} months ahead (${projectId}, emulator):`);
  for (const [name, r] of Object.entries(await runRetention(then))) {
    if (r.done || r.held) console.log(`  ${name}: ${r.done} done, ${r.held} kept (open report, open problem or not ended)`);
  }
  process.exit(0);
}

const hoursAhead = Number(process.argv[2] ?? 0);
if (!Number.isInteger(hoursAhead) || hoursAhead < 0 || hoursAhead > 200) {
  console.error("Hours must be a whole number from 0 to 200.");
  process.exit(1);
}

const result = await runTripLifecycle(new Date());
console.log(`Trip job: ${result.activated} started, ${result.expired} expired (${projectId}, emulator)`);
const requests = await runRequestLifecycle(new Date());
console.log(`Request job: ${requests.expired} expired, ${requests.slotsCleared} old uploads removed`);
const orders = await runOrderLifecycle(new Date(Date.now() + hoursAhead * 60 * 60 * 1000));
console.log(
  `Order job${hoursAhead ? ` (${hoursAhead} hours ahead)` : ""}: ${orders.expired} expired, ${orders.held} on hold, ${orders.completed} completed, ${orders.failed} failed`,
);
const suspensions = await runSuspensionCleanup(new Date());
console.log(`Suspension job: ${suspensions.finished} finished, ${suspensions.failed} failed`);
await runEvidenceCleanup(new Date());
const reviews = await runReviewPublishing(new Date());
console.log(`Review job: ${reviews.published} published, ${reviews.failed} failed`);
const reminders = await runReminders(new Date());
console.log(
  `Reminder job: ${reminders.offers} offers, ${reminders.orders} orders, ${reminders.trips} trips, ${reminders.failed} failed`,
);
console.log(`Clean-up: ${await runNotificationCleanup(new Date())} old entries removed`);
const trust = await runDailyTrust(new Date());
console.log(`Trusted traveler job: ${trust.changed} changed, ${trust.failed} failed`);
const signals = await runSafetySignals(new Date());
console.log(`To check: ${signals.open} people, ${signals.removed} removed`);
