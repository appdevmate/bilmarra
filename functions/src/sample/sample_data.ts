/**
 * SAMPLE DATA for the local emulator only (Phase 3). These are not real
 * people, places' opening data, trips or reviews. Every document carries
 * `isSample: true` so the app shows the "Sample data" banner.
 *
 * Used by scripts/seed_emulator.mjs (after `npm run build`) and by tests.
 * Not exported from index.ts, so it is never a deployed function.
 *
 * Privacy (SPEC 19): trips hold only a municipality and a public place.
 * No home, live location, phone or email anywhere.
 */
import { AREA_NAMES, QATAR_AREAS } from "../config";

export { AREA_NAMES };

export interface LatLng {
  lat: number;
  lng: number;
}

export interface Localized {
  ar: string;
  en: string;
}

export interface SamplePlace {
  id: string;
  name: Localized;
  category: string;
  areaId: string;
  point: LatLng;
}

export interface SampleTraveler {
  id: string;
  displayName: string;
  city: string;
  ratingAvg: number;
  ratingCount: number;
  verificationLevel: number;
  isTrustedTraveler?: boolean;
}

export interface SampleTrip {
  id: string;
  travelerId: string;
  travelerSummary: {
    displayName: string;
    photoPath: null;
    ratingAvg: number;
    ratingCount: number;
    verificationLevel: number;
    isTrustedTraveler: boolean;
  };
  destination: {
    placeId: string;
    name: Localized;
    category: string;
    areaId: string;
    areaName: Localized;
    point: LatLng;
  };
  category: string;
  startArea: { id: string; name: Localized };
  departureAt: Date;
  expectedReturnAt: Date;
  deliveryMethods: string[];
  capacity: { maxRequests: number; smallItemsOnly: boolean; noFragile: boolean; maxWeightKg: number | null };
  minServiceFeeQar: number;
  acceptedRequests: number;
  status: "published" | "active" | "cancelled";
  isInternational: false;
  notes: string | null;
  createdAt: Date;
  updatedAt: Date;
  isSample: true;
}


/** Public places (shops, malls). Map points are the place, never a person. */
export const SAMPLE_PLACES: SamplePlace[] = [
  { id: "doha_festival_city", name: { ar: "دوحة فستيفال سيتي", en: "Doha Festival City" }, category: "malls", areaId: "umm_salal", point: { lat: 25.382, lng: 51.439 } },
  { id: "villaggio", name: { ar: "فيلاجيو مول", en: "Villaggio Mall" }, category: "malls", areaId: "al_rayyan", point: { lat: 25.2603, lng: 51.4436 } },
  { id: "place_vendome", name: { ar: "بلاس فاندوم", en: "Place Vendome" }, category: "malls", areaId: "al_daayen", point: { lat: 25.4053, lng: 51.5091 } },
  { id: "city_center_doha", name: { ar: "سيتي سنتر الدوحة", en: "City Center Doha" }, category: "malls", areaId: "doha", point: { lat: 25.3257, lng: 51.5297 } },
  { id: "mall_of_qatar", name: { ar: "مول قطر", en: "Mall of Qatar" }, category: "malls", areaId: "al_rayyan", point: { lat: 25.326, lng: 51.347 } },
  { id: "lagoona_mall", name: { ar: "لاجونا مول", en: "Lagoona Mall" }, category: "malls", areaId: "doha", point: { lat: 25.373, lng: 51.519 } },
  { id: "al_khor_mall", name: { ar: "الخور مول", en: "Al Khor Mall" }, category: "malls", areaId: "al_khor", point: { lat: 25.681, lng: 51.497 } },
  { id: "starbucks_west_bay", name: { ar: "ستاربكس الخليج الغربي", en: "Starbucks West Bay" }, category: "coffee", areaId: "doha", point: { lat: 25.322, lng: 51.53 } },
  { id: "al_mourjan", name: { ar: "مطعم المرجان", en: "Al Mourjan Restaurant" }, category: "restaurants", areaId: "doha", point: { lat: 25.299, lng: 51.528 } },
  { id: "carrefour_city_center", name: { ar: "كارفور سيتي سنتر", en: "Carrefour City Center" }, category: "supermarkets", areaId: "doha", point: { lat: 25.3262, lng: 51.529 } },
  { id: "lulu_d_ring", name: { ar: "لولو هايبر ماركت", en: "Lulu Hypermarket" }, category: "supermarkets", areaId: "doha", point: { lat: 25.262, lng: 51.553 } },
  { id: "jarir_al_sadd", name: { ar: "مكتبة جرير السد", en: "Jarir Bookstore Al Sadd" }, category: "electronics", areaId: "doha", point: { lat: 25.285, lng: 51.505 } },
  { id: "wellcare_pharmacy", name: { ar: "صيدلية ويلكير", en: "Wellcare Pharmacy" }, category: "pharmacies", areaId: "doha", point: { lat: 25.295, lng: 51.515 } },
  { id: "novo_cinemas_moq", name: { ar: "سينما نوفو", en: "Novo Cinemas" }, category: "cinema", areaId: "al_rayyan", point: { lat: 25.3262, lng: 51.348 } },
  { id: "hamad_airport", name: { ar: "مطار حمد الدولي", en: "Hamad International Airport" }, category: "travel", areaId: "doha", point: { lat: 25.2731, lng: 51.6081 } },
  { id: "souq_waqif", name: { ar: "سوق واقف", en: "Souq Waqif" }, category: "other", areaId: "doha", point: { lat: 25.2867, lng: 51.5333 } },
  { id: "porto_arabia", name: { ar: "بورتو أرابيا", en: "Porto Arabia, The Pearl" }, category: "other", areaId: "doha", point: { lat: 25.37, lng: 51.55 } },
  { id: "al_wakrah_souq", name: { ar: "سوق الوكرة", en: "Al Wakrah Souq" }, category: "other", areaId: "al_wakrah", point: { lat: 25.17, lng: 51.603 } },
];

export const SAMPLE_TRAVELERS: SampleTraveler[] = [
  { id: "sample_traveler_1", displayName: "مريم أحمد", city: "al_rayyan", ratingAvg: 4.9, ratingCount: 38, verificationLevel: 2, isTrustedTraveler: true },
  { id: "sample_traveler_2", displayName: "Khalid Al-Kuwari", city: "doha", ratingAvg: 4.7, ratingCount: 21, verificationLevel: 2 },
  { id: "sample_traveler_3", displayName: "سارة منصور", city: "doha", ratingAvg: 4.8, ratingCount: 12, verificationLevel: 1 },
  { id: "sample_traveler_4", displayName: "عمر السليطي", city: "al_wakrah", ratingAvg: 0, ratingCount: 0, verificationLevel: 1 },
  { id: "sample_traveler_5", displayName: "Fatima Hassan", city: "al_daayen", ratingAvg: 4.5, ratingCount: 9, verificationLevel: 1 },
  { id: "sample_traveler_6", displayName: "يوسف المري", city: "umm_salal", ratingAvg: 4.2, ratingCount: 5, verificationLevel: 0 },
  { id: "sample_traveler_7", displayName: "Aisha Rahman", city: "doha", ratingAvg: 5, ratingCount: 3, verificationLevel: 2 },
  { id: "sample_traveler_8", displayName: "حمد النعيمي", city: "al_khor", ratingAvg: 3.9, ratingCount: 14, verificationLevel: 1 },
  { id: "sample_traveler_9", displayName: "Ravi Menon", city: "al_rayyan", ratingAvg: 4.6, ratingCount: 27, verificationLevel: 1 },
  { id: "sample_traveler_10", displayName: "نورة الكبيسي", city: "doha", ratingAvg: 0, ratingCount: 0, verificationLevel: 0 },
];

const SAMPLE_NOTES: (string | null)[] = [
  null,
  "Small bags only, please.",
  "أقدر أجيب أغراض خفيفة فقط.",
  null,
  "Meeting at the main entrance works best.",
  "اللقاء عند المدخل الرئيسي.",
  null,
];

const DELIVERY_SETS: string[][] = [
  ["meetPublic"],
  ["meetPublic", "deliverToCustomer"],
  ["arrangePickup"],
  ["meetPublic", "arrangePickup"],
];

const HOUR = 3600 * 1000;
const MINUTE = 60 * 1000;

/** 40 sample trips around [now]. Deterministic (same input, same output). */
export function buildSampleTrips(now: Date, count = 40): SampleTrip[] {
  const trips: SampleTrip[] = [];
  for (let i = 0; i < count; i++) {
    const traveler = SAMPLE_TRAVELERS[i % SAMPLE_TRAVELERS.length];
    const place = SAMPLE_PLACES[(i * 7) % SAMPLE_PLACES.length];
    const areaId = QATAR_AREAS[(i * 3) % QATAR_AREAS.length];
    // From 6 hours ago (already on the way) to about 4 days ahead.
    const departureAt = new Date(now.getTime() - 6 * HOUR + i * 150 * MINUTE);
    const durationHours = 1 + (i % 5);
    const expectedReturnAt = new Date(departureAt.getTime() + durationHours * HOUR);
    const maxRequests = 1 + (i % 5);
    const acceptedRequests = i % 6 === 0 ? maxRequests : i % maxRequests;
    const status = i % 17 === 5 ? "cancelled" : i % 9 === 4 ? "active" : "published";
    const createdAt = new Date(now.getTime() - (count - i) * 37 * MINUTE - 2 * HOUR);
    trips.push({
      id: `sample_trip_${String(i + 1).padStart(2, "0")}`,
      travelerId: traveler.id,
      travelerSummary: {
        displayName: traveler.displayName,
        photoPath: null,
        ratingAvg: traveler.ratingAvg,
        ratingCount: traveler.ratingCount,
        verificationLevel: traveler.verificationLevel,
        isTrustedTraveler: traveler.isTrustedTraveler === true,
      },
      destination: {
        placeId: place.id,
        name: place.name,
        category: place.category,
        areaId: place.areaId,
        areaName: AREA_NAMES[place.areaId],
        point: place.point,
      },
      category: place.category,
      startArea: { id: areaId, name: AREA_NAMES[areaId] },
      departureAt,
      expectedReturnAt,
      deliveryMethods: DELIVERY_SETS[i % DELIVERY_SETS.length],
      capacity: {
        maxRequests,
        smallItemsOnly: i % 4 === 1,
        noFragile: i % 3 === 2,
        maxWeightKg: i % 5 === 3 ? 10 : null,
      },
      minServiceFeeQar: 5 * (1 + (i % 8)),
      acceptedRequests,
      status,
      isInternational: false,
      notes: SAMPLE_NOTES[i % SAMPLE_NOTES.length],
      createdAt,
      updatedAt: createdAt,
      isSample: true,
    });
  }
  return trips;
}

/** Public profile documents for the sample travelers. */
export function sampleTravelerProfiles(now: Date): Record<string, Record<string, unknown>> {
  const out: Record<string, Record<string, unknown>> = {};
  for (const t of SAMPLE_TRAVELERS) {
    out[t.id] = {
      displayName: t.displayName,
      photoPath: null,
      city: t.city,
      bio: null,
      verificationLevel: t.verificationLevel,
      isTrustedTraveler: t.isTrustedTraveler === true,
      customerRatingAvg: 0,
      customerRatingCount: 0,
      ratingAvg: t.ratingAvg,
      ratingCount: t.ratingCount,
      completedOrders: t.ratingCount,
      isSuspended: false,
      isSample: true,
      createdAt: new Date(now.getTime() - 90 * 24 * HOUR),
      updatedAt: now,
    };
  }
  return out;
}

/** A few SAMPLE reviews (isSample: true) for the traveler profiles. */
export function buildSampleReviews(now: Date): Record<string, Record<string, unknown>> {
  const texts: [string, string, number, string | null][] = [
    ["sample_traveler_1", "sample_traveler_2", 5, "Very kind and on time."],
    ["sample_traveler_1", "sample_traveler_3", 5, "تعامل راقٍ وسرعة في التسليم."],
    ["sample_traveler_1", "sample_traveler_5", 4, null],
    ["sample_traveler_2", "sample_traveler_1", 5, "الغرض وصل بحالة ممتازة."],
    ["sample_traveler_2", "sample_traveler_9", 4, "Good, a little late."],
    ["sample_traveler_3", "sample_traveler_7", 5, "Easy to talk to."],
  ];
  const name = (id: string): string => SAMPLE_TRAVELERS.find((t) => t.id === id)?.displayName ?? "";
  const out: Record<string, Record<string, unknown>> = {};
  texts.forEach(([toUid, fromUid, stars, text], i) => {
    const at = new Date(now.getTime() - (i + 1) * 3 * 24 * HOUR);
    out[`sample_review_${i + 1}`] = {
      orderId: `sample_order_${i + 1}`,
      fromUid,
      toUid,
      byRole: "customer",
      toRole: "traveler",
      fromSummary: { displayName: name(fromUid), photoPath: null },
      scores: { communication: 5, reliability: stars, timeliness: 4, overall: stars },
      text,
      state: "published",
      revealAt: at,
      createdAt: at,
      publishedAt: at,
      isSample: true,
    };
  });
  return out;
}
