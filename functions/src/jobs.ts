import { logger } from "firebase-functions";

import { errorCode } from "./errors";

/**
 * Runs separate jobs one after the other: one that fails cannot stop the
 * others. The run still ends as failed, so it shows in the logs.
 */
export async function runJobs(jobs: (() => Promise<unknown>)[]): Promise<void> {
  let failed = 0;
  for (const job of jobs) {
    try {
      await job();
    } catch (error) {
      logger.error("scheduled job failed", { code: errorCode(error) });
      failed++;
    }
  }
  if (failed > 0) throw new Error(`${failed} scheduled job(s) failed`);
}
