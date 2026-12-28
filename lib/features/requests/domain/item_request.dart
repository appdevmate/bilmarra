import '../../../shared/utils/localized_text.dart';
import '../../orders/domain/order_status.dart';
import '../../trips/domain/trip_enums.dart';

/// Request statuses (SPEC 13 steps 1-4 plus Rejected, Cancelled, Expired).
/// Only the backend changes them (functions/src/requests.ts).
enum RequestStatus {
  submitted,
  reviewing,
  negotiating,
  quoteAccepted,
  rejected,
  cancelled,
  expired;

  /// Backend value -> status. Unknown values give null.
  static RequestStatus? fromWire(Object? value) => switch (value) {
    'submitted' => submitted,
    'reviewing' => reviewing,
    'negotiating' => negotiating,
    'quote_accepted' => quoteAccepted,
    'rejected' => rejected,
    'cancelled' => cancelled,
    'expired' => expired,
    _ => null,
  };

  /// Still being negotiated: offers can be made, accepted or declined.
  bool get isOpen =>
      this == submitted || this == reviewing || this == negotiating;

  /// Ended without an agreement.
  bool get isFinal => this == rejected || this == cancelled || this == expired;
}

/// Who made an offer, or who the signed-in user is on a request.
enum RequestRole { customer, traveler }

enum OfferStatus { open, countered, accepted, expired, closed }

/// Why a traveler declines (optional, from a list).
enum DeclineReason {
  notAvailable('not_available'),
  itemNotFound('item_not_found'),
  tooFar('too_far'),
  feeTooLow('fee_too_low'),
  other('other');

  const DeclineReason(this.wire);

  final String wire;

  static DeclineReason? fromWire(Object? value) {
    for (final DeclineReason r in values) {
      if (r.wire == value) return r;
    }
    return null;
  }
}

/// Public summary of a person on a request. Never phone or email. After
/// account deletion the name and photo are gone ([deleted]).
class PersonSummary {
  const PersonSummary({
    this.displayName,
    this.photoPath,
    this.verificationLevel = 0,
    this.isTrusted = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.customerRatingAvg = 0,
    this.customerRatingCount = 0,
    this.deleted = false,
  });

  final String? displayName;
  final String? photoPath;
  final int verificationLevel;

  /// "Trusted traveler" badge (Phase 8).
  final bool isTrusted;

  /// As a traveler.
  final double ratingAvg;
  final int ratingCount;

  /// As a customer.
  final double customerRatingAvg;
  final int customerRatingCount;
  final bool deleted;
}

/// The item the customer asks for (SPEC 10). Text fields are null after
/// the customer deleted their account.
class RequestItem {
  const RequestItem({
    required this.quantity,
    required this.altAllowed,
    this.name,
    this.description,
    this.brand,
    this.url,
    this.imagePath,
  });

  final String? name;
  final String? description;
  final int quantity;
  final String? brand;

  /// Product link. The app shows only its host and never opens it by
  /// itself (ADR 0008).
  final String? url;

  /// Storage path of the item photo (only the two parties can read it).
  final String? imagePath;
  final bool altAllowed;

  /// The host of [url] (for example `www.amazon.ae`), or null.
  String? get urlHost {
    final String? u = url;
    if (u == null) return null;
    final Uri? uri = Uri.tryParse(u);
    return uri == null || uri.host.isEmpty ? null : uri.host;
  }
}

/// The trip fields copied onto a request when it was sent.
class RequestTripSummary {
  const RequestTripSummary({
    required this.traveler,
    this.placeId,
    this.placeName,
    this.category,
    this.departureAt,
    this.expectedReturnAt,
  });

  final String? placeId;
  final LocalizedText? placeName;
  final TripCategory? category;
  final DateTime? departureAt;
  final DateTime? expectedReturnAt;
  final PersonSummary traveler;
}

/// An item request on a trip (`trip_requests`, Phase 5). Fees are whole QAR
/// and information only: the app moves no money.
class ItemRequest {
  const ItemRequest({
    required this.id,
    required this.tripId,
    required this.customerId,
    required this.travelerId,
    required this.item,
    required this.estimatedPriceQar,
    required this.maxBudgetQar,
    required this.deliveryMethod,
    required this.status,
    required this.currentFeeQar,
    required this.offerCount,
    required this.trip,
    required this.customer,
    required this.updatedAt,
    this.instructions,
    this.closeReason,
    this.declineReason,
    this.openOfferId,
    this.openOfferBy,
    this.openOfferExpiresAt,
    this.agreedFeeQar,
    this.createdAt,
    this.agreedAt,
    this.orderStatus,
    this.isSample = false,
  });

  final String id;
  final String tripId;
  final String customerId;
  final String travelerId;
  final RequestItem item;
  final int estimatedPriceQar;
  final int maxBudgetQar;
  final DeliveryMethod deliveryMethod;
  final String? instructions;
  final RequestStatus status;

  /// For example `declined`, `trip_full`, `by_customer`, `offer_expired`.
  final String? closeReason;
  final DeclineReason? declineReason;
  final String? openOfferId;
  final RequestRole? openOfferBy;

  /// The fee of the open offer (or of the last one).
  final int currentFeeQar;
  final DateTime? openOfferExpiresAt;

  /// Recorded by the backend only when both sides approved (SPEC 11).
  final int? agreedFeeQar;
  final int offerCount;
  final RequestTripSummary trip;
  final PersonSummary customer;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final DateTime? agreedAt;

  /// Copy of the order's status for lists (Phase 7). Null before the fee
  /// is agreed. The order page reads the order itself.
  final OrderStatus? orderStatus;
  final bool isSample;

  /// The fee is agreed and the order has not ended. (The status of a
  /// completed order's request still says "fee agreed".)
  bool get hasRunningOrder =>
      status == RequestStatus.quoteAccepted && !(orderStatus?.isFinal ?? false);

  /// The signed-in user's side, or null for a stranger.
  RequestRole? roleOf(String? uid) => uid == null
      ? null
      : uid == customerId
      ? RequestRole.customer
      : uid == travelerId
      ? RequestRole.traveler
      : null;

  /// The other person, seen from [role].
  PersonSummary otherPerson(RequestRole role) =>
      role == RequestRole.customer ? trip.traveler : customer;

  /// About what the customer may pay in total (item + fee), information
  /// only. Uses the agreed fee once there is one.
  int get totalEstimateQar =>
      estimatedPriceQar + (agreedFeeQar ?? currentFeeQar);
}

/// One fee offer in the negotiation history.
class RequestOffer {
  const RequestOffer({
    required this.id,
    required this.byRole,
    required this.feeQar,
    required this.status,
    this.note,
    this.expiresAt,
    this.createdAt,
  });

  final String id;
  final RequestRole byRole;
  final int feeQar;
  final String? note;
  final OfferStatus status;
  final DateTime? expiresAt;
  final DateTime? createdAt;
}

/// What the signed-in user may do on a request now. Mirrors the backend
/// state table (functions/src/requests.ts); the backend decides in the end.
class RequestOptions {
  factory RequestOptions(ItemRequest r, RequestRole? role, DateTime now) {
    if (role == null) return const RequestOptions._none();
    final bool open = r.status.isOpen;
    final bool offerLive =
        open &&
        r.openOfferId != null &&
        // Same as the backend: an offer without an expiry time is not live.
        r.openOfferExpiresAt != null &&
        r.openOfferExpiresAt!.isAfter(now);
    final bool theirOffer = offerLive && r.openOfferBy != role;
    return RequestOptions._(
      canAccept: theirOffer,
      canCounter: theirOffer && r.offerCount < RequestRules.maxOffers,
      canDecline: open && role == RequestRole.traveler,
      // An agreed request is an order: it has its own rules (OrderOptions).
      canCancel: open && role == RequestRole.customer,
      waitingForOther: offerLive && r.openOfferBy == role,
    );
  }

  const RequestOptions._({
    required this.canAccept,
    required this.canCounter,
    required this.canDecline,
    required this.canCancel,
    required this.waitingForOther,
  });

  const RequestOptions._none()
    : canAccept = false,
      canCounter = false,
      canDecline = false,
      canCancel = false,
      waitingForOther = false;

  final bool canAccept;
  final bool canCounter;
  final bool canDecline;
  final bool canCancel;

  /// The user made the open offer: the other side answers next.
  final bool waitingForOther;

  bool get any => canAccept || canCounter || canDecline || canCancel;
}

/// Negotiation rules shown in the app. Owner decision D1 (Phase 5). Keep in
/// sync with REQUEST_LIMITS in functions/src/config.ts.
abstract final class RequestRules {
  static const int maxOffers = 10;
  static const int offerLifetimeHours = 24;
}
