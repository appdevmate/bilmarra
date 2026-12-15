// Seeds the LOCAL EMULATOR with app_settings/public (policy versions and
// safety flags). Refuses to run against anything but the emulator.
// Usage (emulators running): npm --prefix functions run seed
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
}
const projectId = process.env.GCLOUD_PROJECT ?? "demo-bilmarra";
if (!projectId.startsWith("demo-")) {
  console.error(`Refusing to seed non-demo project ${projectId}`);
  process.exit(1);
}

initializeApp({ projectId });
await getFirestore()
  .doc("app_settings/public")
  .set({
    policyVersions: {
      terms: "2026-12-15-draft",
      privacy: "2026-12-15-draft",
      guidelines: "2026-12-15-draft",
    },
    internationalTripsEnabled: false,
    restrictedCategoriesEnabled: false,
  });
console.log(`Seeded app_settings/public in ${projectId} (emulator)`);
