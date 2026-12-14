import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/bilmarra_logo.dart';
import '../../../shared/widgets/state_views.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/place.dart';
import '../../trips/domain/trip.dart';
import '../../trips/presentation/trip_labels.dart';
import '../../trips/presentation/widgets/trip_card.dart';

/// Home screen (SPEC section 7). Phase 1: sample data (MOCK).
/// List/map views, filters and pagination come in Phase 3.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Trip>> trips = ref.watch(tripsProvider);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(tripsProvider.future),
          child: CustomScrollView(
            slivers: <Widget>[
              const SliverToBoxAdapter(child: _HomeHeader()),
              const SliverToBoxAdapter(child: _CategoryStrip()),
              ...switch (trips) {
                AsyncData(:final List<Trip> value) => _sections(
                  context,
                  HomeSections.from(value, ref.watch(clockProvider)()),
                ),
                AsyncError() => <Widget>[
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorView(
                      onRetry: () => ref.invalidate(tripsProvider),
                    ),
                  ),
                ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.tripWizard),
        icon: const Icon(Icons.directions_walk),
        label: Text(AppLocalizations.of(context).imGoing),
      ),
    );
  }

  List<Widget> _sections(BuildContext context, HomeSections s) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (s.recent.isEmpty) {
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
      if (AppConfig.useSampleData)
        const SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(child: SampleDataBanner()),
        ),
      _TripRow(title: l10n.sectionNearYou, trips: s.nearYou),
      _TripRow(title: l10n.sectionToday, trips: s.today),
      SliverToBoxAdapter(
        child: _PopularDestinations(places: s.popularDestinations),
      ),
      if (AppConfig.internationalTripsEnabled)
        _TripRow(title: l10n.sectionInternational, trips: s.international)
      else
        SliverToBoxAdapter(child: _InternationalNotice()),
      _TripRow(title: l10n.sectionRecent, trips: s.recent),
    ];
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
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
                        Text(l10n.cityDoha, style: theme.textTheme.titleSmall),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.homeNotifications,
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(l10n.comingSoon))),
                icon: const Icon(Icons.notifications_none),
              ),
              Semantics(
                button: true,
                label: l10n.navProfile,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.go(AppRoutes.profile),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person,
                      color: theme.colorScheme.onPrimaryContainer,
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
          TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.homeSearchHint,
              prefixIcon: const Icon(Icons.search),
            ),
            onSubmitted: (String q) =>
                context.go(AppRoutes.tripsFiltered(query: q)),
          ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionTitle(title: l10n.homeCategories),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            itemCount: TripCategoryValues.visible.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int i) {
              final category = TripCategoryValues.visible[i];
              final ColorScheme scheme = Theme.of(context).colorScheme;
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
                        style: Theme.of(context).textTheme.labelSmall,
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
  const _TripRow({required this.title, required this.trips});

  static const double _cardRowHeight = 264;

  final String title;
  final List<Trip> trips;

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
              onPressed: () => context.go(AppRoutes.trips),
              child: Text(l10n.seeAll),
            ),
          ),
          SizedBox(
            // Grows with the user's text size setting.
            height: MediaQuery.textScalerOf(context).scale(_cardRowHeight),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              itemCount: trips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int i) => TripCard(
                trip: trips[i],
                width: 290,
                onTap: () => _showDetailsLater(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _showDetailsLater(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).tripDetailsLater)),
    );
}

class _PopularDestinations extends StatelessWidget {
  const _PopularDestinations({required this.places});

  final List<Place> places;

  @override
  Widget build(BuildContext context) {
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

class _InternationalNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SectionTitle(title: l10n.sectionInternational),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.public_off_outlined),
              title: Text(l10n.internationalOffNotice),
            ),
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
