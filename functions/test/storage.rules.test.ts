import { readFileSync } from "node:fs";
import { resolve } from "node:path";

import {
  RulesTestEnvironment,
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import { doc, setDoc } from "firebase/firestore";
import { FirebaseStorage, deleteObject, getBytes, ref, uploadBytes } from "firebase/storage";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";

let env: RulesTestEnvironment;

const jpeg = { contentType: "image/jpeg" };
const small = new Uint8Array(1024);

function storage(uid?: string): FirebaseStorage {
  return (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).storage();
}

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-bilmarra",
    storage: { rules: readFileSync(resolve(__dirname, "../../storage.rules"), "utf8") },
    firestore: { rules: readFileSync(resolve(__dirname, "../../firestore.rules"), "utf8") },
  });
});

// Each test starts from the same state: alice and bob have profiles,
// carol has none, and alice already has a photo.
beforeEach(async () => {
  await env.clearStorage();
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/alice"), { displayName: "Alice", isSuspended: false });
    await setDoc(doc(db, "users/bob"), { displayName: "Bob", isSuspended: false });
    await setDoc(doc(db, "users/dana"), { displayName: "Dana", isSuspended: true });
    await uploadBytes(ref(ctx.storage(), "users/alice/avatar.jpg"), small, jpeg);
  });
});

afterAll(async () => {
  await env.clearStorage();
  await env.cleanup();
});

describe("profile photo (users/{uid}/avatar.jpg)", () => {
  it("owner can upload a small JPEG, signed-in users can read it", async () => {
    await assertSucceeds(uploadBytes(ref(storage("alice"), "users/alice/avatar.jpg"), small, jpeg));
    await assertSucceeds(getBytes(ref(storage("bob"), "users/alice/avatar.jpg")));
  });

  it("signed-out users cannot read photos", async () => {
    await assertFails(getBytes(ref(storage(), "users/alice/avatar.jpg")));
  });

  it("accepts exactly 2 MB", async () => {
    const max = new Uint8Array(2 * 1024 * 1024);
    await assertSucceeds(uploadBytes(ref(storage("bob"), "users/bob/avatar.jpg"), max, jpeg));
  });

  it("needs a finished, not suspended profile to upload", async () => {
    await assertFails(uploadBytes(ref(storage("carol"), "users/carol/avatar.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("dana"), "users/dana/avatar.jpg"), small, jpeg));
  });

  it("rejects files over 2 MB", async () => {
    const big = new Uint8Array(2 * 1024 * 1024 + 1);
    await assertFails(uploadBytes(ref(storage("alice"), "users/alice/avatar.jpg"), big, jpeg));
  });

  it("rejects other file types", async () => {
    for (const contentType of ["image/png", "image/svg+xml", "text/html", "application/pdf"]) {
      await assertFails(
        uploadBytes(ref(storage("alice"), "users/alice/avatar.jpg"), small, { contentType }),
      );
    }
  });

  it("users cannot write or delete in another user's folder", async () => {
    await assertFails(uploadBytes(ref(storage("bob"), "users/alice/avatar.jpg"), small, jpeg));
    await assertFails(deleteObject(ref(storage("bob"), "users/alice/avatar.jpg")));
  });

  it("other paths are closed", async () => {
    await assertFails(uploadBytes(ref(storage("alice"), "users/alice/id-card.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("alice"), "public/x.jpg"), small, jpeg));
  });

  it("owner can delete their photo", async () => {
    await assertSucceeds(deleteObject(ref(storage("alice"), "users/alice/avatar.jpg")));
  });
});
