/**
 * Push texts (Phase 8, decision D3). They can show on a locked phone, so
 * they never hold a name, item, place, number, address, code or message
 * text. The list inside the app has its own texts (ARB files).
 */
import type { NotificationType } from "./notify";

export interface PushText {
  title: string;
  body: string;
}
export type Language = "ar" | "en";
export type PushType = NotificationType | "new_message";

export const PUSH_TEXTS: Record<PushType, Record<Language, PushText>> = {
  new_message: {
    en: { title: "New message", body: "Open Bilmarra to read it." },
    ar: { title: "رسالة جديدة", body: "افتح بالمرّة لقراءتها." },
  },
  new_request: {
    en: { title: "New request", body: "Someone wants you to bring an item." },
    ar: { title: "طلب جديد", body: "شخص يريد منك إحضار غرض." },
  },
  new_offer: {
    en: { title: "New fee offer", body: "You have a new offer to answer." },
    ar: { title: "عرض جديد للأجر", body: "لديك عرض جديد بانتظار ردك." },
  },
  offer_accepted: {
    en: { title: "Request accepted", body: "The traveler will bring your item." },
    ar: { title: "تم قبول طلبك", body: "سيحضر المسافر غرضك." },
  },
  confirm_order: {
    en: { title: "Please confirm", body: "Your offer was accepted. Confirm that you will bring the item." },
    ar: { title: "يرجى التأكيد", body: "تم قبول عرضك. أكّد أنك ستحضر الغرض." },
  },
  request_rejected: {
    en: { title: "Request not accepted", body: "You can ask another traveler." },
    ar: { title: "لم يُقبل الطلب", body: "يمكنك أن تطلب من مسافر آخر." },
  },
  request_closed: {
    en: { title: "Request closed", body: "One of your requests was closed." },
    ar: { title: "أُغلق الطلب", body: "تم إغلاق أحد طلباتك." },
  },
  request_expired: {
    en: { title: "Request ended", body: "The time to answer is over." },
    ar: { title: "انتهى الطلب", body: "انتهى وقت الرد." },
  },
  order_confirmed: {
    en: { title: "Order confirmed", body: "The traveler will bring your item." },
    ar: { title: "تم تأكيد الطلب", body: "سيحضر المسافر غرضك." },
  },
  item_purchased: {
    en: { title: "Item bought", body: "The traveler bought your item." },
    ar: { title: "تم شراء الغرض", body: "اشترى المسافر غرضك." },
  },
  traveler_arriving: {
    en: { title: "The traveler is here", body: "Check your item, then show your code." },
    ar: { title: "وصل المسافر", body: "افحص غرضك ثم اعرض الرمز." },
  },
  delivered: {
    en: { title: "Delivered", body: "Is everything fine? Confirm or report a problem." },
    ar: { title: "تم التسليم", body: "هل كل شيء جيد؟ أكّد الاستلام أو أبلغ عن مشكلة." },
  },
  customer_confirmed: {
    en: { title: "Customer got the item", body: "The customer confirmed the delivery." },
    ar: { title: "استلم العميل الغرض", body: "أكّد العميل الاستلام." },
  },
  order_expired: {
    en: { title: "Order ended", body: "The time limit passed." },
    ar: { title: "انتهى الطلب", body: "انتهت المهلة المحددة." },
  },
  order_on_hold: {
    en: { title: "Order on hold", body: "Open the order to see what you can do." },
    ar: { title: "الطلب معلّق", body: "افتح الطلب لمعرفة ما يمكنك فعله." },
  },
  problem_opened: {
    en: { title: "A problem was reported", body: "Open the order to add your side." },
    ar: { title: "تم الإبلاغ عن مشكلة", body: "افتح الطلب لإضافة روايتك." },
  },
  problem_update: {
    en: { title: "Problem update", body: "There is news about a problem on your order." },
    ar: { title: "تحديث بشأن المشكلة", body: "هناك جديد بشأن مشكلة في طلبك." },
  },
  meeting_suggested: {
    en: { title: "Meeting point", body: "A meeting point was suggested. Do you agree?" },
    ar: { title: "نقطة اللقاء", body: "تم اقتراح نقطة لقاء. هل توافق؟" },
  },
  meeting_agreed: {
    en: { title: "Meeting point agreed", body: "You both agreed on the meeting point." },
    ar: { title: "تم الاتفاق على نقطة اللقاء", body: "اتفقتما على نقطة اللقاء." },
  },
  trip_starting: {
    en: { title: "Trip starting soon", body: "The trip starts in less than 1 hour." },
    ar: { title: "الرحلة تبدأ قريبًا", body: "تبدأ الرحلة خلال أقل من ساعة." },
  },
  offer_reminder: {
    en: { title: "Offer ends soon", body: "You have less than 2 hours to answer." },
    ar: { title: "العرض ينتهي قريبًا", body: "بقي أقل من ساعتين للرد." },
  },
  order_reminder: {
    en: { title: "Time is running out", body: "Your order needs a step in less than 2 hours." },
    ar: { title: "الوقت يوشك على الانتهاء", body: "طلبك يحتاج إلى خطوة خلال أقل من ساعتين." },
  },
  leave_review: {
    en: { title: "How did it go?", body: "Leave a review. You have 7 days." },
    ar: { title: "كيف كانت التجربة؟", body: "اكتب تقييمك. لديك 7 أيام." },
  },
  new_review: {
    en: { title: "New review", body: "You have a new review." },
    ar: { title: "تقييم جديد", body: "لديك تقييم جديد." },
  },
  friend_joined: {
    en: { title: "A friend joined", body: "Someone joined with your invite code." },
    ar: { title: "انضم صديق", body: "انضم شخص باستخدام رمز دعوتك." },
  },
  trip_alert: {
    en: { title: "New trip", body: "There is a new trip to a place you saved." },
    ar: { title: "رحلة جديدة", body: "هناك رحلة جديدة إلى مكان حفظته." },
  },
};
