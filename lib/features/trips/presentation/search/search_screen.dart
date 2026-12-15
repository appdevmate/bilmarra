import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../application/trips_providers.dart';
import '../../data/recent_searches_repository.dart';
import '../../domain/place.dart';
import '../../domain/place_search.dart';
import '../../domain/trip_enums.dart';
import '../../domain/trip_query.dart';
import '../trip_labels.dart';

/// Search (screen 8): destination search with place suggestions, recent
/// searches (on this device only) and categories. Results open in the
/// Trips tab (screen 9).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({this.initialText = '', super.key});

  final String initialText;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _open(TripQuery query) {
    ref
        .read(recentSearchesProvider.notifier)
        .add(RecentSearch(text: query.text, category: query.category));
    context.go(AppRoutes.tripsWith(query.toParameters()));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final List<Place> places =
        ref.watch(placesProvider).value ?? const <Place>[];
    final List<RecentSearch> recent = ref.watch(recentSearchesProvider);
    final String text = _text.text;
    final List<Place> suggestions = PlaceSearch.match(
      places,
      text,
    ).take(8).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.homeSearchHint,
            border: InputBorder.none,
            filled: false,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (String q) => _open(TripQuery(text: q.trim())),
        ),
        actions: <Widget>[
          if (text.isNotEmpty)
            IconButton(
              tooltip: l10n.searchClearText,
              icon: const Icon(Icons.close),
              onPressed: () => setState(_text.clear),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.only(bottom: 24),
        children: <Widget>[
          if (text.trim().isNotEmpty) ...<Widget>[
            _Header(l10n.searchPlaces),
            if (suggestions.isEmpty)
              ListTile(
                leading: const Icon(Icons.search_off),
                title: Text(l10n.searchNoPlaces),
                subtitle: Text(l10n.searchNoPlacesHint),
              )
            else
              for (final Place p in suggestions)
                ListTile(
                  leading: Icon(p.category.icon),
                  title: Text(p.name.resolve(locale)),
                  subtitle: Text(
                    '${p.category.label(l10n)} · ${p.area.resolve(locale)}',
                  ),
                  onTap: () => _open(TripQuery(text: p.name.resolve(locale))),
                ),
          ],
          if (recent.isNotEmpty) ...<Widget>[
            _Header(
              l10n.searchRecent,
              action: TextButton(
                onPressed: () =>
                    ref.read(recentSearchesProvider.notifier).clear(),
                child: Text(l10n.searchClearRecent),
              ),
            ),
            for (final RecentSearch r in recent)
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(_recentLabel(l10n, r)),
                onTap: () =>
                    _open(TripQuery(text: r.text, category: r.category)),
                trailing: IconButton(
                  tooltip: l10n.searchRemoveRecent,
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      ref.read(recentSearchesProvider.notifier).remove(r),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              child: Text(
                l10n.searchRecentPrivacy,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          _Header(l10n.homeCategories),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final TripCategory c in TripCategoryValues.visible)
                  ActionChip(
                    avatar: Icon(c.icon, size: 18),
                    label: Text(c.label(l10n)),
                    onPressed: () => _open(TripQuery(category: c)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _recentLabel(AppLocalizations l10n, RecentSearch r) {
    if (r.category == null) return r.text;
    if (r.text.isEmpty) return r.category!.label(l10n);
    return '${r.text} · ${r.category!.label(l10n)}';
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title, {this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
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
