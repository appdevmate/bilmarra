/**
 * End-to-end test of the Phase 2 account journey through the real client
 * SDK and the deployed-in-emulator callables (auth + firestore + storage +
 * functions). It does what the app does, minus the UI.
 *
 * Run: npm run test:e2e   (builds, then starts all emulators)
 */
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import {
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  getAuth,
  signInWithEmailAndPassword,
  signOut,
  type Auth,
} from "firebase/auth";
import { connectFirestoreEmulator, doc, getDoc, getFirestore, setDoc, type Firestore } from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable, type Functions } from "firebase/functions";
import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { DEFAULT_POLICY_VERSIONS, REGION } from "../../src/config";

const host = "127.0.0.1";
let app: FirebaseApp;
let auth: Auth;
let firestore: Firestore;
let functions: Functions;

beforeAll(() => {
  app = initializeApp({ projectId: "demo-bilmarra", apiKey: "demo-api-key" }, "e2e");
  auth = getAuth(app);
  connectAuthEmulator(auth, `http://${host}:9099`, { disableWarnings: true });
  firestore = getFirestore(app);
  connectFirestoreEmulator(firestore, host, 8080);
  functions = getFunctions(app, REGION);
  connectFunctionsEmulator(functions, host, 5001);
});

afterAll(async () => {
  await deleteApp(app);
});

describe("account journey (client SDK -> emulators)", () => {
  const email = `e2e-${Date.now()}@example.com`;
  const password = "Str0ng-pass!";

  it("sign up, create profile, sign out, sign in, delete, sign-in fails", async () => {
    const created = await createUserWithEmailAndPassword(auth, email, password);
    const uid = created.user.uid;

    // The app cannot create its own profile documents.
    await expect(setDoc(doc(firestore, `users/${uid}`), { displayName: "Me" })).rejects.toMatchObject({
      code: "permission-denied",
    });

    const createProfile = httpsCallable(functions, "createProfile");
    const result = await createProfile({
      displayName: "E2E Tester",
      city: "doha",
      preferredLanguage: "en",
      bio: "",
      ageConfirmed18: true,
      acceptedPolicyVersions: DEFAULT_POLICY_VERSIONS,
    });
    expect(result.data).toEqual({ verificationLevel: 0 });

    const profile = await getDoc(doc(firestore, `users/${uid}`));
    expect(profile.data()?.displayName).toBe("E2E Tester");
    expect(profile.data()?.verificationLevel).toBe(0);
    expect(profile.data()).not.toHaveProperty("email");

    await signOut(auth);
    await signInWithEmailAndPassword(auth, email, password);
    expect(auth.currentUser?.uid).toBe(uid);

    await expect(httpsCallable(functions, "deleteMyAccount")({})).resolves.toMatchObject({
      data: { deleted: true },
    });
    await signOut(auth);
    const failure = (await signInWithEmailAndPassword(auth, email, password).catch(
      (error: unknown) => error,
    )) as { code?: string };
    expect(failure.code).toMatch(/user-not-found|invalid-credential/);
  });

  it("refuses callables without a signed-in user", async () => {
    await expect(httpsCallable(functions, "refreshVerification")({})).rejects.toMatchObject({
      code: "functions/unauthenticated",
    });
  });
});
