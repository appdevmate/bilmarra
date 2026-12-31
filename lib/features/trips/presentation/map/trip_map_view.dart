import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../application/trips_providers.dart';
import '../../domain/map_point.dart';
import '../../domain/place.dart';
import '../../domain/trip.dart';
import '../widgets/trip_card.dart';
import 'pin_groups.dart';

/// Simple built-in map of Qatar (owner decision D2, Phase 3). No external
/// map service, no API key, no cost. Pins are PUBLIC PLACES (malls, shops)
/// with their number of trips, never a person's location (SPEC 19).
/// Real Google Maps can replace this once the owner approves a key.
class TripMapView extends ConsumerStatefulWidget {
  const TripMapView({
    required this.trips,
    this.showSampleBanner = false,
    this.more,
    this.onlyFirst = false,
    super.key,
  });

  final List<Trip> trips;
  final bool showSampleBanner;

  /// "Load more", when later pages can have trips for this search.
  final Widget? more;

  /// The search looked at the first trips only (other sorts).
  final bool onlyFirst;

  @override
  ConsumerState<TripMapView> createState() => _TripMapViewState();
}

class _PlacePin {
  _PlacePin(this.place);

  final Place place;
  final List<Trip> trips = <Trip>[];
}

class _TripMapViewState extends ConsumerState<TripMapView> {
  static const double _maxScale = 8;
  final TransformationController _transform = TransformationController();

  /// The places whose trips the panel shows: one place, or a group of
  /// overlapping places at the highest zoom.
  Set<String> _selectedIds = <String>{};

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  List<_PlacePin> _pins() {
    final Map<String, _PlacePin> byId = <String, _PlacePin>{};
    for (final Trip t in widget.trips) {
      if (t.destination.point == null) continue;
      byId
          .putIfAbsent(t.destination.id, () => _PlacePin(t.destination))
          .trips
          .add(t);
    }
    return byId.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final List<_PlacePin> pins = _pins();
    final List<_PlacePin> selected = pins
        .where((_PlacePin p) => _selectedIds.contains(p.place.id))
        .toList();
    final String homeArea = ref.watch(homeAreaProvider);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) => Column(
        children: <Widget>[
          // Notes take at most a quarter of this view (they scroll with
          // large text).
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: outer.maxHeight * 0.25),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
              child: Column(
                children: <Widget>[
                  if (widget.showSampleBanner) const SampleDataBanner(),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.info_outline, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.mapSimpleNote,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  // The map is not complete: later pages have more trips.
                  if (widget.more != null && pins.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    widget.more!,
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: pins.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyView(
                        icon: Icons.map_outlined,
                        title: widget.more == null && !widget.onlyFirst
                            ? l10n.mapNoPlaces
                            : l10n.searchNoneYet,
                        message: widget.more != null
                            ? l10n.searchNoneYetHint
                            : widget.onlyFirst
                            ? l10n.searchNoneYetSortHint
                            : null,
                        action: widget.more,
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final _Projection proj = _Projection.fit(<MapPoint>[
                        for (final _PlacePin p in pins) p.place.point!,
                      ], box.biggest);
                      return ClipRect(
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: InteractiveViewer(
                                transformationController: _transform,
                                maxScale: _maxScale,
                                child: CustomPaint(
                                  size: box.biggest,
                                  painter: _QatarPainter(
                                    projection: proj,
                                    scheme: Theme.of(context).colorScheme,
                                    homeArea: AreaCentres.byId[homeArea],
                                  ),
                                ),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _transform,
                              builder: (BuildContext context, _) {
                                final List<Offset> at = <Offset>[
                                  for (final _PlacePin p in pins)
                                    MatrixUtils.transformPoint(
                                      _transform.value,
                                      proj.offset(p.place.point!),
                                    ),
                                ];
                                // BLM-T-0046: pins that would overlap
                                // become one numbered group.
                                final List<List<int>> groups =
                                    groupOverlappingPins(at);
                                return Stack(
                                  textDirection: TextDirection.ltr,
                                  children: <Widget>[
                                    for (final List<int> g in groups)
                                      g.length == 1
                                          ? _pinWidget(
                                              context,
                                              pins[g.first],
                                              at[g.first],
                                              selected: _selectedIds.contains(
                                                pins[g.first].place.id,
                                              ),
                                              locale: locale,
                                            )
                                          : _groupWidget(context, <_PlacePin>[
                                              for (final int i in g) pins[i],
                                            ], groupCentre(at, g)),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          // At most half of this view, so the map always keeps some room;
          // with large text the panel scrolls.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: outer.maxHeight * 0.5),
            child: _SelectedPanel(
              pins: selected,
              cardsHeight: outer.maxHeight * 0.35,
              onClose: () => setState(() => _selectedIds = <String>{}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pinWidget(
    BuildContext context,
    _PlacePin p,
    Offset at, {
    required bool selected,
    required Locale locale,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    const double size = 40;
    // Tap area: 48 x 48 (accessibility minimum), the pin drawn at 40.
    const double tap = 48;
    // A map is not mirrored in RTL: pins use physical left/top.
    return Positioned(
      left: at.dx - tap / 2,
      top: at.dy - size - (tap - size) / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: l10n.mapPinLabel(p.place.name.resolve(locale), p.trips.length),
        excludeSemantics: true,
        child: Tooltip(
          message: p.place.name.resolve(locale),
          child: InkResponse(
            radius: tap / 2,
            onTap: () => setState(() => _selectedIds = <String>{p.place.id}),
            child: SizedBox(
              width: tap,
              height: tap,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Icon(
                    Icons.location_on,
                    size: size,
                    color: selected ? scheme.tertiary : scheme.primary,
                  ),
                  Positioned(
                    top: 7,
                    child: Text(
                      '${p.trips.length}',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        color: selected ? scheme.onTertiary : scheme.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Several places too close to tell apart. Tap: zoom in on them; at the
  /// highest zoom, show all their trips together.
  Widget _groupWidget(BuildContext context, List<_PlacePin> group, Offset at) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int count = group.fold<int>(
      0,
      (int sum, _PlacePin p) => sum + p.trips.length,
    );
    final bool selected = group.every(
      (_PlacePin p) => _selectedIds.contains(p.place.id),
    );
    const double tap = 48;
    return Positioned(
      left: at.dx - tap / 2,
      top: at.dy - tap / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${l10n.mapGroupTrips(count)}. ${l10n.mapGroupHint}',
        excludeSemantics: true,
        child: InkResponse(
          radius: tap / 2,
          onTap: () => _openGroup(group, at),
          child: Container(
            width: tap,
            height: tap,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? scheme.tertiary : scheme.primary,
              border: Border.all(color: scheme.onPrimary, width: 2),
            ),
            child: Text(
              '$count',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: selected ? scheme.onTertiary : scheme.onPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openGroup(List<_PlacePin> group, Offset at) {
    final double scale = _transform.value.getMaxScaleOnAxis();
    final double next = math.min(scale * 2.5, _maxScale);
    if (next > scale * 1.01) {
      // Zoom in around the group, keeping it under the finger.
      final Matrix4 zoom = Matrix4.identity()
        ..translateByDouble(at.dx, at.dy, 0, 1)
        ..scaleByDouble(next / scale, next / scale, 1, 1)
        ..translateByDouble(-at.dx, -at.dy, 0, 1);
      _transform.value = zoom.multiplied(_transform.value);
      return;
    }
    setState(
      () =>
          _selectedIds = <String>{for (final _PlacePin p in group) p.place.id},
    );
  }
}

class _SelectedPanel extends StatelessWidget {
  const _SelectedPanel({
    required this.pins,
    required this.cardsHeight,
    required this.onClose,
  });

  /// One place, or a group of places too close together to tell apart.
  final List<_PlacePin> pins;

  /// Most height for the row of cards.
  final double cardsHeight;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final double cardWidth = math.min(
      300,
      MediaQuery.sizeOf(context).width - 48,
    );
    if (pins.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.mapTapPin,
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      );
    }
    final List<Trip> trips = <Trip>[for (final _PlacePin p in pins) ...p.trips];
    return Material(
      elevation: 3,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ListTile(
                title: Text(
                  pins.length == 1
                      ? pins.first.place.name.resolve(locale)
                      : pins
                            .map((_PlacePin p) => p.place.name.resolve(locale))
                            .join(' · '),
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(l10n.mapTripsCount(trips.length)),
                trailing: IconButton(
                  tooltip: l10n.close,
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
              ),
              SizedBox(
                // Large text makes cards taller; a card taller than this
                // scrolls inside its own space.
                height: math.min(
                  MediaQuery.textScalerOf(context).scale(TripCard.rowHeight),
                  cardsHeight,
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
                  itemCount: trips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (BuildContext context, int i) =>
                      SingleChildScrollView(
                        primary: false,
                        child: TripCard(
                          trip: trips[i],
                          width: cardWidth,
                          onTap: () =>
                              context.push(AppRoutes.tripDetails(trips[i].id)),
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Equirectangular projection that fits a set of points into a box.
class _Projection {
  _Projection(this._centre, this._scale, this._size);

  @override
  bool operator ==(Object other) =>
      other is _Projection &&
      other._centre.lat == _centre.lat &&
      other._centre.lng == _centre.lng &&
      other._scale == _scale &&
      other._size == _size;

  @override
  int get hashCode => Object.hash(_centre.lat, _centre.lng, _scale, _size);

  factory _Projection.fit(List<MapPoint> points, Size size) {
    final double minLat = points.map((MapPoint p) => p.lat).reduce(math.min);
    final double maxLat = points.map((MapPoint p) => p.lat).reduce(math.max);
    final double minLng = points.map((MapPoint p) => p.lng).reduce(math.min);
    final double maxLng = points.map((MapPoint p) => p.lng).reduce(math.max);
    // Room around the pins, and never closer than about 15 km across.
    const double minSpan = 0.15;
    const double pad = 0.05;
    final double cLat = (minLat + maxLat) / 2;
    final double cLng = (minLng + maxLng) / 2;
    final double spanLat = math.max(maxLat - minLat + 2 * pad, minSpan);
    final double spanLng = math.max(maxLng - minLng + 2 * pad, minSpan);
    final double k = math.cos(cLat * math.pi / 180);
    final double scale = math.min(
      size.width / (spanLng * k),
      size.height / spanLat,
    );
    return _Projection(MapPoint(cLat, cLng), scale, size);
  }

  final MapPoint _centre;
  final double _scale;
  final Size _size;

  Offset offset(MapPoint p) {
    final double k = math.cos(_centre.lat * math.pi / 180);
    return Offset(
      (p.lng - _centre.lng) * k * _scale + _size.width / 2,
      (_centre.lat - p.lat) * _scale + _size.height / 2,
    );
  }
}

/// Qatar's coastline, simplified (lat, lng). Approximate, for orientation.
const List<MapPoint> _qatarOutline = <MapPoint>[
  MapPoint(24.56, 50.81),
  MapPoint(24.48, 51.10),
  MapPoint(24.60, 51.42),
  MapPoint(24.74, 51.59),
  MapPoint(24.98, 51.61),
  MapPoint(25.17, 51.60),
  MapPoint(25.25, 51.62),
  MapPoint(25.29, 51.55),
  MapPoint(25.33, 51.53),
  MapPoint(25.37, 51.56),
  MapPoint(25.43, 51.52),
  MapPoint(25.53, 51.55),
  MapPoint(25.66, 51.52),
  MapPoint(25.83, 51.55),
  MapPoint(25.98, 51.42),
  MapPoint(26.15, 51.27),
  MapPoint(26.10, 51.13),
  MapPoint(25.92, 51.05),
  MapPoint(25.70, 50.99),
  MapPoint(25.52, 50.87),
  MapPoint(25.30, 50.78),
  MapPoint(25.05, 50.80),
  MapPoint(24.80, 50.84),
];

class _QatarPainter extends CustomPainter {
  _QatarPainter({
    required this.projection,
    required this.scheme,
    required this.homeArea,
  });

  final _Projection projection;
  final ColorScheme scheme;

  /// The centre of the user's chosen area (approximate), or null.
  final MapPoint? homeArea;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = scheme.primaryContainer.withValues(alpha: 0.35),
    );
    final Path land = Path()
      ..addPolygon(<Offset>[
        for (final MapPoint p in _qatarOutline) projection.offset(p),
      ], true);
    canvas.drawPath(land, Paint()..color = scheme.surfaceContainerHighest);
    canvas.drawPath(
      land,
      Paint()
        ..color = scheme.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final MapPoint? home = homeArea;
    if (home != null) {
      canvas.drawCircle(
        projection.offset(home),
        10,
        Paint()..color = scheme.secondary.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_QatarPainter old) =>
      old.scheme != scheme ||
      old.homeArea != homeArea ||
      old.projection != projection;
}
