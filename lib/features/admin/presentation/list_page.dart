import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../application/admin_providers.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'list_rows.dart';

/// One list with its filters. Waiting work comes oldest first (server).
class AdminListPage extends ConsumerStatefulWidget {
  const AdminListPage({
    required this.kind,
    this.status,
    this.userId,
    super.key,
  });

  final AdminListKind kind;

  /// From the address. For requests of one person: customerId or travelerId.
  final String? status;
  final String? userId;

  @override
  ConsumerState<AdminListPage> createState() => _AdminListPageState();
}

class _AdminListPageState extends ConsumerState<AdminListPage> {
  final TextEditingController _search = TextEditingController();
  late String? _status = _statusFrom(widget.status);
  DateTimeRange? _dates;

  /// Not in the address: it can be an email or a phone number.
  String? _searched;

  bool get _onePerson => widget.userId != null && widget.kind.byPerson;

  /// An unknown status in the address is ignored.
  String? _statusFrom(String? given) {
    if (_onePerson) {
      if (widget.kind != AdminListKind.requests) return null;
      return given == 'travelerId' ? given : 'customerId';
    }
    return widget.kind.statuses.contains(given)
        ? given
        : widget.kind.firstStatus;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AdminQuery get _query => (
    kind: widget.kind,
    status: _searched == null ? _status : null,
    userId: _onePerson ? widget.userId : null,
    from: _dates?.start.millisecondsSinceEpoch,
    // The last day is included.
    to: _dates == null
        ? null
        : DateTime(
            _dates!.end.year,
            _dates!.end.month,
            _dates!.end.day + 1,
          ).millisecondsSinceEpoch,
    search: _searched,
  );

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final AdminQuery query = _query;
    final AsyncValue<AdminListState> value = ref.watch(
      adminListProvider(query),
    );
    return AdminPage<AdminListState>(
      title: widget.kind.label(l),
      value: value,
      onRefresh: () => ref.invalidate(adminListProvider(query)),
      header: <Widget>[
        if (widget.kind == AdminListKind.users) _searchField(l),
        if (_searched == null) _filters(context, l, value.value),
      ],
      builder: (BuildContext context, AdminListState list) => <Widget>[
        if (list.rows.isEmpty)
          AdminMessage(icon: Icons.inbox_outlined, text: l.empty)
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: <Widget>[
                for (final (int i, AdminData row)
                    in list.rows.indexed) ...<Widget>[
                  if (i > 0) const Divider(height: 1),
                  AdminRow(kind: widget.kind, row: row, names: list.names),
                ],
              ],
            ),
          ),
        if (list.moreFailed) InlineError(l.loadMoreFailed),
        if (list.next != null)
          Center(
            child: ActionButton(
              icon: Icons.expand_more,
              label: l.loadMore,
              busy: list.loadingMore,
              onPressed: () =>
                  ref.read(adminListProvider(query).notifier).loadMore(),
            ),
          ),
      ],
    );
  }

  void _runSearch() {
    final String text = _search.text.trim();
    setState(() => _searched = text.isEmpty ? null : text);
  }

  Widget _searchField(AdminLocalizations l) => TextField(
    controller: _search,
    maxLength: 100,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => _runSearch(),
    decoration: InputDecoration(
      labelText: l.searchLabel,
      counterText: '',
      suffixIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_searched != null)
            IconButton(
              tooltip: l.clearSearch,
              icon: const Icon(Icons.close),
              onPressed: () {
                _search.clear();
                _runSearch();
              },
            ),
          IconButton(
            tooltip: l.search,
            icon: const Icon(Icons.search),
            onPressed: _runSearch,
          ),
        ],
      ),
    ),
  );

  Widget _filters(
    BuildContext context,
    AdminLocalizations l,
    AdminListState? list,
  ) {
    final DateTimeRange? dates = _dates;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (_onePerson)
          InputChip(
            avatar: const Icon(Icons.person_outline),
            label: Text(
              l.onlyPerson(
                list?.names[widget.userId] as String? ?? widget.userId!,
              ),
            ),
            deleteButtonTooltipMessage: l.removeFilter,
            onDeleted: () => context.go(AdminRoutes.list(widget.kind)),
          )
        else if (widget.kind == AdminListKind.users)
          FilterChip(
            label: Text(l.onlySuspended),
            selected: _status != null,
            onSelected: (bool on) =>
                setState(() => _status = on ? 'suspended' : null),
          )
        else if (widget.kind.statuses.isNotEmpty)
          DropdownMenu<String?>(
            key: const ValueKey<String>('status'),
            initialSelection: _status,
            requestFocusOnTap: false,
            label: Text(l.statusLabel),
            dropdownMenuEntries: <DropdownMenuEntry<String?>>[
              DropdownMenuEntry<String?>(value: null, label: l.allStatuses),
              for (final String s in widget.kind.statuses)
                DropdownMenuEntry<String?>(value: s, label: l.statusName(s)),
            ],
            onSelected: (String? s) => setState(() => _status = s),
          ),
        if (_onePerson && widget.kind == AdminListKind.requests)
          SegmentedButton<String>(
            segments: <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'customerId',
                label: Text(l.seeAsCustomer),
              ),
              ButtonSegment<String>(
                value: 'travelerId',
                label: Text(l.seeAsTraveler),
              ),
            ],
            selected: <String>{_status!},
            onSelectionChanged: (Set<String> s) =>
                setState(() => _status = s.first),
          ),
        if (widget.kind != AdminListKind.users)
          InputChip(
            avatar: const Icon(Icons.date_range_outlined),
            label: Text(
              dates == null
                  ? l.dates
                  : l.dateRange(
                      context.day(dates.start),
                      context.day(dates.end),
                    ),
            ),
            deleteButtonTooltipMessage: l.clearDates,
            onDeleted: dates == null
                ? null
                : () => setState(() => _dates = null),
            onPressed: () async {
              final DateTime now = DateTime.now();
              final DateTimeRange? picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2026),
                lastDate: now,
                initialDateRange: dates,
              );
              if (picked != null && mounted) setState(() => _dates = picked);
            },
          ),
      ],
    );
  }
}
