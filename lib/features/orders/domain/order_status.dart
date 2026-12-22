/// Order statuses (docs/order-state-machine.md). Only the backend changes
/// them (functions/src/order_moves.ts). The first eight are in the order a
/// normal order goes through them.
enum OrderStatus {
  quoteAccepted('quote_accepted'),
  travelerAccepted('traveler_accepted'),
  shopping('shopping'),
  itemPurchased('item_purchased'),
  readyForHandover('ready_for_handover'),
  delivered('delivered'),
  customerConfirmed('customer_confirmed'),
  completed('completed'),
  disputed('disputed'),
  cancelled('cancelled'),
  expired('expired');

  const OrderStatus(this.wire);

  /// The value in Firestore and in callables.
  final String wire;

  /// Backend value -> status. Unknown values give null.
  static OrderStatus? fromWire(Object? value) {
    for (final OrderStatus s in values) {
      if (s.wire == value) return s;
    }
    return null;
  }

  /// Nobody has bought the item yet: both people may still cancel (D2).
  bool get isBeforePurchase =>
      this == quoteAccepted || this == travelerAccepted || this == shopping;

  /// The item is bought and not handed over yet.
  bool get isAfterPurchase => this == itemPurchased || this == readyForHandover;

  /// The customer has the item; the problem window runs.
  bool get isHandedOver => this == delivered || this == customerConfirmed;

  /// Ended. Nothing moves any more and the chat is read-only.
  bool get isFinal => this == completed || this == cancelled || this == expired;
}
