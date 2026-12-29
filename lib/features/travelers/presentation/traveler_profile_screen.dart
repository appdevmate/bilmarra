import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/trust_widgets.dart';
import '../../../shared/widgets/user_text.dart';
import '../../favorites/domain/favorites.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../reviews/application/reviews_providers.dart';
import '../../reviews/presentation/reviews_section.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/data/report_repository.dart';
import '../../trips/domain/trip.dart';
import '../../trips/domain/trip_report.dart';
import '../../trips/presentation/details/report_trip_sheet.dart';
import '../../trips/presentation/widgets/trip_card.dart';

/// A traveler's public profile (signed-in users only: route guard and
/// firestore.rules). Shows name, photo, badge, rating, area and upcoming
/// trips. Never phone, email or an exact location.
class TravelerProfileScreen extends ConsumerWidget {
  const TravelerProfileScreen({
    required this.uid,
    this.asCustomer = false,
    super.key,
  });

  final String uid;

  /// Shows the reviews as a customer first (opened from a request).
  final bool asCustomer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PublicProfile?> profile = ref.watch(
      travelerProfileProvider(uid),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.travelerProfileTitle)),
      body: switch (profile) {
        AsyncData(value: final PublicProfile p) => _Body(
          profile: p,
          asCustomer: asCustomer,
        ),
        AsyncData() => EmptyView(
          icon: Icons.person_off_outlined,
          title: l10n.travelerNotFound,
        ),
        AsyncError() => ErrorView(
          onRetry: () => ref.invalidate(travelerProfileProvider(uid)),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.profile, required this.asCustomer});

  final PublicProfile profile;
  final bool asCustomer;

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ReportRepository reports = ref.read(reportRepositoryProvider);
    final bool? sent = await showReportSheet(
      context,
      title: l10n.reportPerson,
      body: l10n.reportPersonBody,
      send: (ReportReason reason, String? note) =>
          reports.reportPerson(profile.uid, reason, note),
    );
    if (sent ?? false) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportSent)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool me = ref.watch(currentUidProvider) == profile.uid;
    final AsyncValue<List<Trip>> trips = ref.watch(
      travelerTripsProvider(profile.uid),
    );
    // People come here for the reviews of a customer, and for their own.
    final bool reviewsFirst = me || asCustomer;
    final List<Widget> reviews = <Widget>[
      const SizedBox(height: 24),
      ReviewsSection(
        uid: profile.uid,
        initialRole: asCustomer ? RequestRole.customer : RequestRole.traveler,
      ),
    ];
    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(reviewListProvider);
        return ref.refresh(travelerTripsProvider(profile.uid).future);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (profile.isSample) ...<Widget>[
            const SampleDataBanner(),
            const SizedBox(height: 12),
          ],
          Center(
            child: ProfileAvatar(
              name: profile.displayName,
              photoPath: profile.photoPath,
              radius: 44,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: UserText(
                  profile.displayName,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 6),
              VerificationBadge(level: profile.verificationLevel),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            <String>[
              if (profile.ratingCount == 0)
                l10n.newTraveler
              else
                l10n.ratingWithCount(
                  Formatters.decimal(context, profile.ratingAvg),
                  profile.ratingCount,
                ),
              if (profile.city != null) l10n.area(profile.city!),
            ].reduce(l10n.joinDot),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.customerRatingLine(
              profile.customerRatingCount == 0
                  ? l10n.reviewsEmpty
                  : l10n.ratingWithCount(
                      Formatters.decimal(context, profile.customerRatingAvg),
                      profile.customerRatingCount,
                    ),
            ),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.orderCompletedCount(profile.completedOrders),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (profile.isTrustedTraveler) ...<Widget>[
            const SizedBox(height: 8),
            const Center(child: TrustedBadge(withLabel: true)),
          ],
          if (profile.bio != null &&
              profile.bio!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            UserText(profile.bio!, textAlign: TextAlign.center),
          ],
          if (!me) ...<Widget>[
            const SizedBox(height: 16),
            Center(
              child: FavoriteButton(
                type: FavoriteType.traveler,
                targetId: profile.uid,
                returnPath: AppRoutes.traveler(profile.uid),
              ),
            ),
          ],
          if (!me) ...<Widget>[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () => _report(context, ref),
                icon: const Icon(Icons.flag_outlined),
                label: Text(l10n.reportPerson),
              ),
            ),
          ],
          if (reviewsFirst) ...reviews,
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              l10n.travelerUpcomingTrips,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...switch (trips) {
            AsyncData(:final List<Trip> value) when value.isEmpty => <Widget>[
              EmptyView(
                icon: Icons.luggage_outlined,
                title: l10n.travelerNoTrips,
              ),
            ],
            AsyncData(:final List<Trip> value) => <Widget>[
              if (!profile.isSample &&
                  value.any((Trip t) => t.isSample)) ...<Widget>[
                const SampleDataBanner(),
                const SizedBox(height: 8),
              ],
              for (final Trip t in value)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 12),
                  child: TripCard(
                    trip: t,
                    onTap: () => context.push(AppRoutes.tripDetails(t.id)),
                  ),
                ),
            ],
            AsyncError() => <Widget>[
              ErrorView(
                onRetry: () =>
                    ref.invalidate(travelerTripsProvider(profile.uid)),
              ),
            ],
            _ => <Widget>[const LoadingView()],
          },
          if (!reviewsFirst) ...reviews,
        ],
      ),
    );
  }
}
