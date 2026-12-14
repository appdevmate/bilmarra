import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const TripValidator validator = TripValidator();
  final DateTime now = DateTime(2026, 12, 14, 10);

  TripDraft validDraft() => TripDraft(
    destination: SamplePlaces.villaggio,
    category: TripCategory.malls,
    departureAt: now.add(const Duration(hours: 2)),
    expectedReturnAt: now.add(const Duration(hours: 5)),
    startArea: SampleAreas.alRayyan,
    minServiceFeeText: '15',
  );

  List<TripValidationError> check(TripWizardStep step, TripDraft d) =>
      validator.validateStep(step, d, now: now);

  test('a complete draft has no errors', () {
    expect(validator.validateAll(validDraft(), now: now), isEmpty);
    expect(validator.firstInvalidStep(validDraft(), now: now), isNull);
  });

  test('empty draft fails on the first step', () {
    expect(
      validator.firstInvalidStep(const TripDraft(), now: now),
      TripWizardStep.destination,
    );
    expect(
      check(TripWizardStep.destination, const TripDraft()),
      <TripValidationError>[TripValidationError.destinationRequired],
    );
  });

  test('category is required', () {
    expect(
      check(TripWizardStep.category, const TripDraft()),
      <TripValidationError>[TripValidationError.categoryRequired],
    );
  });

  group('departure', () {
    test('is required', () {
      expect(
        check(TripWizardStep.departure, const TripDraft()),
        <TripValidationError>[TripValidationError.departureRequired],
      );
    });

    test('cannot be in the past or exactly now', () {
      for (final DateTime t in <DateTime>[
        now,
        now.subtract(const Duration(minutes: 1)),
      ]) {
        expect(
          check(TripWizardStep.departure, TripDraft(departureAt: t)),
          <TripValidationError>[TripValidationError.departureInPast],
        );
      }
    });
  });

  group('return', () {
    test('is required', () {
      expect(
        check(TripWizardStep.expectedReturn, validDraft().copyWith()),
        isEmpty,
      );
      expect(
        check(TripWizardStep.expectedReturn, const TripDraft()),
        <TripValidationError>[TripValidationError.returnRequired],
      );
    });

    test('must be after departure', () {
      final TripDraft d = validDraft().copyWith(
        expectedReturnAt: now.add(const Duration(hours: 2)),
      );
      expect(check(TripWizardStep.expectedReturn, d), <TripValidationError>[
        TripValidationError.returnBeforeDeparture,
      ]);
    });
  });

  test('start area is required', () {
    expect(
      check(TripWizardStep.startArea, const TripDraft()),
      <TripValidationError>[TripValidationError.startAreaRequired],
    );
  });

  test('at least one delivery method', () {
    final TripDraft d = validDraft().copyWith(
      deliveryMethods: <DeliveryMethod>{},
    );
    expect(check(TripWizardStep.delivery, d), <TripValidationError>[
      TripValidationError.deliveryRequired,
    ]);
  });

  group('capacity', () {
    test('max requests must be in range', () {
      for (final int n in <int>[0, TripLimits.maxRequests + 1]) {
        expect(
          check(TripWizardStep.capacity, validDraft().copyWith(maxRequests: n)),
          contains(TripValidationError.maxRequestsOutOfRange),
        );
      }
      expect(
        check(TripWizardStep.capacity, validDraft().copyWith(maxRequests: 10)),
        isEmpty,
      );
    });

    test('weight is optional but must be valid when given', () {
      expect(check(TripWizardStep.capacity, validDraft()), isEmpty);
      for (final String kg in <String>['0', '51', 'abc', '2.5', '-1']) {
        expect(
          check(
            TripWizardStep.capacity,
            validDraft().copyWith(maxWeightKgText: kg),
          ),
          <TripValidationError>[TripValidationError.maxWeightInvalid],
          reason: 'kg=$kg',
        );
      }
      expect(
        check(
          TripWizardStep.capacity,
          validDraft().copyWith(maxWeightKgText: ' 5 '),
        ),
        isEmpty,
      );
    });
  });

  group('fee', () {
    test('is required', () {
      expect(
        check(
          TripWizardStep.fee,
          validDraft().copyWith(minServiceFeeText: ' '),
        ),
        <TripValidationError>[TripValidationError.feeRequired],
      );
    });

    test('must be a whole number in range', () {
      for (final String fee in <String>['-1', '1001', '12.5', 'ten']) {
        expect(
          check(
            TripWizardStep.fee,
            validDraft().copyWith(minServiceFeeText: fee),
          ),
          <TripValidationError>[TripValidationError.feeInvalid],
          reason: 'fee=$fee',
        );
      }
      for (final String fee in <String>['0', '1000', '15']) {
        expect(
          check(
            TripWizardStep.fee,
            validDraft().copyWith(minServiceFeeText: fee),
          ),
          isEmpty,
        );
      }
    });
  });

  test('notes over the limit fail', () {
    final String long = 'a' * (TripLimits.maxNotesLength + 1);
    expect(
      check(TripWizardStep.notes, validDraft().copyWith(notes: long)),
      <TripValidationError>[TripValidationError.notesTooLong],
    );
    expect(
      check(
        TripWizardStep.notes,
        validDraft().copyWith(notes: 'a' * TripLimits.maxNotesLength),
      ),
      isEmpty,
    );
  });

  test('review step reports all remaining errors', () {
    final TripDraft d = validDraft().copyWith(minServiceFeeText: 'x');
    expect(check(TripWizardStep.review, d), <TripValidationError>[
      TripValidationError.feeInvalid,
    ]);
    expect(validator.firstInvalidStep(d, now: now), TripWizardStep.fee);
  });

  group('more boundaries', () {
    test('1 request and weights 1 and 50 kg pass', () {
      expect(
        check(TripWizardStep.capacity, validDraft().copyWith(maxRequests: 1)),
        isEmpty,
      );
      for (final String kg in <String>['1', '50']) {
        expect(
          check(
            TripWizardStep.capacity,
            validDraft().copyWith(maxWeightKgText: kg),
          ),
          isEmpty,
        );
      }
    });

    test('a return time with no departure gives no return error', () {
      final TripDraft d = TripDraft(
        expectedReturnAt: now.add(const Duration(hours: 1)),
      );
      expect(check(TripWizardStep.expectedReturn, d), isEmpty);
    });
  });

  group('Arabic digits', () {
    test('parseWholeNumber reads Western, Arabic-Indic and Persian digits', () {
      expect(parseWholeNumber('15'), 15);
      expect(parseWholeNumber('١٥'), 15);
      expect(parseWholeNumber('۲۰'), 20);
      expect(parseWholeNumber(' ٣ '), 3);
      expect(parseWholeNumber('١٫٥'), isNull);
      expect(parseWholeNumber(''), isNull);
      expect(parseWholeNumber('0x10'), isNull);
      expect(parseWholeNumber('+5'), isNull);
      expect(parseWholeNumber('-5'), isNull);
    });

    test('fee and weight typed with an Arabic keyboard are valid', () {
      final TripDraft d = validDraft().copyWith(
        minServiceFeeText: '١٥',
        maxWeightKgText: '٥',
      );
      expect(check(TripWizardStep.fee, d), isEmpty);
      expect(check(TripWizardStep.capacity, d), isEmpty);
      expect(d.minServiceFeeQar, 15);
      expect(d.maxWeightKg, 5);
    });
  });
}
