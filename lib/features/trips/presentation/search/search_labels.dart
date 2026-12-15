import '../../../../core/localization/generated/app_localizations.dart';
import '../../domain/trip_query.dart';

extension DayFilterLabel on DayFilter {
  String label(AppLocalizations l10n) => switch (this) {
    DayFilter.any => l10n.filterAny,
    DayFilter.today => l10n.filterToday,
    DayFilter.tomorrow => l10n.filterTomorrow,
  };
}

extension TimeOfDayFilterLabel on TimeOfDayFilter {
  String label(AppLocalizations l10n) => switch (this) {
    TimeOfDayFilter.any => l10n.filterAny,
    TimeOfDayFilter.morning => l10n.filterMorning,
    TimeOfDayFilter.afternoon => l10n.filterAfternoon,
    TimeOfDayFilter.evening => l10n.filterEvening,
    TimeOfDayFilter.night => l10n.filterNight,
  };
}

extension TripSortLabel on TripSort {
  String label(AppLocalizations l10n) => switch (this) {
    TripSort.endingSoonest => l10n.sortEndingSoonest,
    TripSort.newest => l10n.sortNewest,
    TripSort.lowestFee => l10n.sortLowestFee,
    TripSort.highestRating => l10n.sortHighestRating,
    TripSort.nearest => l10n.sortNearest,
  };
}
