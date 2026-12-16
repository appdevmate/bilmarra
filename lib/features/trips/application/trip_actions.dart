import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'trip_search_controller.dart';
import 'trips_providers.dart';

/// Owner actions on a trip, and the one place that refreshes the trip lists
/// after a change (Phase 4). A plain [Provider] that is never disposed, so a
/// refresh still works when the screen that started the action has closed.
class TripActions {
  TripActions(this._ref);

  final Ref _ref;

  Future<void> cancel(String tripId) async {
    try {
      await _ref.read(myTripsRepositoryProvider).cancel(tripId);
    } finally {
      refresh(tripId);
    }
  }

  Future<void> complete(String tripId) async {
    try {
      await _ref.read(myTripsRepositoryProvider).complete(tripId);
    } finally {
      refresh(tripId);
    }
  }

  /// Reloads every view that shows trips. Never throws.
  void refresh([String? tripId]) {
    try {
      if (tripId != null) {
        _ref.invalidate(tripDetailsProvider(tripId));
        _ref.invalidate(myTripProvider(tripId));
      }
      _ref.invalidate(homeTripsProvider);
      _ref.invalidate(tripSearchProvider);
    } on Object {
      // A refresh is best effort: the data is already saved on the server.
    }
  }
}

final tripActionsProvider = Provider<TripActions>(TripActions.new);
