import { defineConfig } from "vitest/config";

// Tests need the Firebase emulators (auth, firestore, storage).
// Run: firebase emulators:exec --project demo-bilmarra "npm --prefix functions test"
export default defineConfig({
  test: {
    include: ["test/**/*.test.ts"],
    fileParallelism: false,
    testTimeout: 20000,
    hookTimeout: 30000,
  },
});
