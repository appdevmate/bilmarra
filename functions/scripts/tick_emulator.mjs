// Runs the scheduled jobs once on the LOCAL EMULATOR (never a real
// project). The Functions emulator does not run schedules by itself.
// Usage (emulators running): npm --prefix functions run tick
import { runOrderLifecycle } from "../lib/orders.js";
import { runNotificationCleanup, runReminders } from "../lib/reminders.js";
import { runRequestLifecycle } from "../lib/requests.js";
import { runReviewPublishing } from "../lib/reviews.js";
import { runDailyTrust } from "../lib/trust.js";
import { runTripLifecycle } from "../lib/trips.js";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
}
const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
if (!projectId.startsWith("demo-")) {
  console.error(`Refusing to run on non-demo project ${projectId}`);
  process.exit(1);
}
process.env.GCLOUD_PROJECT = projectId;

const result = await runTripLifecycle(new Date());
console.log(`Trip job: ${result.activated} started, ${result.expired} expired (${projectId}, emulator)`);
const requests = await runRequestLifecycle(new Date());
console.log(`Request job: ${requests.expired} expired, ${requests.slotsCleared} old uploads removed`);
const orders = await runOrderLifecycle(new Date());
console.log(
  `Order job: ${orders.expired} expired, ${orders.held} on hold, ${orders.completed} completed, ${orders.failed} failed`,
);
const reviews = await runReviewPublishing(new Date());
console.log(`Review job: ${reviews.published} published, ${reviews.failed} failed`);
const reminders = await runReminders(new Date());
console.log(
  `Reminder job: ${reminders.offers} offers, ${reminders.orders} orders, ${reminders.trips} trips, ${reminders.failed} failed`,
);
console.log(`Clean-up: ${await runNotificationCleanup(new Date())} old entries removed`);
const trust = await runDailyTrust(new Date());
console.log(`Trusted traveler job: ${trust.changed} changed, ${trust.failed} failed`);
