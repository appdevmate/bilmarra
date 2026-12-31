import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/user_text.dart';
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
    this.dates,
    super.key,
  });

  final AdminListKind kind;

  /// From the address. For requests of one person: customerId or travelerId.
  final String? status;
  final String? userId;
  final DateTimeRange? dates;

  @override
  ConsumerState<AdminListPage> createState() => _AdminListPageState();
}

/// The filters live in the address, so the Back button of the browser and a
/// reload bring the same list.
class _AdminListPageState extends ConsumerState<AdminListPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(adminSearchProvider) ?? '';
  }

  AdminListKind get _kind => widget.kind;
  bool get _onePerson => widget.userId != null && _kind.byPerson;

  /// An unknown status in the address is ignored.
  String? get _status {
    final String? given = widget.status;
    if (_onePerson) {
      if (_kind != AdminListKind.requests) return null;
      return given == 'travelerId' ? given : 'customerId';
    }
    if (given == AdminRoutes.allStatuses) return null;
    return _kind.statuses.contains(given) ? given : _kind.firstStatus;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _filter({String? status, DateTimeRange? dates}) => context.go(
    AdminRoutes.list(
      _kind,
      status: status ?? (_kind.firstStatus == null ? null : 'all'),
      userId: widget.userId,
      dates: dates,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    // The menu clears the search while this page stays open.
    ref.listen(
      adminSearchProvider,
      (_, String? text) => _search.text = text ?? '',
    );
    final String? searched = _kind == AdminListKind.users
        ? ref.watch(adminSearchProvider)
        : null;
    final DateTimeRange? dates = _kind == AdminListKind.users
        ? null
        : widget.dates;
    final AdminQuery query = (
      kind: _kind,
      status: searched == null ? _status : null,
      userId: _onePerson ? widget.userId : null,
      from: dates == null ? null : QatarTime.startOf(dates.start),
      // The last day is included.
      to: dates == null ? null : QatarTime.startOf(dates.end, plusDays: 1),
      search: searched,
    );
    final AsyncValue<AdminListState> value = ref.watch(
      adminListProvider(query),
    );
    return AdminPage<AdminListState>(
      title: _kind.label(l),
      value: value,
      onRefresh: () => ref.invalidate(adminListProvider(query)),
      header: <Widget>[
        if (_kind == AdminListKind.signals) Text(l.signalsHelp),
        if (_kind == AdminListKind.users) _searchField(l, searched),
        if (searched == null) _filters(context, l, value.value),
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
                  AdminRow(kind: _kind, row: row, names: list.names),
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
    ref.read(adminSearchProvider.notifier).set(text.isEmpty ? null : text);
  }

  Widget _searchField(AdminLocalizations l, String? searched) => TextField(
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
          if (searched != null)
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
    final DateTimeRange? dates = widget.dates;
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
                UserText.isolate(
                  list?.names[widget.userId] as String? ?? widget.userId!,
                ),
              ),
            ),
            deleteButtonTooltipMessage: l.removeFilter,
            onDeleted: () => context.go(AdminRoutes.list(_kind)),
          )
        else if (_kind == AdminListKind.users)
          FilterChip(
            label: Text(l.onlySuspended),
            selected: _status != null,
            onSelected: (bool on) => _filter(status: on ? 'suspended' : null),
          )
        else if (_kind.statuses.isNotEmpty)
          DropdownMenu<String?>(
            key: const ValueKey<String>('status'),
            initialSelection: _status,
            requestFocusOnTap: false,
            label: Text(l.statusLabel),
            dropdownMenuEntries: <DropdownMenuEntry<String?>>[
              DropdownMenuEntry<String?>(value: null, label: l.allStatuses),
              for (final String s in _kind.statuses)
                DropdownMenuEntry<String?>(
                  value: s,
                  label: _kind == AdminListKind.trips
                      ? l.tripStatusName(s)
                      : l.statusName(s),
                ),
            ],
            onSelected: (String? s) => _filter(status: s, dates: dates),
          ),
        if (_onePerson && _kind == AdminListKind.requests)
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
                _filter(status: s.first, dates: dates),
          ),
        if (_kind != AdminListKind.users)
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
            onDeleted: dates == null ? null : () => _filter(status: _status),
            onPressed: () async {
              final DateTime now = QatarTime.today();
              final DateTimeRange? picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2026),
                lastDate: now,
                currentDate: now,
                initialDateRange: dates,
              );
              if (picked != null && mounted) {
                _filter(status: _status, dates: picked);
              }
            },
          ),
      ],
    );
  }
}
