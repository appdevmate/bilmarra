import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../favorites/domain/favorites.dart';
import '../../favorites/presentation/favorite_button.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/trip.dart';
import '../../trips/presentation/widgets/trip_card.dart';

/// A traveler's public profile (signed-in users only: route guard and
/// firestore.rules). Shows name, photo, badge, rating, area and upcoming
/// trips. Never phone, email or an exact location.
class TravelerProfileScreen extends ConsumerWidget {
  const TravelerProfileScreen({required this.uid, super.key});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PublicProfile?> profile = ref.watch(
      travelerProfileProvider(uid),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.travelerProfileTitle)),
      body: switch (profile) {
        AsyncData(value: final PublicProfile p) when !p.isSuspended => _Body(
          profile: p,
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
  const _Body({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool me = ref.watch(currentUidProvider) == profile.uid;
    final AsyncValue<List<Trip>> trips = ref.watch(
      travelerTripsProvider(profile.uid),
    );
    return RefreshIndicator(
      onRefresh: () => ref.refresh(travelerTripsProvider(profile.uid).future),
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
                child: Text(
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
            l10n.orderCompletedCount(profile.completedOrders),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (profile.bio != null &&
              profile.bio!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(profile.bio!, textAlign: TextAlign.center),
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
        ],
      ),
    );
  }
}
