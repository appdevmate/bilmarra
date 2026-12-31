/**
 * The emulator never checks composite indexes, so this test checks that
 * firestore.indexes.json has one for every query the app makes
 * (ADR 0006). A real project still needs a manual check after deploy.
 */
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

interface IndexField {
  fieldPath: string;
  order?: "ASCENDING" | "DESCENDING";
  arrayConfig?: "CONTAINS";
}
interface Index {
  collectionGroup: string;
  fields: IndexField[];
}

const indexes = (
  JSON.parse(readFileSync(join(__dirname, "..", "..", "firestore.indexes.json"), "utf8")) as {
    indexes: Index[];
  }
).indexes;

const has = (group: string, fields: string[]): boolean =>
  indexes.some(
    (i) =>
      i.collectionGroup === group &&
      i.fields.map((f) => `${f.fieldPath} ${f.order ?? f.arrayConfig ?? "ASCENDING"}`).join(",") === fields.join(","),
  );

describe("firestore.indexes.json covers the app's queries", () => {
  it.each([
    ["all visible trips", ["status ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by place", ["status ASCENDING", "destination.placeId ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by category", ["status ASCENDING", "category ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by category and start area (Phase 10)", ["status ASCENDING", "category ASCENDING", "startArea.id ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by start area", ["status ASCENDING", "startArea.id ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by traveler", ["travelerId ASCENDING", "status ASCENDING", "expectedReturnAt ASCENDING"]],
    ["recently posted", ["status ASCENDING", "createdAt DESCENDING"]],
  ])("trips: %s", (_name, fields) => {
    expect(has("trips", fields)).toBe(true);
  });

  it.each([
    ["my trips (Phase 4)", ["travelerId ASCENDING", "departureAt DESCENDING"]],
    ["scheduled job: started (Phase 4)", ["status ASCENDING", "departureAt ASCENDING"]],
  ])("trips: %s", (_name, fields) => {
    expect(has("trips", fields)).toBe(true);
  });

  it.each([
    ["all visible trips", ["status ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by place", ["status ASCENDING", "destination.placeId ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by category", ["status ASCENDING", "category ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by category and start area (Phase 10)", ["status ASCENDING", "category ASCENDING", "startArea.id ASCENDING", "expectedReturnAt ASCENDING"]],
    ["by start area", ["status ASCENDING", "startArea.id ASCENDING", "expectedReturnAt ASCENDING"]],
    ["recently posted", ["status ASCENDING", "createdAt DESCENDING"]],
    ["by traveler (Phase 10)", ["travelerId ASCENDING", "status ASCENDING", "expectedReturnAt ASCENDING"]],
  ])("trips_public (guests, Phase 4): %s", (_name, fields) => {
    expect(has("trips_public", fields)).toBe(true);
  });

  it.each([
    ["sent (customer)", ["customerId ASCENDING", "updatedAt DESCENDING"]],
    ["received (traveler)", ["travelerId ASCENDING", "updatedAt DESCENDING"]],
    ["requests of one trip (owner)", ["travelerId ASCENDING", "tripId ASCENDING", "updatedAt DESCENDING"]],
    ["scheduled job: offer expiry", ["status ASCENDING", "openOfferExpiresAt ASCENDING"]],
  ])("trip_requests (Phase 5): %s", (_name, fields) => {
    expect(has("trip_requests", fields)).toBe(true);
  });

  it("saved addresses (Phase 2)", () => {
    expect(has("saved_locations", ["uid ASCENDING", "createdAt DESCENDING"])).toBe(true);
  });

  it.each([
    ["reviews", "a person's reviews", ["toUid ASCENDING", "toRole ASCENDING", "state ASCENDING", "publishedAt DESCENDING"]],
    [
      "reviews",
      "the newest review of a pair",
      ["toUid ASCENDING", "toRole ASCENDING", "fromUid ASCENDING", "state ASCENDING", "publishedAt DESCENDING"],
    ],
    ["reviews", "scheduled job: publishing", ["state ASCENDING", "revealAt ASCENDING"]],
    ["notifications", "the list", ["uid ASCENDING", "createdAt DESCENDING"]],
  ])("%s (Phase 8): %s", (group, _name, fields) => {
    expect(has(group, fields)).toBe(true);
  });

  it.each([
    ["reports", ["status ASCENDING", "createdAt ASCENDING"]],
    ["reports", ["status ASCENDING", "createdAt DESCENDING"]],
    ["disputes", ["status ASCENDING", "createdAt ASCENDING"]],
    ["disputes", ["status ASCENDING", "createdAt DESCENDING"]],
    ["trip_requests", ["status ASCENDING", "createdAt ASCENDING"]],
    ["trip_requests", ["status ASCENDING", "createdAt DESCENDING"]],
    ["traveler_verifications", ["status ASCENDING", "createdAt ASCENDING"]],
    ["traveler_verifications", ["status ASCENDING", "createdAt DESCENDING"]],
    ["support_requests", ["status ASCENDING", "updatedAt ASCENDING"]],
    ["support_requests", ["status ASCENDING", "updatedAt DESCENDING"]],
    ["support_requests", ["uid ASCENDING", "updatedAt DESCENDING"]],
    ["reports", ["reportedUid ASCENDING", "createdAt DESCENDING"]],
    ["trip_requests", ["orderStatus ASCENDING", "createdAt DESCENDING"]],
    ["trip_requests", ["customerId ASCENDING", "createdAt DESCENDING"]],
    ["trip_requests", ["travelerId ASCENDING", "createdAt DESCENDING"]],
    ["trips", ["travelerId ASCENDING", "createdAt DESCENDING"]],
    ["trips", ["isSample ASCENDING", "createdAt ASCENDING"]],
    ["orders", ["status ASCENDING", "closedAt ASCENDING"]],
    ["orders", ["customerId ASCENDING", "status ASCENDING"]],
    ["orders", ["travelerId ASCENDING", "status ASCENDING"]],
    ["users", ["isSample ASCENDING", "createdAt ASCENDING"]],
    ["admin_audit_logs", ["targetUids CONTAINS", "at DESCENDING"]],
    ["trip_requests", ["detailsKept ASCENDING", "endedAt ASCENDING"]],
    ["safety_signals", ["status ASCENDING", "openedAt ASCENDING"]],
    ["safety_signals", ["status ASCENDING", "openedAt DESCENDING"]],
    ["admin_audit_logs", ["hasNote ASCENDING", "at ASCENDING"]],
    ["sanctions", ["hasNote ASCENDING", "at ASCENDING"]],
    ["account_status", ["suspended ASCENDING", "updatedAt DESCENDING"]],
  ])("dashboard and clean-up (Phase 9): %s %j", (group, fields) => {
    expect(has(group, fields)).toBe(true);
  });
});
