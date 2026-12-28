/**
 * The order state machine, pure part. The move table and the "System
 * events" table are read from docs/order-state-machine.md, so the approved
 * document and the code cannot drift apart (SPEC 13).
 */
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

import { hashDeliveryCode, newDeliveryCode, sameHash, textHasCode } from "../src/delivery_code";
import {
  ORDER_MOVES,
  ORDER_STATUSES,
  OrderStatus,
  SystemEvent,
  deadlineFor,
  deadlineMove,
  systemOutcome,
} from "../src/order_moves";

const DOC = readFileSync(join(__dirname, "..", "..", "docs", "order-state-machine.md"), "utf8");
const HOUR = 3600_000;

/** Cells of a table row; `\|` inside a cell is not a border. */
const cells = (row: string): string[] =>
  row
    .replaceAll("\\|", "¦")
    .split("|")
    .slice(1, -1)
    .map((c) => c.replaceAll("¦", "|").trim());
const list = (cell: string): string[] => cell.split("|").map((v) => v.trim());

describe("the code follows docs/order-state-machine.md", () => {
  const rows = DOC.split("\n").filter((l) => /^\| M\d+ \|/.test(l)).map(cells);

  it("every row M1-M21 is in the document and in the code", () => {
    expect(rows.map((r) => r[0])).toEqual(ORDER_MOVES.map((m) => m.id));
    expect(rows).toHaveLength(21);
  });

  it.each(rows)("%s", (id, from, to, who, trigger, condition) => {
    const move = ORDER_MOVES.find((m) => m.id === id)!;
    expect(list(from).map((v) => v.replace("(new)", "new"))).toEqual([...move.from]);
    expect(list(to).map((v) => v.replace("(status before)", "previous"))).toEqual([...move.to]);
    expect(list(who)).toEqual([...move.who]);
    const expected =
      move.trigger === "systemEvent" ? /trip cancelled|block|account deletion/ : new RegExp(`^${move.trigger}$`);
    expect(trigger).toMatch(expected);
    expect(/before the deadline/i.test(condition)).toBe(move.notLateFrom !== undefined);
  });

  it("the status table names every status", () => {
    const names = DOC.slice(DOC.indexOf("## Statuses"), DOC.indexOf("## Move table"))
      .split("\n")
      .filter((l) => l.startsWith("| ") && !l.startsWith("| Status"))
      .map((l) => cells(l)[0]);
    expect(names.sort()).toEqual([...ORDER_STATUSES].sort());
  });

  it("the System events table", () => {
    const part = DOC.slice(DOC.indexOf("## System events"), DOC.indexOf("## Deadlines"));
    const groups: Record<string, OrderStatus[]> = {
      "before purchase": ["quote_accepted", "traveler_accepted", "shopping"],
    };
    const seen: string[] = [];
    for (const row of part.split("\n").filter((l) => l.startsWith("| ") && !l.startsWith("| Status")).map(cells)) {
      const statuses = groups[row[0]] ?? (row[0].split(",").map((s) => s.trim()) as OrderStatus[]);
      for (const status of statuses) {
        seen.push(status);
        const columns: [SystemEvent, string][] = [
          ["trip", row[1]],
          ["block", row[2]],
          ["suspension", row[2]],
          ["deletion", row[3]],
        ];
        for (const [event, cell] of columns) {
          const outcome = systemOutcome(event, status);
          const id = /M\d+/.exec(cell.split(";")[0])?.[0];
          const to = id ? ORDER_MOVES.find((m) => m.id === id)!.to[0] : null;
          expect([event, status, outcome.to]).toEqual([event, status, to]);
          expect([event, status, outcome.close]).toEqual([event, status, cell.includes("close") || id !== undefined]);
        }
      }
    }
    expect(seen.sort()).toEqual([...ORDER_STATUSES].sort());
  });
});

describe("deadlines (owner decision D1)", () => {
  const now = new Date("2027-01-10T09:00:00Z");
  const h = (n: number): Date => new Date(now.getTime() + n * HOUR);

  it("the traveler confirms within 12 h, or by the trip's return, but always has 2 h", () => {
    expect(deadlineFor("quote_accepted", { now, tripReturnAt: h(30) })).toEqual(h(12));
    expect(deadlineFor("quote_accepted", { now, tripReturnAt: h(5) })).toEqual(h(5));
    expect(deadlineFor("quote_accepted", { now, tripReturnAt: h(0.1) })).toEqual(h(2));
  });

  it("not bought: 12 h after the return; not handed over: 72 h after the later of return and purchase", () => {
    expect(deadlineFor("traveler_accepted", { now, tripReturnAt: h(30) })).toEqual(h(42));
    expect(deadlineFor("shopping", { now, tripReturnAt: h(30) })).toEqual(h(42));
    expect(deadlineFor("item_purchased", { now, tripReturnAt: h(30), purchasedAt: now })).toEqual(h(102));
    expect(deadlineFor("ready_for_handover", { now, tripReturnAt: h(-5), purchasedAt: h(-1) })).toEqual(h(71));
  });

  it("the problem window is 24 h from delivery and does not restart; a hold gives at least 24 h", () => {
    expect(deadlineFor("delivered", { now, tripReturnAt: h(0), deliveredAt: now })).toEqual(h(24));
    expect(deadlineFor("customer_confirmed", { now, tripReturnAt: h(0), deliveredAt: h(-10) })).toEqual(h(14));
    expect(deadlineFor("customer_confirmed", { now, tripReturnAt: h(0), deliveredAt: h(-99), afterHold: true })).toEqual(h(24));
    // The time a hold gave is kept inside the same step, and only there.
    const kept = { now, tripReturnAt: h(-99), purchasedAt: h(-99), deliveredAt: h(-99), currentDeadline: h(20) };
    expect(deadlineFor("customer_confirmed", { ...kept, from: "delivered" })).toEqual(h(20));
    expect(deadlineFor("ready_for_handover", { ...kept, from: "item_purchased" })).toEqual(h(20));
    expect(deadlineFor("shopping", { ...kept, from: "traveler_accepted" })).toEqual(h(20));
    expect(deadlineFor("customer_confirmed", { ...kept, from: "ready_for_handover" })).toEqual(h(-75));
    // An earlier time never replaces the plain rule.
    expect(deadlineFor("customer_confirmed", { ...kept, from: "delivered", deliveredAt: now })).toEqual(h(24));
  });

  it("no deadline while on hold and when ended; the job moves each other status one way", () => {
    for (const s of ["disputed", "completed", "cancelled", "expired"] as const) {
      expect(deadlineFor(s, { now, tripReturnAt: now })).toBeNull();
      expect(deadlineMove(s)).toBeNull();
    }
    expect(ORDER_STATUSES.map((s) => deadlineMove(s)).filter(Boolean)).toHaveLength(7);
  });
});

describe("delivery code", () => {
  it("6 digits; the hash depends on the order; compare is exact", () => {
    for (let i = 0; i < 200; i++) expect(newDeliveryCode()).toMatch(/^[0-9]{6}$/);
    const hash = hashDeliveryCode("o1", "012345");
    expect(hash).not.toContain("012345");
    expect(sameHash(hash, hashDeliveryCode("o1", "012345"))).toBe(true);
    expect(sameHash(hash, hashDeliveryCode("o2", "012345"))).toBe(false);
    expect(sameHash(hash, "")).toBe(false);
  });

  it.each(["482913", "code: 482 913", "4-8-2-9-1-3", "٤٨٢٩١٣", "۴۸۲ ۹۱۳", "x9482913x"])("finds the code in %s", (text) => {
    expect(textHasCode("o1", text, hashDeliveryCode("o1", "482913"))).toBe(true);
  });

  it.each(["482914", "48291", "hello", "20 QAR at 6:30"])("does not find it in %s", (text) => {
    expect(textHasCode("o1", text, hashDeliveryCode("o1", "482913"))).toBe(false);
  });
});
