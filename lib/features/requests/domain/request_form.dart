import 'dart:typed_data';

import '../../trips/domain/trip_draft.dart' show parseWholeNumber;
import '../../trips/domain/trip_enums.dart';

/// Request form limits. Owner decision D1 (Phase 5, 20 Dec 2026), a
/// business rule. Keep in sync with REQUEST_LIMITS in
/// functions/src/config.ts.
abstract final class RequestLimits {
  static const int itemNameMin = 2;
  static const int itemNameMax = 60;
  static const int descriptionMax = 300;
  static const int brandMax = 40;
  static const int instructionsMax = 300;
  static const int quantityMin = 1;
  static const int quantityMax = 20;
  static const int priceMinQar = 1;

  /// Higher values are "high-value goods", a restricted category (SPEC 21).
  static const int priceMaxQar = 1000;
  static const int feeMinQar = 0;
  static const int feeMaxQar = 1000;
  static const int urlMax = 500;
  static const int offerNoteMax = 150;
}

/// What the customer has typed in the request form. Numbers stay as text
/// until sent, so the form can show what was typed (Arabic digits too).
class RequestDraft {
  const RequestDraft({
    this.itemName = '',
    this.description = '',
    this.quantityText = '1',
    this.priceText = '',
    this.budgetText = '',
    this.feeText = '',
    this.productUrl = '',
    this.brand = '',
    this.altAllowed = false,
    this.deliveryMethod,
    this.instructions = '',
    this.allowedConfirmed = false,
    this.photo,
  });

  final String itemName;
  final String description;
  final String quantityText;
  final String priceText;
  final String budgetText;
  final String feeText;
  final String productUrl;
  final String brand;
  final bool altAllowed;
  final DeliveryMethod? deliveryMethod;
  final String instructions;

  /// "This item is allowed" (not on the prohibited list).
  final bool allowedConfirmed;

  /// The item photo, already cleaned (JPEG without location data).
  final Uint8List? photo;

  int? get quantity => parseWholeNumber(quantityText);
  int? get estimatedPriceQar => parseWholeNumber(priceText);
  int? get maxBudgetQar => parseWholeNumber(budgetText);
  int? get suggestedFeeQar => parseWholeNumber(feeText);

  /// Item price + fee, for the information line. Null until both are set.
  int? get totalEstimateQar {
    final int? p = estimatedPriceQar;
    final int? f = suggestedFeeQar;
    return p == null || f == null ? null : p + f;
  }

  RequestDraft copyWith({
    String? itemName,
    String? description,
    String? quantityText,
    String? priceText,
    String? budgetText,
    String? feeText,
    String? productUrl,
    String? brand,
    bool? altAllowed,
    DeliveryMethod? deliveryMethod,
    String? instructions,
    bool? allowedConfirmed,
    Uint8List? photo,
    bool clearPhoto = false,
  }) => RequestDraft(
    itemName: itemName ?? this.itemName,
    description: description ?? this.description,
    quantityText: quantityText ?? this.quantityText,
    priceText: priceText ?? this.priceText,
    budgetText: budgetText ?? this.budgetText,
    feeText: feeText ?? this.feeText,
    productUrl: productUrl ?? this.productUrl,
    brand: brand ?? this.brand,
    altAllowed: altAllowed ?? this.altAllowed,
    deliveryMethod: deliveryMethod ?? this.deliveryMethod,
    instructions: instructions ?? this.instructions,
    allowedConfirmed: allowedConfirmed ?? this.allowedConfirmed,
    photo: clearPhoto ? null : (photo ?? this.photo),
  );

  /// The callable payload (functions/src/requests.ts REQUEST_INPUT_KEYS).
  Map<String, Object?> toPayload(String tripId) {
    String? orNull(String s) => s.trim().isEmpty ? null : s.trim();
    return <String, Object?>{
      'tripId': tripId,
      'itemName': itemName.trim(),
      'description': orNull(description),
      'quantity': quantity,
      'estimatedPriceQar': estimatedPriceQar,
      'maxBudgetQar': maxBudgetQar,
      'suggestedFeeQar': suggestedFeeQar,
      'productUrl': orNull(productUrl),
      'brand': orNull(brand),
      'altAllowed': altAllowed,
      'deliveryMethod': deliveryMethod?.name,
      'instructions': orNull(instructions),
      'hasPhoto': photo != null,
      'allowedItemConfirmed': allowedConfirmed,
    };
  }
}

/// Which form field is wrong, and why. Screens turn it into text.
enum RequestField {
  itemName,
  description,
  quantity,
  price,
  budget,
  fee,
  productUrl,
  brand,
  delivery,
  instructions,
  allowed,

  /// The short note on a counter-offer.
  note,
}

enum RequestFieldError {
  required,
  tooShort,
  tooLong,
  outOfRange,
  budgetBelowPrice,
  contactInfo,
  badLink,
  notConfirmed,
}

/// Device-side checks with the same limits as the backend (which checks
/// everything again). Pure: unit tested.
abstract final class RequestValidator {
  static final RegExp _digits = RegExp(r'[0-9٠-٩۰-۹]{8,}');
  static final RegExp _separators = RegExp(r'[\s.\-]');
  static final RegExp _email = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');
  static final RegExp _link = RegExp(
    r'(https?://|www\.|\bwa\.me\b|\bt\.me\b|\b[a-z0-9-]+\.(com|net|org|qa|me|io|ly|app|co|info|biz)\b)',
    caseSensitive: false,
  );
  static final RegExp _handle = RegExp(r'(^|[^\w@])@[A-Za-z0-9_.]{3,}');
  static final RegExp _apps = RegExp(
    r'(whats\s*app|wh?ats?ap|telegram|insta(gram)?|snap(chat)?|tik\s*tok|واتس|واتساب|تلغرام|تليجرام|انستا|إنستا|سناب|تيك\s*توك)',
    caseSensitive: false,
  );

  /// Same idea as the backend's hasContactOrLink (validation.ts).
  static bool hasContactOrLink(String text) =>
      _digits.hasMatch(text.replaceAll(_separators, '')) ||
      _email.hasMatch(text) ||
      _link.hasMatch(text) ||
      _handle.hasMatch(text) ||
      _apps.hasMatch(text);

  /// Basic link shape. The backend also refuses social, messaging and
  /// short-link hosts (functions/src/config.ts BLOCKED_LINK_HOSTS).
  static bool isAcceptableLink(String link) {
    final String raw = link.trim();
    if (raw.isEmpty) return true;
    if (raw.length > RequestLimits.urlMax || raw.contains(RegExp(r'\s'))) {
      return false;
    }
    final Uri? uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
      return false;
    }
    final String host = uri.host.toLowerCase();
    return host.contains('.') &&
        !RegExp(r'^[0-9.]+$').hasMatch(host) &&
        !host.split('.').any((String l) => l.startsWith('xn--')) &&
        (!uri.hasPort || uri.port == 443);
  }

  static Map<RequestField, RequestFieldError> validate(RequestDraft d) {
    final Map<RequestField, RequestFieldError> errors =
        <RequestField, RequestFieldError>{};

    void text(
      RequestField field,
      String value, {
      int min = 0,
      required int max,
    }) {
      final String t = value.trim();
      if (min > 0 && t.isEmpty) {
        errors[field] = RequestFieldError.required;
      } else if (t.length < min) {
        errors[field] = RequestFieldError.tooShort;
      } else if (t.length > max) {
        errors[field] = RequestFieldError.tooLong;
      } else if (t.isNotEmpty && hasContactOrLink(t)) {
        errors[field] = RequestFieldError.contactInfo;
      }
    }

    void number(RequestField field, String raw, int? value, int min, int max) {
      if (raw.trim().isEmpty) {
        errors[field] = RequestFieldError.required;
      } else if (value == null || value < min || value > max) {
        errors[field] = RequestFieldError.outOfRange;
      }
    }

    text(
      RequestField.itemName,
      d.itemName,
      min: RequestLimits.itemNameMin,
      max: RequestLimits.itemNameMax,
    );
    text(
      RequestField.description,
      d.description,
      max: RequestLimits.descriptionMax,
    );
    text(RequestField.brand, d.brand, max: RequestLimits.brandMax);
    text(
      RequestField.instructions,
      d.instructions,
      max: RequestLimits.instructionsMax,
    );
    number(
      RequestField.quantity,
      d.quantityText,
      d.quantity,
      RequestLimits.quantityMin,
      RequestLimits.quantityMax,
    );
    number(
      RequestField.price,
      d.priceText,
      d.estimatedPriceQar,
      RequestLimits.priceMinQar,
      RequestLimits.priceMaxQar,
    );
    number(
      RequestField.budget,
      d.budgetText,
      d.maxBudgetQar,
      RequestLimits.priceMinQar,
      RequestLimits.priceMaxQar,
    );
    final int? price = d.estimatedPriceQar;
    final int? budget = d.maxBudgetQar;
    if (!errors.containsKey(RequestField.budget) &&
        price != null &&
        budget != null &&
        budget < price) {
      errors[RequestField.budget] = RequestFieldError.budgetBelowPrice;
    }
    number(
      RequestField.fee,
      d.feeText,
      d.suggestedFeeQar,
      RequestLimits.feeMinQar,
      RequestLimits.feeMaxQar,
    );
    if (!isAcceptableLink(d.productUrl)) {
      errors[RequestField.productUrl] = RequestFieldError.badLink;
    }
    if (d.deliveryMethod == null) {
      errors[RequestField.delivery] = RequestFieldError.required;
    }
    if (!d.allowedConfirmed) {
      errors[RequestField.allowed] = RequestFieldError.notConfirmed;
    }
    return errors;
  }

  /// Checks a counter-offer fee and note. Null when both are fine.
  static RequestFieldError? validateOffer(String feeText, String note) {
    final int? fee = parseWholeNumber(feeText);
    if (feeText.trim().isEmpty) return RequestFieldError.required;
    if (fee == null ||
        fee < RequestLimits.feeMinQar ||
        fee > RequestLimits.feeMaxQar) {
      return RequestFieldError.outOfRange;
    }
    final String n = note.trim();
    if (n.length > RequestLimits.offerNoteMax) return RequestFieldError.tooLong;
    if (n.isNotEmpty && hasContactOrLink(n)) {
      return RequestFieldError.contactInfo;
    }
    return null;
  }
}
