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
    await setDoc(doc(db, "users/alice"), { displayName: "Alice", photoPath: "users/alice/avatar.jpg" });
    await setDoc(doc(db, "users/bob"), { displayName: "Bob" });
    await setDoc(doc(db, "users/dana"), { displayName: "Dana", photoPath: "users/dana/avatar.jpg" });
    await setDoc(doc(db, "account_status/dana"), { suspended: true });
    await uploadBytes(ref(ctx.storage(), "users/alice/avatar.jpg"), small, jpeg);
  });
});

afterAll(async () => {
  await env.clearStorage();
  await env.cleanup();
});

describe("profile photo (users/{uid}/avatar.jpg)", () => {
  it("signed-in users can read it; signed-out users cannot", async () => {
    await assertSucceeds(getBytes(ref(storage("bob"), "users/alice/avatar.jpg")));
    await assertFails(getBytes(ref(storage(), "users/alice/avatar.jpg")));
  });

  it("nobody can write it from the app (Phase 6: only setProfilePhoto, re-encoded)", async () => {
    await assertFails(uploadBytes(ref(storage("alice"), "users/alice/avatar.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("bob"), "users/alice/avatar.jpg"), small, jpeg));
  });

  it("users cannot delete in another user's folder", async () => {
    await assertFails(deleteObject(ref(storage("bob"), "users/alice/avatar.jpg")));
  });

  it("other paths are closed", async () => {
    await assertFails(uploadBytes(ref(storage("alice"), "users/alice/id-card.jpg"), small, jpeg));
    await assertFails(uploadBytes(ref(storage("alice"), "public/x.jpg"), small, jpeg));
  });

  it("not even the owner deletes it from the app (Phase 10: removeProfilePhoto)", async () => {
    await assertFails(deleteObject(ref(storage("alice"), "users/alice/avatar.jpg")));
  });
});

describe("upload slots (Phase 6: avatar and chat)", () => {
  for (const [folder, max] of [
    ["avatar_uploads", 2 * 1024 * 1024],
    ["chat_uploads", 5 * 1024 * 1024],
  ] as const) {
    it(`${folder}: owner uploads up to the limit, nobody else can read or write`, async () => {
      await assertSucceeds(uploadBytes(ref(storage("alice"), `${folder}/alice/pending.jpg`), new Uint8Array(max), jpeg));
      await assertFails(uploadBytes(ref(storage("alice"), `${folder}/alice/pending.jpg`), new Uint8Array(max + 1), jpeg));
      await assertSucceeds(getBytes(ref(storage("alice"), `${folder}/alice/pending.jpg`)));
      await assertFails(getBytes(ref(storage("bob"), `${folder}/alice/pending.jpg`)));
      await assertFails(uploadBytes(ref(storage("bob"), `${folder}/alice/pending.jpg`), small, jpeg));
      await assertFails(uploadBytes(ref(storage("alice"), `${folder}/alice/other.jpg`), small, jpeg));
    });

    it(`${folder}: JPEG only, needs an active profile`, async () => {
      await assertFails(uploadBytes(ref(storage("alice"), `${folder}/alice/pending.jpg`), small, { contentType: "image/png" }));
      await assertFails(uploadBytes(ref(storage("carol"), `${folder}/carol/pending.jpg`), small, jpeg));
      await assertFails(uploadBytes(ref(storage("dana"), `${folder}/dana/pending.jpg`), small, jpeg));
    });
  }
});

describe("chat photos (Phase 6)", () => {
  const msgId = "alice_0b6f1f5e-8f3a-4c2d-9e7b-1a2b3c4d5e6f";
  const path = `chat_photos/req1/${msgId}_0123456789ab.jpg`;

  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, "conversations/req1"), { participantIds: ["alice", "bob"], state: "open" });
      await setDoc(doc(db, `conversations/req1/messages/${msgId}`), {
        senderId: "alice",
        kind: "photo",
        photoPath: path,
        deleted: false,
      });
      await uploadBytes(ref(ctx.storage(), path), small, jpeg);
    });
  });

  it("the two people can read it; a third user and guests cannot", async () => {
    await assertSucceeds(getBytes(ref(storage("alice"), path)));
    await assertSucceeds(getBytes(ref(storage("bob"), path)));
    await assertFails(getBytes(ref(storage("carol"), path)));
    await assertFails(getBytes(ref(storage(), path)));
  });

  it("nobody writes it from the app", async () => {
    await assertFails(uploadBytes(ref(storage("alice"), path), small, jpeg));
    await assertFails(deleteObject(ref(storage("alice"), path)));
  });

  it("stops once the message is deleted or no longer names it", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), `conversations/req1/messages/${msgId}`), {
        senderId: "alice",
        kind: "photo",
        photoPath: null,
        deleted: true,
      });
    });
    await assertFails(getBytes(ref(storage("bob"), path)));
  });

  it("an old-style name without the random part is closed", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(ref(ctx.storage(), `chat_photos/req1/${msgId}.jpg`), small, jpeg);
    });
    await assertFails(getBytes(ref(storage("alice"), `chat_photos/req1/${msgId}.jpg`)));
  });

  it("a file the message does not name is closed", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(ref(ctx.storage(), `chat_photos/req1/${msgId}_ffffffffffff.jpg`), small, jpeg);
    });
    await assertFails(getBytes(ref(storage("alice"), `chat_photos/req1/${msgId}_ffffffffffff.jpg`)));
  });
});

describe("request photos (Phase 5)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, "users/carol"), { displayName: "Carol" });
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

describe("Phase 10", () => {
  it("a removed profile photo is closed at once, also when the file is still there", async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "users/alice"), { displayName: "Alice", photoPath: null }));
    await assertFails(getBytes(ref(storage("bob"), "users/alice/avatar.jpg")));
    await assertSucceeds(getBytes(ref(storage("alice"), "users/alice/avatar.jpg")));
  });
});

describe("Phase 9", () => {
  it("the photo of a suspended person is closed for others, open for them", async () => {
    const path = "users/dana/avatar.jpg";
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(ref(ctx.storage(), path), small, jpeg);
      await uploadBytes(ref(ctx.storage(), "users/nobody/avatar.jpg"), small, jpeg);
      await uploadBytes(ref(ctx.storage(), "evidence/reports/r/p.jpg"), small, jpeg);
    });
    await assertSucceeds(getBytes(ref(storage("alice"), "users/alice/avatar.jpg")));
    await assertSucceeds(getBytes(ref(storage("bob"), "users/alice/avatar.jpg")));
    await assertFails(getBytes(ref(storage("bob"), path)));
    await assertFails(getBytes(ref(storage("bob"), "users/nobody/avatar.jpg")));
    await assertSucceeds(getBytes(ref(storage("dana"), path)));
    const admin = env.authenticatedContext("boss", { admin: true }).storage();
    await assertFails(getBytes(ref(admin, "evidence/reports/r/p.jpg")));
    await assertFails(uploadBytes(ref(admin, "evidence/reports/r/x.jpg"), small, jpeg));
  });
});
