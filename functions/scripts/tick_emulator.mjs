// Runs the scheduled trip and request job once on the LOCAL EMULATOR (never a real
// project). The Functions emulator does not run schedules by itself.
// Usage (emulators running): npm --prefix functions run tick
import { runOrderLifecycle } from "../lib/orders.js";
import { runRequestLifecycle } from "../lib/requests.js";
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
