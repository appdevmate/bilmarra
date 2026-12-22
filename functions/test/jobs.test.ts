import { describe, expect, it } from "vitest";

import { runJobs } from "../src/jobs";

describe("scheduled jobs", () => {
  it("one job that fails does not stop the others, and the run ends as failed", async () => {
    const ran: number[] = [];
    const job = (n: number, fails = false) => (): Promise<void> => {
      ran.push(n);
      return fails ? Promise.reject(new Error("broken")) : Promise.resolve();
    };
    await expect(runJobs([job(1, true), job(2), job(3)])).rejects.toThrow("1 scheduled job(s) failed");
    expect(ran).toEqual([1, 2, 3]);
    await expect(runJobs([job(4)])).resolves.toBeUndefined();
  });
});
