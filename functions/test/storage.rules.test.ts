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

describe("request photos (Phase 5)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, "users/carol"), { displayName: "Carol", isSuspended: false });
      await setDoc(doc(db, "trip_requests/r1"), {
        customerId: "alice",
        travelerId: "bob",
        participantIds: ["alice", "bob"],
        item: { imagePath: "request_photos/r1.jpg" },
      });
      await setDoc(doc(db, "trip_requests/r2"), {
        customerId: "alice",
        travelerId: "bob",
        participantIds: ["alice", "bob"],
        item: { imagePath: null },
      });
      await uploadBytes(ref(ctx.storage(), "request_photos/r1.jpg"), small, jpeg);
      await uploadBytes(ref(ctx.storage(), "request_photos/r2.jpg"), small, jpeg);
      // A photo whose request document does not exist (any more).
      await uploadBytes(ref(ctx.storage(), "request_photos/gone.jpg"), small, jpeg);
    });
  });

  it("the owner can fill their own upload slot with a small JPEG", async () => {
    await assertSucceeds(uploadBytes(ref(storage("alice"), "request_uploads/alice/pending.jpg"), small, jpeg));
    await assertSucceeds(getBytes(ref(storage("alice"), "request_uploads/alice/pending.jpg")));
    await assertSucceeds(deleteObject(ref(storage("alice"), "request_uploads/alice/pending.jpg")));
  });

  it("accepts exactly 5 MB and refuses more", async () => {
    await assertSucceeds(
      uploadBytes(ref(storage("alice"), "request_uploads/alice/pending.jpg"), new Uint8Array(5 * 1024 * 1024), jpeg),
    );
    await assertFails(
      uploadBytes(ref(storage("alice"), "request_uploads/alice/pending.jpg"), new Uint8Array(5 * 1024 * 1024 + 1), jpeg),
    );
  });

  it("refuses other types, other names, other users and suspended users", async () => {
    await assertFails(
      uploadBytes(ref(storage("alice"), "request_uploads/alice/pending.jpg"), small, { contentType: "image/png" }),
    );
    await assertFails(uploadBytes(ref(storage("alice"), "request_uploads/alice/second.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("bob"), "request_uploads/alice/pending.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("dana"), "request_uploads/dana/pending.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage(), "request_uploads/x/pending.jpg"), small, jpeg));
  });

  it("nobody else can read another user's upload slot", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(ref(ctx.storage(), "request_uploads/alice/pending.jpg"), small, jpeg);
    });
    await assertFails(getBytes(ref(storage("bob"), "request_uploads/alice/pending.jpg")));
  });

  it("only the customer and the traveler of the request can see its photo", async () => {
    await assertSucceeds(getBytes(ref(storage("alice"), "request_photos/r1.jpg")));
    await assertSucceeds(getBytes(ref(storage("bob"), "request_photos/r1.jpg")));
    await assertFails(getBytes(ref(storage("carol"), "request_photos/r1.jpg")));
    await assertFails(getBytes(ref(storage(), "request_photos/r1.jpg")));
  });

  it("a photo the request no longer names cannot be read (removed on deletion)", async () => {
    await assertFails(getBytes(ref(storage("alice"), "request_photos/r2.jpg")));
  });

  it("a photo without a request document cannot be read by anyone", async () => {
    await assertFails(getBytes(ref(storage("alice"), "request_photos/gone.jpg")));
    await assertFails(getBytes(ref(storage("bob"), "request_photos/gone.jpg")));
  });

  it("nobody writes request photos from the app", async () => {
    await assertFails(uploadBytes(ref(storage("alice"), "request_photos/r1.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("alice"), "request_photos/new.jpg"), small, jpeg));
    await assertFails(deleteObject(ref(storage("alice"), "request_photos/r1.jpg")));
  });
});
