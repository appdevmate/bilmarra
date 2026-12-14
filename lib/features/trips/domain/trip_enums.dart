/// Trip category (SPEC section 7, main categories).
enum TripCategory {
  malls,
  coffee,
  restaurants,
  supermarkets,
  electronics,
  pharmacies,
  cinema,
  travel,
  other,
}

/// How the traveler hands items over (SPEC section 8, step 6).
enum DeliveryMethod { meetPublic, deliverToCustomer, arrangePickup }

/// Trip lifecycle (SPEC section 8). Status changes move to the backend
/// in Phase 4; the app never writes status to Firestore.
enum TripStatus { draft, published, active, completed, cancelled, expired }
