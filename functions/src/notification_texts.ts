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
    ar: { title: "رسالة جديدة", body: "افتح بالمرّة عشان تقراها." },
  },
  new_request: {
    en: { title: "New request", body: "Someone wants you to bring an item." },
    ar: { title: "طلب جديد", body: "شخص يبيك تجيب له غرض." },
  },
  new_offer: {
    en: { title: "New fee offer", body: "You have a new offer to answer." },
    ar: { title: "عرض أجرة جديد", body: "عندك عرض جديد ينتظر ردك." },
  },
  offer_accepted: {
    en: { title: "Request accepted", body: "The traveler will bring your item." },
    ar: { title: "انقبل طلبك", body: "المسافر بيجيب غرضك." },
  },
  confirm_order: {
    en: { title: "Please confirm", body: "Your offer was accepted. Confirm that you will bring the item." },
    ar: { title: "أكّد لو سمحت", body: "انقبل عرضك. أكّد إنك بتجيب الغرض." },
  },
  request_rejected: {
    en: { title: "Request not accepted", body: "You can ask another traveler." },
    ar: { title: "ما انقبل الطلب", body: "تقدر تطلب من مسافر ثاني." },
  },
  request_closed: {
    en: { title: "Request closed", body: "One of your requests was closed." },
    ar: { title: "انقفل الطلب", body: "انقفل واحد من طلباتك." },
  },
  request_expired: {
    en: { title: "Request ended", body: "The time to answer is over." },
    ar: { title: "انتهى الطلب", body: "انتهى وقت الرد." },
  },
  order_confirmed: {
    en: { title: "Order confirmed", body: "The traveler will bring your item." },
    ar: { title: "تأكد الطلب", body: "المسافر بيجيب غرضك." },
  },
  item_purchased: {
    en: { title: "Item bought", body: "The traveler bought your item." },
    ar: { title: "تم شراء الغرض", body: "المسافر اشترى غرضك." },
  },
  traveler_arriving: {
    en: { title: "The traveler is here", body: "Check your item, then show your code." },
    ar: { title: "وصل المسافر", body: "شيّك على غرضك وبعدين اعرض الرمز." },
  },
  delivered: {
    en: { title: "Delivered", body: "Is everything fine? Confirm or report a problem." },
    ar: { title: "تم التسليم", body: "كل شي تمام؟ أكّد أو بلّغ عن مشكلة." },
  },
  customer_confirmed: {
    en: { title: "Customer got the item", body: "The customer confirmed the delivery." },
    ar: { title: "صاحب الطلب استلم الغرض", body: "صاحب الطلب أكّد الاستلام." },
  },
  order_expired: {
    en: { title: "Order ended", body: "The time limit passed." },
    ar: { title: "انتهى الطلب", body: "انتهت المهلة." },
  },
  order_on_hold: {
    en: { title: "Order on hold", body: "Open the order to see what you can do." },
    ar: { title: "الطلب معلّق", body: "افتح الطلب وشوف وش تقدر تسوي." },
  },
  problem_opened: {
    en: { title: "A problem was reported", body: "Open the order to add your side." },
    ar: { title: "فيه بلاغ عن مشكلة", body: "افتح الطلب وأضف وجهة نظرك." },
  },
  problem_update: {
    en: { title: "Problem update", body: "There is news about a problem on your order." },
    ar: { title: "جديد بخصوص المشكلة", body: "فيه جديد عن مشكلة في طلبك." },
  },
  meeting_suggested: {
    en: { title: "Meeting point", body: "A meeting point was suggested. Do you agree?" },
    ar: { title: "مكان اللقاء", body: "فيه اقتراح لمكان اللقاء. موافق؟" },
  },
  meeting_agreed: {
    en: { title: "Meeting point agreed", body: "You both agreed on the meeting point." },
    ar: { title: "تم الاتفاق على مكان اللقاء", body: "اتفقتوا الثنين على مكان اللقاء." },
  },
  trip_starting: {
    en: { title: "Trip starting soon", body: "The trip starts in less than 1 hour." },
    ar: { title: "الرحلة قربت", body: "الرحلة تبدأ خلال أقل من ساعة." },
  },
  offer_reminder: {
    en: { title: "Offer ends soon", body: "You have less than 2 hours to answer." },
    ar: { title: "العرض قرّب ينتهي", body: "باقي أقل من ساعتين للرد." },
  },
  order_reminder: {
    en: { title: "Time is running out", body: "Your order needs a step in less than 2 hours." },
    ar: { title: "الوقت قرّب يخلص", body: "طلبك يحتاج خطوة منك خلال أقل من ساعتين." },
  },
  leave_review: {
    en: { title: "How did it go?", body: "Leave a review. You have 7 days." },
    ar: { title: "كيف كانت التجربة؟", body: "اكتب تقييمك. عندك 7 أيام." },
  },
  new_review: {
    en: { title: "New review", body: "You have a new review." },
    ar: { title: "تقييم جديد", body: "عندك تقييم جديد." },
  },
  friend_joined: {
    en: { title: "A friend joined", body: "Someone joined with your invite code." },
    ar: { title: "انضم صديق", body: "شخص انضم برمز دعوتك." },
  },
  trip_alert: {
    en: { title: "New trip", body: "There is a new trip to a place you saved." },
    ar: { title: "رحلة جديدة", body: "فيه رحلة جديدة لمكان حفظته." },
  },
  trip_removed: {
    en: { title: "Your trip was removed", body: "Open Bilmarra to see more." },
    ar: { title: "انشالت رحلتك", body: "افتح بالمرّة عشان تشوف التفاصيل." },
  },
  support_reply: {
    en: { title: "Bilmarra support", body: "We answered your question." },
    ar: { title: "دعم بالمرّة", body: "ردينا على سؤالك." },
  },
  identity_result: {
    en: { title: "Identity check", body: "There is news about your identity check." },
    ar: { title: "التحقق من الهوية", body: "فيه جديد بخصوص التحقق من هويتك." },
  },
};
