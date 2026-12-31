import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/bilmarra_logo.dart';
import '../../../shared/widgets/state_views.dart';
import '../../favorites/application/favorites_providers.dart';
import '../../favorites/domain/favorites.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/qatar_area.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../support/presentation/suspended_banner.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/recent_search.dart';
import '../../trips/domain/place.dart';
import '../../trips/domain/recommendations.dart';
import '../../trips/domain/trip.dart';
import '../../trips/domain/trip_enums.dart';
import '../../trips/presentation/trip_labels.dart';
import '../../trips/presentation/widgets/trip_card.dart';

/// Home screen (SPEC section 7). Trips come from Firestore (the emulator
/// with SAMPLE data until a real project is approved).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// The "I'm Going" button shrinks to an icon while scrolling down
  /// (BLM-T-0016) and grows back near the top or when scrolling up.
  bool _fabExtended = true;

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification && n.metrics.axis == Axis.vertical) {
      final double delta = n.scrollDelta ?? 0;
      final bool extend = n.metrics.pixels < 80 || delta < 0;
      if (extend != _fabExtended && delta.abs() > 2) {
        setState(() => _fabExtended = extend);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<HomeTrips> trips = ref.watch(homeTripsProvider);
    return Scaffold(
      body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(homeTripsProvider.future),
            child: CustomScrollView(
              slivers: <Widget>[
                const SliverToBoxAdapter(child: _HomeHeader()),
                const SliverPadding(
                  padding: EdgeInsetsDirectional.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(child: SuspendedBanner()),
                ),
                const SliverToBoxAdapter(child: _CategoryStrip()),
                // A refresh keeps the current sections on screen.
                ...switch (trips) {
                  AsyncValue(hasError: true, isLoading: false) => <Widget>[
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorView(
                        onRetry: () => ref.invalidate(homeTripsProvider),
                      ),
                    ),
                  ],
                  AsyncValue(hasValue: true, :final HomeTrips value) =>
                    _sections(value),
                  _ => <Widget>[
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: LoadingView(),
                    ),
                  ],
                },
                // Room so the last section clears the "I'm Going" button.
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.tripWizard),
        isExtended: _fabExtended,
        tooltip: l10n.imGoing,
        icon: const Icon(Icons.directions_walk),
        label: Text(l10n.imGoing),
      ),
    );
  }

  List<Widget> _sections(HomeTrips home) {
    final List<Trip> trips = home.all;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime now = ref.watch(clockProvider)();
    final String areaId = ref.watch(homeAreaProvider);
    final Favorites favorites =
        ref.watch(favoritesProvider).value ?? Favorites.none;
    final Set<TripCategory> recentCategories = <TripCategory>{
      for (final RecentSearch s in ref.watch(recentSearchesProvider))
        ?s.category,
    };
    final List<Trip> forYou = Recommendations.forYou(
      trips,
      now: now,
      savedPlaceIds: favorites.placeIds,
      followedTravelerIds: favorites.travelerIds,
      areaId: areaId,
      recentCategories: recentCategories,
      currentUid: ref.watch(currentUidProvider),
    );
    final HomeSections s = HomeSections.from(
      trips,
      now,
      areaId: areaId,
      newest: home.newest,
      forYou: forYou,
    );
    if (s.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyView(
            icon: Icons.luggage_outlined,
            title: l10n.emptyTrips,
            message: l10n.emptyTripsHint,
          ),
        ),
      ];
    }
    return <Widget>[
      if (trips.any((Trip t) => t.isSample))
        const SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(child: SampleDataBanner()),
        ),
      _TripRow(
        title: l10n.sectionForYou,
        subtitle: l10n.sectionForYouHint,
        trips: s.forYou,
      ),
      _TripRow(
        title: l10n.sectionNearYou,
        trips: s.nearYou,
        seeAll: AppRoutes.tripsWith(<String, String>{
          'area': areaId,
          'sort': 'nearest',
        }),
      ),
      _TripRow(
        title: l10n.sectionToday,
        trips: s.today,
        seeAll: AppRoutes.tripsWith(<String, String>{'day': 'today'}),
      ),
      SliverToBoxAdapter(
        child: _PopularDestinations(places: s.popularDestinations),
      ),
      // International travelers: hidden while the feature flag is off
      // (SPEC 20, AppConfig.internationalTripsEnabled).
      _TripRow(
        title: l10n.sectionRecent,
        trips: s.recent,
        seeAll: AppRoutes.tripsWith(<String, String>{'sort': 'newest'}),
      ),
    ];
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String areaId = ref.watch(homeAreaProvider);
    final PublicProfile? me = ref.watch(myProfileProvider).value;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const BilmarraLogo(size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  button: true,
                  label: l10n.homeAreaChangeLabel(l10n.areaName(areaId)),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _chooseArea(context, ref, areaId),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.homeCurrentCity,
                          style: theme.textTheme.labelSmall,
                        ),
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.location_on,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                l10n.areaName(areaId),
                                style: theme.textTheme.titleSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const NotificationBell(),
              Semantics(
                button: true,
                label: l10n.navProfile,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.go(AppRoutes.profile),
                  // 48 x 48 tap area around the 36 avatar.
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: me == null
                          ? CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              child: Icon(
                                Icons.person,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            )
                          : ProfileAvatar(
                              name: me.displayName,
                              photoPath: me.photoPath,
                              radius: 18,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            l10n.homeWelcome,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          // Opens the search screen (suggestions + recent searches).
          Semantics(
            button: true,
            label: l10n.homeSearchHint,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.push(AppRoutes.search),
              child: IgnorePointer(
                child: TextField(
                  readOnly: true,
                  decoration: InputDecoration(
                    hintText: l10n.homeSearchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseArea(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final QatarArea? picked = await showModalBottomSheet<QatarArea>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 4),
                child: Text(
                  l10n.homeAreaTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 8),
                child: Text(
                  l10n.homeAreaHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              RadioGroup<String>(
                groupValue: current,
                onChanged: (String? id) =>
                    Navigator.of(context).pop(QatarArea.fromId(id)),
                child: Column(
                  children: <Widget>[
                    for (final QatarArea a in QatarArea.values)
                      RadioListTile<String>(
                        value: a.id,
                        title: Text(l10n.area(a)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      await ref.read(homeAreaProvider.notifier).choose(picked);
    }
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // Read here: with the context of the itemBuilder the names kept the old
    // colour after a theme change (see home_screen_test.dart, BLM-T-0105).
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionTitle(title: l10n.homeCategories),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(96),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            itemCount: TripCategoryValues.visible.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int i) {
              final TripCategory category = TripCategoryValues.visible[i];
              return SizedBox(
                width: 80,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.go(
                    AppRoutes.tripsFiltered(category: category.name),
                  ),
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(category.icon, color: scheme.primary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        category.label(l10n),
                        style: theme.textTheme.labelSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow({
    required this.title,
    required this.trips,
    this.subtitle,
    this.seeAll,
  });

  final String title;
  final String? subtitle;
  final List<Trip> trips;

  /// Trips tab link for "See all". Null: plain Trips tab.
  final String? seeAll;

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionTitle(
            title: title,
            action: TextButton(
              onPressed: () => context.go(seeAll ?? AppRoutes.trips),
              child: Text(l10n.seeAll),
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          SizedBox(
            // Grows with the user's text size setting.
            height: MediaQuery.textScalerOf(context).scale(TripCard.rowHeight),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              itemCount: trips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int i) => TripCard(
                trip: trips[i],
                width: 290,
                onTap: () => context.push(AppRoutes.tripDetails(trips[i].id)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularDestinations extends StatelessWidget {
  const _PopularDestinations({required this.places});

  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) return const SizedBox.shrink();
    final Locale locale = Localizations.localeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionTitle(title: AppLocalizations.of(context).sectionPopular),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final Place p in places.take(6))
                ActionChip(
                  avatar: Icon(p.category.icon, size: 18),
                  label: Text(p.name.resolve(locale)),
                  onPressed: () => context.go(
                    AppRoutes.tripsFiltered(query: p.name.resolve(locale)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 8, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
