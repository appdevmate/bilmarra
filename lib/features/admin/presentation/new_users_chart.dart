import 'dart:math' as math;

import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/admin_data.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';

String numberText(BuildContext context, int value) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
        .format(value);

/// A round top for the axis, so the middle line is a whole number too.
int axisTop(int highest) {
  if (highest <= 2) return 2;
  final int size = math.pow(10, highest.toString().length - 1).toInt();
  for (final double step in <double>[1, 2, 4, 6, 8, 10]) {
    final int top = (step * size).toInt();
    if (top >= highest && top.isEven) return top;
  }
  return size * 10;
}

/// The day of a bar, or its first and last day.
String periodText(BuildContext context, AdminData p, {required bool weekly}) {
  final String from = context.day(p.time('from'));
  if (!weekly) return from;
  return context.l.dateRange(
    from,
    context.day(p.time('to')?.subtract(const Duration(days: 1))),
  );
}

/// New users over time: one bar per day or week, or the same as a table.
class NewUsersCard extends StatefulWidget {
  const NewUsersCard({required this.points, required this.weekly, super.key});

  /// {from, to, count}, oldest first.
  final List<AdminData> points;
  final bool weekly;

  @override
  State<NewUsersCard> createState() => _NewUsersCardState();
}

class _NewUsersCardState extends State<NewUsersCard> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final int total = widget.points.fold(
      0,
      (int sum, AdminData p) => sum + p.count('count'),
    );
    return AdminSection(
      title: widget.weekly ? l.newUsersWeekly : l.newUsersDaily,
      help: l.newUsersTotal(total),
      children: <Widget>[
        if (_table)
          Column(
            children: <Widget>[
              for (final AdminData p in widget.points.reversed)
                InfoRow(
                  periodText(context, p, weekly: widget.weekly),
                  numberText(context, p.count('count')),
                ),
            ],
          )
        else
          _Bars(widget.points, weekly: widget.weekly),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() => _table = !_table),
          icon: Icon(_table ? Icons.bar_chart : Icons.table_rows_outlined),
          label: Text(_table ? l.showChart : l.showTable),
        ),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars(this.points, {required this.weekly});

  final List<AdminData> points;
  final bool weekly;

  static const double _height = 180;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle? axis = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final int top = axisTop(
      points.fold(0, (int m, AdminData p) => math.max(m, p.count('count'))),
    );
    Widget line(int value) => Row(
      children: <Widget>[
        SizedBox(
          width: 40,
          child: Text(numberText(context, value), style: axis),
        ),
        Expanded(child: Divider(height: 1, color: colors.outlineVariant)),
      ],
    );
    return Column(
      children: <Widget>[
        SizedBox(
          height: _height + 20,
          child: Stack(
            children: <Widget>[
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[line(top), line(top ~/ 2), line(0)],
              ),
              PositionedDirectional(
                start: 40,
                end: 0,
                top: 10,
                bottom: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final AdminData p in points)
                      Expanded(
                        // The whole column answers the mouse, not only the bar.
                        child: Tooltip(
                          message: context.l.chartPoint(
                            periodText(context, p, weekly: weekly),
                            p.count('count'),
                          ),
                          child: ColoredBox(
                            color: Colors.transparent,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 24),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 1,
                                ),
                                height: _height * p.count('count') / top,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (points.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 40, top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                for (final AdminData p in <AdminData>[
                  points.first,
                  points[points.length ~/ 2],
                  points.last,
                ])
                  Text(
                    DateFormat.MMMd(locale)
                        .format(p.time('from') ?? DateTime(2026)),
                    style: axis,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
