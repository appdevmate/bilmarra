/**
 * Every admin callable, in one list: index.ts exports them, and the tests
 * run each one as a guest, a normal user, a removed admin and an admin. A
 * new one belongs here.
 */
import { CallableRequest } from "firebase-functions/https";

import {
  adminCancelRequestHandler,
  adminCancelTripHandler,
  adminRevealContactHandler,
  clearProfileContentHandler,
  decideReportHandler,
  setSuspensionHandler,
  updateBlockedWordsHandler,
  updateSettingsHandler,
} from "./admin_actions";
import { adminGetHandler, adminGetPhotoHandler, adminListHandler, adminOverviewHandler } from "./admin_read";
import { decideIdentityCheckHandler } from "./identity";
import { resolveDisputeHandler } from "./orders";
import { removeRejoinBlockHandler } from "./rejoin";
import { moderateReviewHandler } from "./reviews";
import { lookedAtSignalHandler } from "./signals";
import { answerSupportHandler, closeSupportHandler } from "./support";

type Handler = (request: CallableRequest<unknown>, now?: Date) => Promise<unknown>;

export const ADMIN_HANDLERS = {
  adminOverview: adminOverviewHandler,
  adminList: adminListHandler,
  adminGet: adminGetHandler,
  adminGetPhoto: adminGetPhotoHandler,
  adminRevealContact: adminRevealContactHandler,
  decideReport: decideReportHandler,
  resolveDispute: resolveDisputeHandler,
  moderateReview: moderateReviewHandler,
  setSuspension: setSuspensionHandler,
  clearProfileContent: clearProfileContentHandler,
  adminCancelTrip: adminCancelTripHandler,
  adminCancelRequest: adminCancelRequestHandler,
  decideIdentityCheck: decideIdentityCheckHandler,
  answerSupport: answerSupportHandler,
  closeSupport: closeSupportHandler,
  updateBlockedWords: updateBlockedWordsHandler,
  updateSettings: updateSettingsHandler,
  removeRejoinBlock: removeRejoinBlockHandler,
  lookedAtSignal: lookedAtSignalHandler,
} as const satisfies Record<string, Handler>;
