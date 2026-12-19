import 'package:bilmarra/features/trips/data/trip_mapper.dart';
import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/authentication/data/auth_repository.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/trips/application/trip_wizard_controller.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/firestore_trip_repository.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';
import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/data/trip_draft_store.dart';
import 'package:bilmarra/features/trips/domain/start_areas.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_validator.dart';
import 'package:bilmarra/features/trips/presentation/details/owner_trip_actions.dart';
import 'package:bilmarra/features/trips/presentation/map/pin_groups.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/trip_builders.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);

  TripDraft fullDraft() => TripDraft(
    destination: SamplePlaces.villaggio,
    category: TripCategory.malls,
    departureAt: now.add(const Duration(hours: 2)),
    expectedReturnAt: now.add(const Duration(hours: 4)),
    startArea: StartAreas.byId('doha'),
    deliveryMethods: const <DeliveryMethod>{
      DeliveryMethod.meetPublic,
      DeliveryMethod.arrangePickup,
    },
    maxRequests: 4,
    smallItemsOnly: true,
    maxWeightKgText: '٨',
    minServiceFeeText: '15',
    notes: '  Ground floor  ',
  );

  group('callable payload (tripPayload)', () {
    test('sends only the keys the backend accepts, times in ms', () {
      final Map<String, Object?> p = tripPayload(fullDraft());
      expect(p.keys.toSet(), <String>{
        'placeId',
        'category',
        'departureAt',
        'expectedReturnAt',
        'startAreaId',
        'deliveryMethods',
        'capacity',
        'minServiceFeeQar',
        'notes',
      });
      expect(p['placeId'], SamplePlaces.villaggio.id);
      expect(p['category'], 'malls');
      expect(
        p['departureAt'],
        now.add(const Duration(hours: 2)).millisecondsSinceEpoch,
      );
      expect(p['startAreaId'], 'doha');
      expect(p['deliveryMethods'], <String>['meetPublic', 'arrangePickup']);
      expect(p['capacity'], <String, Object?>{
        'maxRequests': 4,
        'smallItemsOnly': true,
        'noFragile': false,
        'maxWeightKg': 8, // Arabic-keyboard digits are read
      });
      expect(p['minServiceFeeQar'], 15);
      expect(p['notes'], 'Ground floor');
      // Never status, owner or sample flags (golden rule).
      for (final String k in <String>['status', 'travelerId', 'isSample']) {
        expect(p.containsKey(k), isFalse);
      }
    });

    test('empty weight and notes become null', () {
      final Map<String, Object?> p = tripPayload(
        fullDraft().copyWith(maxWeightKgText: ' ', notes: '   '),
      );
      expect((p['capacity']! as Map<String, Object?>)['maxWeightKg'], isNull);
      expect(p['notes'], isNull);
    });
  });

  group('callable errors (mapTripCallableError)', () {
    test('maps each backend message to a failure', () {
      TripActionFailureCode c(String code, String? m) =>
          mapTripCallableError(code, m).code;
      expect(
        c('failed-precondition', 'phone-required'),
        TripActionFailureCode.phoneRequired,
      );
      expect(
        c('resource-exhausted', 'open-trips-limit'),
        TripActionFailureCode.openTripsLimit,
      );
      expect(
        c('resource-exhausted', 'rate-limited'),
        TripActionFailureCode.rateLimited,
      );
      expect(
        c('failed-precondition', 'not-editable'),
        TripActionFailureCode.notEditable,
      );
      expect(
        c('failed-precondition', 'has-commitments'),
        TripActionFailureCode.hasCommitments,
      );
      expect(
        c('failed-precondition', 'not-cancellable'),
        TripActionFailureCode.notAllowedNow,
      );
      expect(
        c('failed-precondition', 'not-completable'),
        TripActionFailureCode.notAllowedNow,
      );
      expect(
        c('failed-precondition', 'international-disabled'),
        TripActionFailureCode.internationalDisabled,
      );
      expect(
        c('invalid-argument', 'contact-info'),
        TripActionFailureCode.contactInfo,
      );
      expect(
        c('not-found', 'place-not-found'),
        TripActionFailureCode.placeNotFound,
      );
      expect(c('not-found', 'trip-not-found'), TripActionFailureCode.notFound);
      expect(
        c('permission-denied', 'account-suspended'),
        TripActionFailureCode.suspended,
      );
      expect(c('unauthenticated', null), TripActionFailureCode.signInRequired);
      expect(c('unavailable', null), TripActionFailureCode.network);
      expect(c('internal', 'boom'), TripActionFailureCode.unknown);
    });

    test('an invalid field names the step to open', () {
      final TripActionFailure f = mapTripCallableError(
        'invalid-argument',
        'invalid-departureAt',
      );
      expect(f.code, TripActionFailureCode.invalidInput);
      expect(f.detail, 'departureAt');
      expect(stepForField(f.detail), TripWizardStep.departure);
      expect(stepForField('maxWeightKg'), TripWizardStep.capacity);
      expect(stepForField('notes'), TripWizardStep.notes);
      expect(stepForField('unknown'), isNull);
    });
  });

  group('validator limits (owner decision D1)', () {
    const TripValidator v = TripValidator();
    test('departure at most 30 days ahead', () {
      final TripDraft ok = fullDraft().copyWith(
        departureAt: now.add(const Duration(days: 30)),
      );
      expect(v.validateStep(TripWizardStep.departure, ok, now: now), isEmpty);
      final TripDraft far = fullDraft().copyWith(
        departureAt: now.add(const Duration(days: 30, minutes: 1)),
      );
      expect(
        v.validateStep(TripWizardStep.departure, far, now: now),
        <TripValidationError>[TripValidationError.departureTooFar],
      );
    });

    test('return at most 7 days after departure', () {
      final DateTime dep = now.add(const Duration(hours: 1));
      final TripDraft ok = fullDraft().copyWith(
        departureAt: dep,
        expectedReturnAt: dep.add(const Duration(days: 7)),
      );
      expect(
        v.validateStep(TripWizardStep.expectedReturn, ok, now: now),
        isEmpty,
      );
      final TripDraft long = ok.copyWith(
        expectedReturnAt: dep.add(const Duration(days: 7, minutes: 1)),
      );
      expect(
        v.validateStep(TripWizardStep.expectedReturn, long, now: now),
        <TripValidationError>[TripValidationError.tripTooLong],
      );
    });

    test('limits match the backend values', () {
      expect(TripLimits.maxOpenTrips, 5);
      expect(TripLimits.maxRequests, 10);
      expect(TripLimits.maxWeightKg, 50);
      expect(TripLimits.maxFeeQar, 1000);
      expect(TripLimits.maxNotesLength, 300);
    });
  });

  group('draft on the device (decision D4)', () {
    test('json round trip keeps every field', () {
      final TripDraft d = fullDraft();
      final TripDraft back = draftFromJson(
        draftToJson(d),
        places: SamplePlaces.all,
        areas: StartAreas.all,
      );
      expect(back.destination, SamplePlaces.villaggio);
      expect(back.category, TripCategory.malls);
      expect(back.departureAt, d.departureAt);
      expect(back.expectedReturnAt, d.expectedReturnAt);
      expect(back.startArea?.id, 'doha');
      expect(back.deliveryMethods, d.deliveryMethods);
      expect(back.maxRequests, 4);
      expect(back.smallItemsOnly, isTrue);
      expect(back.maxWeightKgText, '٨');
      expect(back.minServiceFeeText, '15');
      expect(back.notes, '  Ground floor  ');
    });

    test('a place that left the list is dropped; bad data is ignored', () {
      final TripDraft back = draftFromJson(
        <String, Object?>{
          'placeId': 'gone',
          'delivery': 'x',
          'maxRequests': 'x',
        },
        places: SamplePlaces.all,
        areas: StartAreas.all,
      );
      expect(back.destination, isNull);
      expect(back.deliveryMethods, <DeliveryMethod>{DeliveryMethod.meetPublic});
      expect(back.maxRequests, 3);
    });

    test('stored per user and cleared', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        TripDraftStore.keyFor('other'): '{not json',
      });
      final TripDraftStore store = TripDraftStore(
        await SharedPreferences.getInstance(),
      );
      await store.save('sara', fullDraft());
      expect(store.has('sara'), isTrue);
      expect(store.has('bob'), isFalse);
      expect(
        store.load('bob', places: SamplePlaces.all, areas: StartAreas.all),
        isNull,
      );
      expect(
        store.load('other', places: SamplePlaces.all, areas: StartAreas.all),
        isNull,
      );
      final TripDraft? d = store.load(
        'sara',
        places: SamplePlaces.all,
        areas: StartAreas.all,
      );
      expect(d?.destination, SamplePlaces.villaggio);
      await store.clear('sara');
      expect(store.has('sara'), isFalse);
    });
  });

  group('owner options (state table)', () {
    test('published, not started: edit and cancel, not done', () {
      final OwnerTripOptions o = OwnerTripOptions(
        buildTrip(now: now, departsInHours: 2),
        now,
      );
      expect((o.canEdit, o.canCancel, o.canComplete), (true, true, false));
    });

    test('published but departure passed: done and cancel, no edit', () {
      final OwnerTripOptions o = OwnerTripOptions(
        buildTrip(now: now, departsIn: const Duration(minutes: -5)),
        now,
      );
      expect((o.canEdit, o.canCancel, o.canComplete), (false, true, true));
    });

    test('active: done and cancel', () {
      final OwnerTripOptions o = OwnerTripOptions(
        buildTrip(now: now, status: TripStatus.active, departsInHours: -1),
        now,
      );
      expect((o.canEdit, o.canCancel, o.canComplete), (false, true, true));
    });

    test('accepted requests block editing', () {
      final OwnerTripOptions o = OwnerTripOptions(
        buildTrip(now: now, accepted: 1),
        now,
      );
      expect(o.canEdit, isFalse);
    });

    test('final statuses allow nothing', () {
      for (final TripStatus s in <TripStatus>[
        TripStatus.cancelled,
        TripStatus.completed,
        TripStatus.expired,
      ]) {
        expect(
          OwnerTripOptions(buildTrip(now: now, status: s), now).any,
          isFalse,
        );
      }
    });
  });

  group('editing an existing trip (draftFromTrip)', () {
    test('fills every step', () {
      final Trip t = buildTrip(now: now, fee: 25, maxRequests: 6);
      final TripDraft d = draftFromTrip(t);
      expect(d.destination, t.destination);
      expect(d.departureAt, t.departureAt);
      expect(d.minServiceFeeText, '25');
      expect(d.maxRequests, 6);
      expect(d.maxWeightKgText, '');
      expect(const TripValidator().firstInvalidStep(d, now: now), isNull);
    });
  });

  group('map pin groups (BLM-T-0046)', () {
    test('pins closer than the minimum join one group', () {
      final List<List<int>> g = groupOverlappingPins(<Offset>[
        const Offset(100, 100),
        const Offset(110, 105),
        const Offset(300, 300),
        const Offset(120, 95),
      ]);
      expect(g, <List<int>>[
        <int>[0, 1, 3],
        <int>[2],
      ]);
    });

    test('pins far apart stay alone; the group centre is the average', () {
      final List<Offset> pts = <Offset>[
        const Offset(0, 0),
        const Offset(100, 0),
      ];
      expect(groupOverlappingPins(pts), hasLength(2));
      expect(groupCentre(pts, <int>[0, 1]), const Offset(50, 0));
      expect(groupOverlappingPins(const <Offset>[]), isEmpty);
    });
  });

  group('account gone (BLM-T-0045)', () {
    test('codes and Android messages that mean the account is gone', () {
      expect(isAccountGoneError('user-not-found', null), isTrue);
      expect(isAccountGoneError('user-disabled', null), isTrue);
      expect(isAccountGoneError('user-token-expired', null), isTrue);
      expect(
        isAccountGoneError('unknown', 'Error: INVALID_REFRESH_TOKEN'),
        isTrue,
      );
      expect(isAccountGoneError('internal-error', 'TOKEN_EXPIRED'), isTrue);
    });

    test('network errors keep the user signed in', () {
      expect(isAccountGoneError('network-request-failed', null), isFalse);
      expect(isAccountGoneError('too-many-requests', 'try later'), isFalse);
    });
  });

  group('sample flags (BLM-T-0040)', () {
    test('profiles and places read isSample', () {
      expect(
        PublicProfile.fromJson('x', <String, Object?>{
          'displayName': 'A',
          'isSample': true,
        }).isSample,
        isTrue,
      );
      expect(
        PublicProfile.fromJson('x', <String, Object?>{
          'displayName': 'A',
        }).isSample,
        isFalse,
      );
      expect(
        placeFromFirestore('p', <String, dynamic>{
          'name': <String, String>{'ar': 'أ', 'en': 'A'},
          'category': 'malls',
          'isSample': true,
        })?.isSample,
        isTrue,
      );
    });
  });

  group('providers', () {
    late SharedPreferences prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
    });

    test('guests read trips_public, signed-in users read trips (D3)', () async {
      final FakeAuthRepository auth = FakeAuthRepository();
      final ProviderContainer c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(currentUidProvider, (_, _) {});
      await c.read(authStateProvider.future);
      expect(
        c.read(tripsCollectionProvider),
        FirestoreTripRepository.guestCollection,
      );
      auth.emit(kTestUser);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(tripsCollectionProvider),
        FirestoreTripRepository.signedInCollection,
      );
    });

    test(
      'wizard: publish clears the draft; a backend error opens its step',
      () async {
        final SampleTripRepository trips = SampleTripRepository(
          clock: () => now,
        );
        final SampleMyTripsRepository mine = SampleMyTripsRepository(
          trips,
          clock: () => now,
        );
        final ProviderContainer c = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            sharedPreferencesProvider.overrideWithValue(prefs),
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepository(signedIn: kTestUserWithPhone),
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
            tripRepositoryProvider.overrideWithValue(trips),
            myTripsRepositoryProvider.overrideWithValue(mine),
          ],
        );
        addTearDown(c.dispose);
        c.listen(tripWizardControllerProvider, (_, _) {});
        c.listen(currentUidProvider, (_, _) {});
        await c.read(authStateProvider.future);
        final TripWizardController w = c.read(
          tripWizardControllerProvider.notifier,
        );
        w.restoreDraft(fullDraft());
        await w.saveDraft();
        final TripDraftStore store = c.read(tripDraftStoreProvider);
        expect(store.has(kTestUser.uid), isTrue);

        mine.failNext = const TripActionFailure(
          TripActionFailureCode.contactInfo,
        );
        await expectLater(w.publish(), throwsA(isA<TripActionFailure>()));
        expect(c.read(tripWizardControllerProvider).step, TripWizardStep.notes);
        expect(store.has(kTestUser.uid), isTrue);

        mine.failNext = const TripActionFailure(
          TripActionFailureCode.invalidInput,
          'departureAt',
        );
        await expectLater(w.publish(), throwsA(isA<TripActionFailure>()));
        expect(
          c.read(tripWizardControllerProvider).step,
          TripWizardStep.departure,
        );

        final String? id = await w.publish();
        expect(id, isNotNull);
        expect(trips.byId(id!)?.traveler.id, kTestUser.uid);
        expect(store.has(kTestUser.uid), isFalse);
      },
    );

    test('wizard: two publishes at once send one; a failed draft clean-up '
        'still returns the id', () async {
      final SampleTripRepository trips = SampleTripRepository(clock: () => now);
      final _CountingMyTrips mine = _CountingMyTrips(trips, clock: () => now);
      final ProviderContainer c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(signedIn: kTestUserWithPhone),
          ),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          tripRepositoryProvider.overrideWithValue(trips),
          myTripsRepositoryProvider.overrideWithValue(mine),
          tripDraftStoreProvider.overrideWithValue(_BrokenDraftStore(prefs)),
        ],
      );
      addTearDown(c.dispose);
      c.listen(tripWizardControllerProvider, (_, _) {});
      c.listen(currentUidProvider, (_, _) {});
      await c.read(authStateProvider.future);
      final TripWizardController w = c.read(
        tripWizardControllerProvider.notifier,
      );
      w.restoreDraft(fullDraft());
      final List<String?> ids = await Future.wait(<Future<String?>>[
        w.publish(),
        w.publish(),
      ]);
      expect(mine.publishes, 1);
      expect(ids.whereType<String>(), hasLength(1));
    });

    test('wizard: editing saves changes and never stores a draft', () async {
      final SampleTripRepository trips = SampleTripRepository(clock: () => now);
      final SampleMyTripsRepository mine = SampleMyTripsRepository(
        trips,
        clock: () => now,
      );
      final String id = await mine.publish(fullDraft());
      final ProviderContainer c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(signedIn: kTestUserWithPhone),
          ),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          tripRepositoryProvider.overrideWithValue(trips),
          myTripsRepositoryProvider.overrideWithValue(mine),
        ],
      );
      addTearDown(c.dispose);
      c.listen(tripWizardControllerProvider, (_, _) {});
      c.listen(currentUidProvider, (_, _) {});
      await c.read(authStateProvider.future);
      final TripWizardController w = c.read(
        tripWizardControllerProvider.notifier,
      );
      w.startEdit(trips.byId(id)!);
      expect(c.read(tripWizardControllerProvider).isEditing, isTrue);
      expect(c.read(tripWizardControllerProvider).step, TripWizardStep.review);
      w.goToStep(TripWizardStep.fee);
      w.setFeeText('40');
      expect(w.next(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(tripDraftStoreProvider).has(kTestUser.uid), isFalse);
      expect(await w.publish(), id);
      expect(trips.byId(id)!.minServiceFeeQar, 40);
    });
  });
}

/// Counts publish calls. Test code.
class _CountingMyTrips extends SampleMyTripsRepository {
  _CountingMyTrips(super.trips, {required super.clock});

  int publishes = 0;

  @override
  Future<String> publish(TripDraft draft) async {
    publishes++;
    await Future<void>.delayed(Duration.zero);
    return super.publish(draft);
  }
}

/// Phone storage that fails on clear. Test code.
class _BrokenDraftStore extends TripDraftStore {
  _BrokenDraftStore(super.prefs);

  @override
  Future<void> clear(String uid) => Future<void>.error(StateError('disk'));
}
