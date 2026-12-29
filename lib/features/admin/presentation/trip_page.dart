import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/formatters.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';
import 'list_rows.dart';

class TripPage extends StatelessWidget {
  const TripPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.trip,
      id: id,
      title: l.tripTitle,
      builder: (BuildContext context, AdminData d) {
        final String status = d.text('status') ?? '';
        final String? by = d.text('cancelledBy');
        final AdminData? traveler = d.child('traveler');
        final Map<String, Object?> names = <String, Object?>{
          ...?d.child('names')?.json,
          if (traveler != null)
            traveler.text('uid') ?? '': traveler.text('displayName'),
        };
        return <Widget>[
          AdminSection(
            title: d.localized('placeName', context.language) ?? l.tripTitle,
            children: <Widget>[
              AdminStatus(status, label: l.tripStatusName(status)),
              const SizedBox(height: 8),
              if (d.flag('isSample')) Text(l.sample),
              if (by != null && by != 'traveler') Text(l.cancelledByUs),
              InfoRow(l.tripDeparture, context.when(d.time('departureAt'))),
              InfoRow(l.tripReturn, context.when(d.time('expectedReturnAt'))),
              InfoRow(l.tripArea, d.localized('startArea', context.language)),
              InfoRow(
                l.tripPlaces,
                l.tripPlacesValue(
                  d.count('acceptedRequests'),
                  d.count('maxRequests'),
                ),
              ),
              InfoRow(
                l.tripMinFee,
                Formatters.qar(context, d.count('minServiceFeeQar')),
              ),
              InfoRow(l.tripNotes, d.text('notes'), byUser: true),
              InfoRow(l.createdLabel, context.when(d.time('createdAt'))),
              PersonTile(label: l.traveler, person: traveler),
            ],
          ),
          AdminSection(
            title: l.tripRequests,
            children: <Widget>[
              if (d.list('requests').isEmpty) Text(l.empty),
              for (final AdminData r in d.list('requests'))
                AdminRow(kind: AdminListKind.requests, row: r, names: names),
            ],
          ),
          if (status == 'published' || status == 'active')
            AdminSection(
              title: l.removeTrip,
              help: l.removeTripHelp,
              children: <Widget>[
                ActionButton(
                  icon: Icons.block,
                  label: l.removeTrip,
                  danger: true,
                  onPressed: () => askAndRun(
                    context,
                    title: l.removeTrip,
                    help: l.removeTripHelp,
                    reasons: AdminRules.removalReasons,
                    danger: true,
                    command: (String? reason, String? note) =>
                        AdminCommand.cancelTrip(id, reason: reason, note: note),
                  ),
                ),
              ],
            ),
        ];
      },
    );
  }
}
