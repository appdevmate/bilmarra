import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/trips/application/trip_wizard_controller.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_validator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  late ProviderContainer container;
  late TripWizardController wizard;

  late SampleTripRepository trips;

  setUp(() async {
    trips = SampleTripRepository(clock: () => now);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        tripRepositoryProvider.overrideWithValue(trips),
        myTripsRepositoryProvider.overrideWithValue(
          SampleMyTripsRepository(trips, clock: () => now),
        ),
      ],
    );
    // Keep the auto-dispose provider alive during the test.
    container.listen(tripWizardControllerProvider, (_, _) {});
    wizard = container.read(tripWizardControllerProvider.notifier);
  });

  tearDown(() => container.dispose());

  TripWizardState state() => container.read(tripWizardControllerProvider);

  test('next is blocked and errors shown when the step is invalid', () {
    expect(wizard.next(), isFalse);
    expect(state().step, TripWizardStep.destination);
    expect(state().showErrors, isTrue);
  });

  test('choosing a destination also suggests its category', () {
    wizard.setDestination(SamplePlaces.starbucks);
    expect(state().draft.category, TripCategory.coffee);
    expect(wizard.next(), isTrue);
    expect(state().step, TripWizardStep.category);
    expect(state().showErrors, isFalse);
  });

  test('back goes to the previous step and stops at the first', () {
    wizard.back();
    expect(state().step, TripWizardStep.destination);
    wizard.setDestination(SamplePlaces.villaggio);
    wizard.next();
    wizard.back();
    expect(state().step, TripWizardStep.destination);
  });

  test('toggleDelivery adds and removes a method', () {
    wizard.toggleDelivery(DeliveryMethod.arrangePickup);
    expect(
      state().draft.deliveryMethods,
      contains(DeliveryMethod.arrangePickup),
    );
    wizard.toggleDelivery(DeliveryMethod.arrangePickup);
    expect(
      state().draft.deliveryMethods,
      isNot(contains(DeliveryMethod.arrangePickup)),
    );
  });

  test('publish jumps to the first bad step instead of publishing', () async {
    wizard.setDestination(SamplePlaces.villaggio);
    final String? id = await wizard.publish();
    expect(id, isNull);
    expect(state().step, TripWizardStep.departure);
    expect(state().showErrors, isTrue);
  });

  test('a full walk through all 10 steps publishes a trip', () async {
    final int before = (await container.read(homeTripsProvider.future))
        .all
        .length;
    wizard.setDestination(SamplePlaces.villaggio);
    expect(wizard.next(), isTrue);
    expect(wizard.next(), isTrue); // category came from destination
    wizard.setDeparture(now.add(const Duration(hours: 1)));
    expect(wizard.next(), isTrue);
    wizard.setReturn(now.add(const Duration(hours: 4)));
    expect(wizard.next(), isTrue);
    wizard.setStartArea(SampleAreas.westBay);
    expect(wizard.next(), isTrue);
    expect(wizard.next(), isTrue); // delivery default: meet in public
    wizard.setMaxRequests(4);
    expect(wizard.next(), isTrue);
    wizard.setFeeText('12');
    expect(wizard.next(), isTrue);
    wizard.setNotes('Ground floor only');
    expect(wizard.next(), isTrue);
    expect(state().step, TripWizardStep.review);
    expect(state().isLast, isTrue);

    final String? id = await wizard.publish();
    expect(id, isNotNull);
    final Trip trip = trips.byId(id!)!;
    expect(trip.status, TripStatus.published);
    expect(trip.capacity.maxRequests, 4);
    expect(trip.notes, 'Ground floor only');
    final List<Trip> after = (await container.read(homeTripsProvider.future))
        .all;
    expect(after, hasLength(before + 1));
    expect(state().isPublishing, isFalse);
  });
}
