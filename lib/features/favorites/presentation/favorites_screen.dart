import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/place.dart';
import '../../trips/presentation/trip_labels.dart';
import '../application/favorites_providers.dart';
import '../domain/favorites.dart';
import 'favorite_button.dart';

/// Favorites (screen 22): followed travelers and saved destinations.
/// Private to the user (firestore.rules).
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Favorites> favorites = ref.watch(favoritesProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.favoritesTitle),
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: l10n.favoritesTravelers),
              Tab(text: l10n.favoritesDestinations),
            ],
          ),
        ),
        body: switch (favorites) {
          AsyncData(:final Favorites value) => TabBarView(
            children: <Widget>[
              _Travelers(ids: value.travelerIds.toList()..sort()),
              _Destinations(ids: value.placeIds),
            ],
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(favoritesProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _Travelers extends ConsumerWidget {
  const _Travelers({required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // BLM-T-0040: seeded travelers are sample data, so say so.
    final bool anySample = ids.any(
      (String id) =>
          ref.watch(travelerProfileProvider(id)).value?.isSample ?? false,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (ids.isEmpty) {
      return EmptyView(
        icon: Icons.person_add_alt,
        title: l10n.favoritesNoTravelers,
        message: l10n.favoritesNoTravelersHint,
      );
    }
    return ListView(
      children: <Widget>[
        if (anySample) const _SampleBanner(),
        for (final String id in ids) _TravelerTile(uid: id),
      ],
    );
  }
}

class _TravelerTile extends ConsumerWidget {
  const _TravelerTile({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PublicProfile?> profile = ref.watch(
      travelerProfileProvider(uid),
    );
    final PublicProfile? p = profile.value;
    // A deleted, suspended or unreadable profile: say so, never "Loading"
    // for ever. The user can still unfollow.
    final bool unavailable =
        (profile.hasValue && p == null) ||
        (profile.hasError && !profile.isLoading);
    final String name =
        p?.displayName ?? (unavailable ? l10n.travelerNotFound : l10n.loading);
    return ListTile(
      leading: ProfileAvatar(name: name, photoPath: p?.photoPath, radius: 20),
      title: Text(name),
      onTap: unavailable ? null : () => context.push(AppRoutes.traveler(uid)),
      trailing: FavoriteButton(
        type: FavoriteType.traveler,
        targetId: uid,
        returnPath: AppRoutes.favorites,
        compact: true,
      ),
    );
  }
}

class _Destinations extends ConsumerWidget {
  const _Destinations({required this.ids});

  final Set<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    if (ids.isEmpty) {
      return EmptyView(
        icon: Icons.bookmark_border,
        title: l10n.favoritesNoDestinations,
        message: l10n.favoritesNoDestinationsHint,
      );
    }
    return switch (ref.watch(placesProvider)) {
      AsyncData(:final List<Place> value) => ListView(
        children: <Widget>[
          if (value.any((Place p) => p.isSample && ids.contains(p.id)))
            const _SampleBanner(),
          for (final Place p in value.where((Place p) => ids.contains(p.id)))
            ListTile(
              leading: Icon(p.category.icon),
              title: Text(p.name.resolve(locale)),
              subtitle: Text(l10n.favoritesSeeTrips),
              onTap: () => context.go(
                AppRoutes.tripsFiltered(query: p.name.resolve(locale)),
              ),
              trailing: FavoriteButton(
                type: FavoriteType.destination,
                targetId: p.id,
                returnPath: AppRoutes.favorites,
                compact: true,
              ),
            ),
          // Saved places no longer in the catalog: shown so the user can
          // remove them (they count toward the limit).
          for (final String id in ids.where(
            (String id) => !value.any((Place p) => p.id == id),
          ))
            ListTile(
              leading: const Icon(Icons.wrong_location_outlined),
              title: Text(l10n.placeNotAvailable),
              trailing: FavoriteButton(
                type: FavoriteType.destination,
                targetId: id,
                returnPath: AppRoutes.favorites,
                compact: true,
              ),
            ),
        ],
      ),
      AsyncError() => ErrorView(onRetry: () => ref.invalidate(placesProvider)),
      _ => const LoadingView(),
    };
  }
}

class _SampleBanner extends StatelessWidget {
  const _SampleBanner();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
    child: SampleDataBanner(),
  );
}
