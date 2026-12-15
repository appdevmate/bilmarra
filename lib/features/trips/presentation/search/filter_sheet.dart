import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/utils/digits.dart';
import '../../../profile/domain/qatar_area.dart';
import '../../../profile/presentation/widgets/profile_widgets.dart';
import '../../domain/trip_enums.dart';
import '../../domain/trip_query.dart';
import '../trip_labels.dart';
import 'search_labels.dart';

/// Opens the filters and returns the new query, or null when cancelled.
Future<TripQuery?> showTripFilterSheet(BuildContext context, TripQuery query) =>
    showModalBottomSheet<TripQuery>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => TripFilterSheet(initial: query),
    );

/// Filters for search results (SPEC 9): category, start area, day, time
/// of day, traveler rating, verified only, fee range, accepting only.
class TripFilterSheet extends StatefulWidget {
  const TripFilterSheet({required this.initial, super.key});

  final TripQuery initial;

  /// Same range as the trip wizard fee (information only, QAR).
  static const int maxFee = 1000;

  @override
  State<TripFilterSheet> createState() => _TripFilterSheetState();
}

class _TripFilterSheetState extends State<TripFilterSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late TripQuery _q = widget.initial;
  late final TextEditingController _feeMin = TextEditingController(
    text: widget.initial.feeMin?.toString() ?? '',
  );
  late final TextEditingController _feeMax = TextEditingController(
    text: widget.initial.feeMax?.toString() ?? '',
  );

  @override
  void dispose() {
    _feeMin.dispose();
    _feeMax.dispose();
    super.dispose();
  }

  int? _parse(String raw) => int.tryParse(normalizeDigits(raw.trim()));

  String? _validateFee(String? raw, AppLocalizations l10n) {
    final String v = (raw ?? '').trim();
    if (v.isEmpty) return null;
    final int? n = _parse(v);
    if (n == null || n < 0 || n > TripFilterSheet.maxFee) {
      return l10n.filterFeeInvalid(TripFilterSheet.maxFee);
    }
    return null;
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    final int? min = _parse(_feeMin.text);
    final int? max = _parse(_feeMax.text);
    Navigator.of(context)
        .pop(_q.copyWith(feeMin: () => min, feeMax: () => max));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    Widget title(String s) => Padding(
      padding: const EdgeInsetsDirectional.only(top: 20, bottom: 8),
      child: Semantics(header: true, child: Text(s, style: text.titleSmall)),
    );

    return Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(l10n.filterTitle, style: text.titleLarge),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _q = _q.withoutFilters();
                      _feeMin.clear();
                      _feeMax.clear();
                    }),
                    child: Text(l10n.filterReset),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 24),
                children: <Widget>[
                  title(l10n.filterCategory),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final TripCategory c in TripCategoryValues.visible)
                        FilterChip(
                          avatar: Icon(c.icon, size: 18),
                          label: Text(c.label(l10n)),
                          selected: _q.category == c,
                          onSelected: (bool on) => setState(
                            () =>
                                _q = _q.copyWith(category: () => on ? c : null),
                          ),
                        ),
                    ],
                  ),
                  title(l10n.filterStartArea),
                  DropdownButtonFormField<String?>(
                    initialValue: _q.areaId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.trip_origin),
                      labelText: l10n.filterStartArea,
                    ),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(
                        child: Text(l10n.filterAnyArea),
                      ),
                      for (final QatarArea a in QatarArea.values)
                        DropdownMenuItem<String?>(
                          value: a.id,
                          child: Text(l10n.area(a)),
                        ),
                    ],
                    onChanged: (String? id) =>
                        setState(() => _q = _q.copyWith(areaId: () => id)),
                  ),
                  title(l10n.filterDay),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final DayFilter d in DayFilter.values)
                        ChoiceChip(
                          label: Text(d.label(l10n)),
                          selected: _q.day == d,
                          onSelected: (_) =>
                              setState(() => _q = _q.copyWith(day: d)),
                        ),
                    ],
                  ),
                  title(l10n.filterTimeOfDay),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final TimeOfDayFilter t in TimeOfDayFilter.values)
                        ChoiceChip(
                          label: Text(t.label(l10n)),
                          selected: _q.timeOfDay == t,
                          onSelected: (_) =>
                              setState(() => _q = _q.copyWith(timeOfDay: t)),
                        ),
                    ],
                  ),
                  title(l10n.filterRating),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final int? r in const <int?>[null, 3, 4])
                        ChoiceChip(
                          label: Text(
                            r == null
                                ? l10n.filterAny
                                : l10n.filterRatingAtLeast(r),
                          ),
                          selected: _q.minRating == r,
                          onSelected: (_) => setState(
                            () => _q = _q.copyWith(minRating: () => r),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.filterVerifiedOnly),
                    secondary: const Icon(Icons.verified_outlined),
                    value: _q.verifiedOnly,
                    onChanged: (bool v) =>
                        setState(() => _q = _q.copyWith(verifiedOnly: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.filterAcceptingOnly),
                    secondary: const Icon(Icons.check_circle_outline),
                    value: _q.acceptingOnly,
                    onChanged: (bool v) =>
                        setState(() => _q = _q.copyWith(acceptingOnly: v)),
                  ),
                  title(l10n.filterFee),
                  Text(l10n.filterFeeHint, style: text.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _feeMin,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.filterFeeMin,
                          ),
                          validator: (String? v) => _validateFee(v, l10n),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _feeMax,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.filterFeeMax,
                          ),
                          validator: (String? v) {
                            final String? basic = _validateFee(v, l10n);
                            if (basic != null) return basic;
                            final int? min = _parse(_feeMin.text);
                            final int? max = _parse(v ?? '');
                            if (min != null && max != null && max < min) {
                              return l10n.filterFeeOrder;
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _apply,
                    child: Text(l10n.filterApply),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
