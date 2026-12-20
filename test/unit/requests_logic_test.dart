import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/features/profile/data/photo_processor.dart';
import 'package:bilmarra/features/requests/application/my_requests_controller.dart';
import 'package:bilmarra/features/requests/application/requests_providers.dart';
import 'package:bilmarra/features/requests/data/request_mapper.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/domain/request_failure.dart';
import 'package:bilmarra/features/requests/domain/request_form.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../helpers/fake_requests.dart';

/// Phase 5 pure logic: form checks, offer checks, what each side may do,
/// error mapping, Firestore mapping, routes, item photo clean-up.
void main() {
  const RequestDraft valid = RequestDraft(
    itemName: 'Starbucks coffee',
    quantityText: '2',
    priceText: '40',
    budgetText: '50',
    feeText: '10',
    deliveryMethod: DeliveryMethod.meetPublic,
    allowedConfirmed: true,
  );

  group('RequestValidator.validate', () {
    test('a complete draft has no errors', () {
      expect(RequestValidator.validate(valid), isEmpty);
    });

    test('an empty draft marks every required field', () {
      final Map<RequestField, RequestFieldError> e = RequestValidator.validate(
        const RequestDraft(quantityText: ''),
      );
      expect(e[RequestField.itemName], RequestFieldError.required);
      expect(e[RequestField.quantity], RequestFieldError.required);
      expect(e[RequestField.price], RequestFieldError.required);
      expect(e[RequestField.budget], RequestFieldError.required);
      expect(e[RequestField.fee], RequestFieldError.required);
      expect(e[RequestField.delivery], RequestFieldError.required);
      expect(e[RequestField.allowed], RequestFieldError.notConfirmed);
      expect(e.containsKey(RequestField.productUrl), isFalse);
    });

    test('item name length limits (2-60)', () {
      expect(
        RequestValidator.validate(
          valid.copyWith(itemName: 'A'),
        )[RequestField.itemName],
        RequestFieldError.tooShort,
      );
      expect(
        RequestValidator.validate(
          valid.copyWith(itemName: 'a' * 61),
        )[RequestField.itemName],
        RequestFieldError.tooLong,
      );
      expect(
        RequestValidator.validate(valid.copyWith(itemName: 'a' * 60)),
        isEmpty,
      );
    });

    test('number limits: quantity 1-20, price 1-1000, fee 0-1000', () {
      Map<RequestField, RequestFieldError> v(RequestDraft d) =>
          RequestValidator.validate(d);
      expect(
        v(valid.copyWith(quantityText: '0'))[RequestField.quantity],
        RequestFieldError.outOfRange,
      );
      expect(
        v(valid.copyWith(quantityText: '21'))[RequestField.quantity],
        RequestFieldError.outOfRange,
      );
      expect(v(valid.copyWith(quantityText: '20')), isEmpty);
      expect(
        v(valid.copyWith(priceText: '0'))[RequestField.price],
        RequestFieldError.outOfRange,
      );
      expect(
        v(
          valid.copyWith(priceText: '1001', budgetText: '1001'),
        )[RequestField.price],
        RequestFieldError.outOfRange,
      );
      expect(v(valid.copyWith(feeText: '0')), isEmpty);
      expect(
        v(valid.copyWith(feeText: '1001'))[RequestField.fee],
        RequestFieldError.outOfRange,
      );
      expect(
        v(valid.copyWith(feeText: '2.5'))[RequestField.fee],
        RequestFieldError.outOfRange,
      );
    });

    test('Arabic digits are read as numbers', () {
      final RequestDraft d = valid.copyWith(
        quantityText: '٢',
        priceText: '٤٠',
        budgetText: '٥٠',
        feeText: '١٠',
      );
      expect(RequestValidator.validate(d), isEmpty);
      expect(d.totalEstimateQar, 50);
    });

    test('the budget must be at least the item price', () {
      expect(
        RequestValidator.validate(
          valid.copyWith(priceText: '60', budgetText: '50'),
        )[RequestField.budget],
        RequestFieldError.budgetBelowPrice,
      );
      expect(
        RequestValidator.validate(
          valid.copyWith(priceText: '50', budgetText: '50'),
        ),
        isEmpty,
      );
    });

    test('contact details in free text are refused', () {
      for (final String text in <String>[
        'call 5551 2345',
        'me@mail.com',
        'whatsapp me',
        'واتساب',
        '@sara_qa',
        'see www.shop.com',
      ]) {
        expect(
          RequestValidator.validate(
            valid.copyWith(instructions: text),
          )[RequestField.instructions],
          RequestFieldError.contactInfo,
          reason: text,
        );
      }
      expect(
        RequestValidator.validate(valid.copyWith(description: 'Size 42')),
        isEmpty,
      );
    });

    test('product link: https shop links only', () {
      expect(RequestValidator.isAcceptableLink(''), isTrue);
      expect(
        RequestValidator.isAcceptableLink('https://www.carrefourqatar.com/x'),
        isTrue,
      );
      for (final String bad in <String>[
        'http://shop.com/x',
        'https://user:pw@shop.com/',
        'https://10.0.0.1/x',
        'https://shop.com:8443/x',
        'https://xn--80ak6aa92e.com/',
        'https://shop.com/a b',
        'https://localhost/x',
        'javascript:alert(1)',
        'https://shop.com/${'a' * 500}',
      ]) {
        expect(RequestValidator.isAcceptableLink(bad), isFalse, reason: bad);
      }
      expect(
        RequestValidator.validate(
          valid.copyWith(productUrl: 'http://shop.com'),
        )[RequestField.productUrl],
        RequestFieldError.badLink,
      );
    });

    test('toPayload sends trimmed text and nulls for empty fields', () {
      final Map<String, Object?> p = valid
          .copyWith(itemName: '  Starbucks coffee ', brand: '  ')
          .toPayload('trip1');
      expect(p['tripId'], 'trip1');
      expect(p['itemName'], 'Starbucks coffee');
      expect(p['brand'], isNull);
      expect(p['description'], isNull);
      expect(p['quantity'], 2);
      expect(p['estimatedPriceQar'], 40);
      expect(p['maxBudgetQar'], 50);
      expect(p['suggestedFeeQar'], 10);
      expect(p['deliveryMethod'], 'meetPublic');
      expect(p['hasPhoto'], isFalse);
      expect(p['allowedItemConfirmed'], isTrue);
      // The app never sends status, roles or an agreed fee.
      expect(p.keys, isNot(contains('status')));
      expect(p.keys, isNot(contains('agreedFeeQar')));
      expect(
        valid.copyWith(photo: Uint8List(3)).toPayload('t')['hasPhoto'],
        isTrue,
      );
      expect(
        valid
            .copyWith(photo: Uint8List(3))
            .copyWith(clearPhoto: true)
            .toPayload('t')['hasPhoto'],
        isFalse,
      );
    });
  });

  group('RequestValidator.validateOffer', () {
    test('fee 0-1000, note at most 150, no contact details', () {
      expect(RequestValidator.validateOffer('15', ''), isNull);
      expect(RequestValidator.validateOffer('0', 'ok'), isNull);
      expect(
        RequestValidator.validateOffer('', ''),
        RequestFieldError.required,
      );
      expect(
        RequestValidator.validateOffer('1001', ''),
        RequestFieldError.outOfRange,
      );
      expect(
        RequestValidator.validateOffer('-1', ''),
        RequestFieldError.outOfRange,
      );
      expect(
        RequestValidator.validateOffer('15', 'a' * 151),
        RequestFieldError.tooLong,
      );
      expect(
        RequestValidator.validateOffer('15', 'call 55512345'),
        RequestFieldError.contactInfo,
      );
    });
  });

  group('RequestOptions (who may do what)', () {
    final DateTime now = DateTime(2026, 12, 14, 10);

    test('the side that did not make the open offer may accept or counter', () {
      final ItemRequest r = testRequest(openBy: RequestRole.customer);
      final RequestOptions t = RequestOptions(r, RequestRole.traveler, now);
      expect(t.canAccept, isTrue);
      expect(t.canCounter, isTrue);
      expect(t.canDecline, isTrue);
      expect(t.canCancel, isFalse);
      expect(t.waitingForOther, isFalse);

      final RequestOptions c = RequestOptions(r, RequestRole.customer, now);
      expect(c.canAccept, isFalse);
      expect(c.canCounter, isFalse);
      expect(c.canDecline, isFalse);
      expect(c.canCancel, isTrue);
      expect(c.waitingForOther, isTrue);
    });

    test('an expired offer cannot be accepted or countered', () {
      final ItemRequest r = testRequest(
        expires: now.subtract(const Duration(minutes: 1)),
      );
      final RequestOptions t = RequestOptions(r, RequestRole.traveler, now);
      expect(t.canAccept, isFalse);
      expect(t.canCounter, isFalse);
      expect(t.canDecline, isTrue);
    });

    test('no counter after 10 offers, accept still allowed', () {
      final ItemRequest r = testRequest(
        status: RequestStatus.negotiating,
        offerCount: RequestRules.maxOffers,
      );
      final RequestOptions t = RequestOptions(r, RequestRole.traveler, now);
      expect(t.canAccept, isTrue);
      expect(t.canCounter, isFalse);
    });

    test('agreed: both may cancel, nobody may negotiate', () {
      final ItemRequest r = testRequest(
        status: RequestStatus.quoteAccepted,
        agreed: 15,
      );
      for (final RequestRole role in RequestRole.values) {
        final RequestOptions o = RequestOptions(r, role, now);
        expect(o.canCancel, isTrue);
        expect(o.canAccept || o.canCounter || o.canDecline, isFalse);
      }
    });

    test('closed requests and strangers have no actions', () {
      for (final RequestStatus s in <RequestStatus>[
        RequestStatus.rejected,
        RequestStatus.cancelled,
        RequestStatus.expired,
      ]) {
        final ItemRequest r = testRequest(status: s);
        expect(RequestOptions(r, RequestRole.traveler, now).any, isFalse);
        expect(RequestOptions(r, RequestRole.customer, now).any, isFalse);
      }
      expect(RequestOptions(testRequest(), null, now).any, isFalse);
    });

    test('roleOf and otherPerson', () {
      final ItemRequest r = testRequest();
      expect(r.roleOf('test-user'), RequestRole.customer);
      expect(r.roleOf('mariam'), RequestRole.traveler);
      expect(r.roleOf('someone'), isNull);
      expect(r.roleOf(null), isNull);
      expect(r.otherPerson(RequestRole.customer).displayName, 'Mariam');
      expect(r.otherPerson(RequestRole.traveler).displayName, 'Sara');
      expect(r.totalEstimateQar, 50);
      expect(testRequest(agreed: 20).totalEstimateQar, 60);
    });
  });

  group('mapRequestCallableError', () {
    test('known backend codes map to their failure', () {
      final Map<(String, String?), RequestFailureCode>
      cases = <(String, String?), RequestFailureCode>{
        ('failed-precondition', 'phone-required'):
            RequestFailureCode.phoneRequired,
        ('failed-precondition', 'own-trip'): RequestFailureCode.ownTrip,
        ('failed-precondition', 'trip-closed'): RequestFailureCode.tripClosed,
        ('failed-precondition', 'international-disabled'):
            RequestFailureCode.tripClosed,
        ('failed-precondition', 'trip-full'): RequestFailureCode.tripFull,
        ('failed-precondition', 'declined-before'):
            RequestFailureCode.declinedBefore,
        ('failed-precondition', 'offer-expired'):
            RequestFailureCode.offerExpired,
        ('failed-precondition', 'own-offer'): RequestFailureCode.ownOffer,
        ('failed-precondition', 'not-open'): RequestFailureCode.notOpen,
        ('failed-precondition', 'other-unavailable'):
            RequestFailureCode.otherUnavailable,
        ('already-exists', null): RequestFailureCode.openRequestOnTrip,
        ('resource-exhausted', 'open-requests-limit'):
            RequestFailureCode.openRequestsLimit,
        ('resource-exhausted', 'trip-waiting-limit'):
            RequestFailureCode.tripWaitingLimit,
        ('resource-exhausted', 'offers-limit'): RequestFailureCode.offersLimit,
        ('resource-exhausted', 'rate-limited'): RequestFailureCode.rateLimited,
        ('aborted', null): RequestFailureCode.offerChanged,
        ('invalid-argument', 'contact-info'): RequestFailureCode.contactInfo,
        ('invalid-argument', 'invalid-productUrl'): RequestFailureCode.badLink,
        ('invalid-argument', 'invalid-photo'): RequestFailureCode.photoInvalid,
        ('invalid-argument', 'invalid-quantity'):
            RequestFailureCode.invalidInput,
        ('not-found', null): RequestFailureCode.notFound,
        ('permission-denied', 'account-suspended'):
            RequestFailureCode.suspended,
        ('unauthenticated', null): RequestFailureCode.signInRequired,
        ('unavailable', null): RequestFailureCode.network,
        ('internal', 'boom'): RequestFailureCode.unknown,
      };
      cases.forEach(((String, String?) k, RequestFailureCode v) {
        expect(mapRequestCallableError(k.$1, k.$2).code, v, reason: '$k');
      });
    });
  });

  group('Firestore mapping', () {
    final Timestamp t = Timestamp.fromDate(DateTime.utc(2026, 12, 14, 7));

    Map<String, dynamic> doc() => <String, dynamic>{
      'tripId': 'trip1',
      'customerId': 'c1',
      'travelerId': 't1',
      'status': 'quote_accepted',
      'deliveryMethod': 'meetPublic',
      'item': <String, dynamic>{
        'name': 'Coffee',
        'quantity': 2,
        'url': 'https://shop.com/x',
        'altAllowed': true,
      },
      'estimatedPriceQar': 40,
      'maxBudgetQar': 50,
      'currentFeeQar': 15,
      'agreedFeeQar': 15,
      'offerCount': 3,
      'declineReason': 'too_far',
      'tripSummary': <String, dynamic>{
        'placeName': <String, dynamic>{'ar': 'فيلاجيو', 'en': 'Villaggio'},
        'category': 'malls',
        'traveler': <String, dynamic>{'displayName': 'Mariam'},
      },
      'customerSummary': <String, dynamic>{'deleted': true},
      'createdAt': t,
      'updatedAt': t,
    };

    test('a full request document maps', () {
      final ItemRequest r = requestFromFirestore('r1', doc())!;
      expect(r.status, RequestStatus.quoteAccepted);
      expect(r.agreedFeeQar, 15);
      expect(r.item.quantity, 2);
      expect(r.item.urlHost, 'shop.com');
      expect(r.declineReason, DeclineReason.tooFar);
      expect(r.trip.placeName!.en, 'Villaggio');
      expect(r.trip.category, TripCategory.malls);
      expect(r.trip.traveler.displayName, 'Mariam');
      expect(r.customer.deleted, isTrue);
      expect(r.updatedAt, t.toDate());
    });

    test('a broken request document gives null, not a crash', () {
      for (final String key in <String>[
        'status',
        'deliveryMethod',
        'tripId',
        'customerId',
        'travelerId',
      ]) {
        expect(requestFromFirestore('r1', doc()..remove(key)), isNull);
      }
      expect(
        requestFromFirestore('r1', doc()..['status'] = 'paid'),
        isNull,
        reason: 'unknown status',
      );
    });

    test('a missing server time does not break the list', () {
      final ItemRequest r = requestFromFirestore(
        'r1',
        doc()
          ..remove('updatedAt')
          ..remove('createdAt'),
      )!;
      expect(r.updatedAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('offers map, and broken offers give null', () {
      final RequestOffer o = offerFromFirestore('o1', <String, dynamic>{
        'byRole': 'traveler',
        'feeQar': 15,
        'status': 'countered',
        'note': 'Busy day',
        'expiresAt': t,
      })!;
      expect(o.byRole, RequestRole.traveler);
      expect(o.status, OfferStatus.countered);
      expect(o.note, 'Busy day');
      expect(
        offerFromFirestore('o1', <String, dynamic>{
          'byRole': 'admin',
          'feeQar': 1,
          'status': 'open',
        }),
        isNull,
      );
      expect(
        offerFromFirestore('o1', <String, dynamic>{
          'byRole': 'customer',
          'status': 'open',
        }),
        isNull,
      );
    });
  });

  group('Routes', () {
    test('request paths need sign-in and are safe return targets', () {
      expect(AppRoutes.tripRequest('trip1'), '/trips/trip1/request');
      expect(AppRoutes.requestDetails('r1'), '/orders/requests/r1');
      expect(AppRoutes.isProtected('/trips/trip1/request'), isTrue);
      expect(AppRoutes.isProtected('/orders/requests/r1'), isTrue);
      expect(AppRoutes.isProtected('/trips/trip1'), isFalse);
      expect(
        AppRoutes.safeReturnPath('/orders/requests/r1'),
        '/orders/requests/r1',
      );
      expect(
        AppRoutes.safeReturnPath('/trips/trip1/request'),
        '/trips/trip1/request',
      );
      expect(AppRoutes.safeReturnPath('/orders/requests/../../x'), isNull);
      expect(AppRoutes.safeReturnPath('https://evil.com/orders'), isNull);
    });

    test('leaving sign-in from the request form goes back to the trip', () {
      expect(AppRoutes.guestReturnPath('/trips/trip1/request'), '/trips/trip1');
      expect(AppRoutes.guestReturnPath('/orders/requests/r1'), AppRoutes.home);
    });
  });

  group('Item photo', () {
    Uint8List jpegWithGps({int width = 3000, int height = 2000}) {
      final img.Image image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(200, 80, 40));
      image.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(25, 1);
      return img.encodeJpg(image);
    }

    test('resized to at most 1280 px, location removed, under 5 MB', () {
      final Uint8List out = PhotoProcessor.prepareItemPhotoSync(jpegWithGps())!;
      final img.Image d = img.decodeJpg(out)!;
      expect(d.width, PhotoProcessor.itemMaxSide);
      expect(d.height, lessThan(PhotoProcessor.itemMaxSide));
      expect(d.exif.gpsIfd.isEmpty, isTrue);
      expect(out.lengthInBytes, lessThan(PhotoProcessor.itemMaxBytes));
    });

    test('not an image gives null', () {
      expect(
        PhotoProcessor.prepareItemPhotoSync(Uint8List.fromList(<int>[1, 2])),
        isNull,
      );
    });
  });

  group('Lists and Request again', () {
    ItemRequest at(String id, int minute) {
      final ItemRequest r = testRequest(id: id);
      return ItemRequest(
        id: r.id,
        tripId: r.tripId,
        customerId: r.customerId,
        travelerId: r.travelerId,
        item: r.item,
        estimatedPriceQar: r.estimatedPriceQar,
        maxBudgetQar: r.maxBudgetQar,
        deliveryMethod: r.deliveryMethod,
        status: r.status,
        currentFeeQar: r.currentFeeQar,
        offerCount: r.offerCount,
        trip: r.trip,
        customer: r.customer,
        updatedAt: DateTime(2026, 12, 14, 10, minute),
      );
    }

    test('merge: each request once, the live copy wins, newest first', () {
      final List<ItemRequest> merged = mergeRequestPages(
        <ItemRequest>[at('b', 30), at('a', 20)],
        <ItemRequest>[at('b', 5), at('c', 10), at('d', 10)],
      );
      expect(merged.map((ItemRequest r) => r.id), <String>['b', 'a', 'd', 'c']);
      expect(merged.first.updatedAt.minute, 30);
    });

    test('a repeat draft is used once and only for the same place', () {
      final RepeatRequestController c = RepeatRequestController()
        ..start(testRequest(placeId: 'villaggio'));
      expect(c.take('lulu'), isNull);
      final RequestDraft? d = c.take('villaggio');
      expect(d!.itemName, 'Starbucks coffee');
      expect(d.feeText, '10');
      expect(c.take('villaggio'), isNull);
    });

    test('an offer with no expiry time is not live (same as the backend)', () {
      final ItemRequest base = testRequest();
      final ItemRequest r = ItemRequest(
        id: base.id,
        tripId: base.tripId,
        customerId: base.customerId,
        travelerId: base.travelerId,
        item: base.item,
        estimatedPriceQar: 40,
        maxBudgetQar: 50,
        deliveryMethod: base.deliveryMethod,
        status: RequestStatus.submitted,
        openOfferId: 'o1',
        openOfferBy: RequestRole.customer,
        currentFeeQar: 10,
        offerCount: 1,
        trip: base.trip,
        customer: base.customer,
        updatedAt: base.updatedAt,
      );
      final RequestOptions t = RequestOptions(
        r,
        RequestRole.traveler,
        DateTime(2026, 12, 14, 10),
      );
      expect(t.canAccept, isFalse);
      expect(t.canCounter, isFalse);
      expect(t.canDecline, isTrue);
    });

    test('offer note limit is 150 and named for the note', () {
      expect(RequestLimits.offerNoteMax, 150);
      expect(RequestValidator.validateOffer('5', 'a' * 150), isNull);
    });
  });

  group('Golden rule: no payment wording in request strings', () {
    test('request text never offers a payment, card or wallet', () {
      // The safety notes may only say that users settle between
      // themselves and that the app does not handle payments. Those exact
      // phrases are removed first; anything else is still scanned.
      const List<String> allowed = <String>[
        'Bilmarra does not handle payments.',
        'Agree how and when you pay',
        'agree how and when to pay',
        'Agree how and when to pay',
        'بالمرّة ما تتعامل مع الدفع.',
        'اتفقوا متى وكيف تدفع',
        'اتفقوا متى وكيف الدفع',
      ];
      final RegExp banned = RegExp(
        r'\b(pay|payment|payments|checkout|card|wallet|commission|promo)\b|دفع|الدفع|بطاقة|محفظة|عمولة',
        caseSensitive: false,
      );
      for (final String lang in <String>['en', 'ar']) {
        final Map<String, dynamic> arb = jsonDecode(
          File('lib/core/localization/arb/app_$lang.arb').readAsStringSync(),
        ) as Map<String, dynamic>;
        arb.forEach((String key, dynamic value) {
          final bool phase5 =
              key.startsWith('request') ||
              key.startsWith('offer') ||
              key.startsWith('decline');
          if (!phase5 || value is! String) return;
          final String rest = allowed.fold(
            value,
            (String text, String phrase) => text.replaceAll(phrase, ''),
          );
          expect(banned.hasMatch(rest), isFalse, reason: '$lang $key');
        });
      }
    });
  });
}
