import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../requests/domain/request_form.dart' show RequestValidator;
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/place.dart';
import '../../trips/domain/trip_enums.dart';
import '../application/orders_providers.dart';
import '../data/orders_repository.dart';
import '../domain/order.dart';
import 'order_labels.dart';
import 'order_widgets.dart';

/// Suggest or change the meeting point (SPEC 19): a public place from the
/// list, or (only the customer of a "deliver to me" order, after the item
/// is bought) a typed address. No GPS and no live location.
class MeetingPointScreen extends StatelessWidget {
  const MeetingPointScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context) => OrderStepScreen(
    orderId: orderId,
    title: AppLocalizations.of(context).orderMeetingTitle,
    isOpen: (_, OrderOptions can) => can.canSetMeeting,
    builder: (Order o, RequestRole role, OrderOptions can) =>
        _MeetingForm(order: o, role: role, canTypeAddress: can.canTypeAddress),
  );
}

class _MeetingForm extends ConsumerStatefulWidget {
  const _MeetingForm({
    required this.order,
    required this.role,
    required this.canTypeAddress,
  });

  final Order order;
  final RequestRole role;
  final bool canTypeAddress;

  @override
  ConsumerState<_MeetingForm> createState() => _MeetingFormState();
}

class _MeetingFormState extends ConsumerState<_MeetingForm> {
  /// The most places listed at once; the search finds the others.
  static const int _maxShown = 8;

  final TextEditingController _search = TextEditingController();
  late final TextEditingController _address;
  late final TextEditingController _note;
  late bool _typed;
  String? _placeId;
  DateTime? _meetAt;
  bool _busy = false;
  bool _showErrors = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final MeetingPoint? m = widget.order.meetingPoint;
    _address = TextEditingController(text: m?.address);
    _note = TextEditingController(text: m?.note);
    _typed = widget.canTypeAddress && (m == null || m.address != null);
    _placeId = m?.placeId;
    _meetAt = m?.meetAt;
  }

  @override
  void dispose() {
    _search.dispose();
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _useAddress => _typed && widget.canTypeAddress;

  String? _addressError(AppLocalizations l10n) {
    final String a = _address.text.trim();
    if (a.length < OrderRules.addressMin || a.length > OrderRules.addressMax) {
      return l10n.orderAddressLength(
        OrderRules.addressMin,
        OrderRules.addressMax,
      );
    }
    return RequestValidator.hasContactOrLink(a)
        ? l10n.requestErrorContact
        : null;
  }

  String? _noteError(AppLocalizations l10n) =>
      RequestValidator.hasContactOrLink(_note.text)
      ? l10n.requestErrorContact
      : null;

  bool get _timePassed =>
      _meetAt != null && _meetAt!.isBefore(ref.read(clockProvider)());

  Future<void> _pickTime() async {
    final DateTime now = ref.read(clockProvider)();
    final DateTime base = _meetAt == null || _meetAt!.isBefore(now)
        ? now.add(const Duration(hours: 1))
        : _meetAt!;
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(now.year, now.month, now.day),
      // One day less than the backend limit, so any hour of it is fine.
      lastDate: now.add(const Duration(days: OrderRules.meetAtMaxDays - 1)),
    );
    if (d == null || !mounted) return;
    final TimeOfDay? t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (t == null || !mounted) return;
    setState(
      () => _meetAt = DateTime(d.year, d.month, d.day, t.hour, t.minute),
    );
  }

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _showErrors = true;
      _error = null;
    });
    final bool bad =
        (_useAddress ? _addressError(l10n) != null : _placeId == null) ||
        _noteError(l10n) != null ||
        _timePassed;
    if (bad) {
      setState(() => _error = l10n.requestFixErrors);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(orderActionsProvider)
          .setMeetingPoint(
            widget.order,
            MeetingDraft(
              placeId: _useAddress ? null : _placeId,
              address: _useAddress ? _address.text : null,
              note: _note.text,
              meetAt: _meetAt,
            ),
          );
      if (!mounted) return;
      showOrderMessage(context, l10n.orderMeetingSent);
      backToOrder(context, widget.order.id);
    } on Object catch (e) {
      if (mounted) setState(() => _error = orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool addressLater =
        widget.role == RequestRole.customer &&
        widget.order.deliveryMethod == DeliveryMethod.deliverToCustomer &&
        !widget.canTypeAddress;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(l10n.orderMeetingSafety, style: theme.textTheme.bodyLarge),
        if (addressLater)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8),
            child: Text(
              l10n.orderMeetingAddressLater,
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (widget.canTypeAddress)
          RadioGroup<bool>(
            groupValue: _typed,
            onChanged: (bool? v) => setState(() => _typed = v ?? false),
            child: Column(
              children: <Widget>[
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text(l10n.orderMeetingAddress),
                ),
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text(l10n.orderMeetingPlace),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (_useAddress)
          TextField(
            controller: _address,
            maxLength: OrderRules.addressMax,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.orderMeetingAddressField,
              helperText: l10n.orderMeetingAddressHint,
              helperMaxLines: 3,
              errorText: _showErrors ? _addressError(l10n) : null,
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
          )
        else
          ..._places(context, l10n),
        const SizedBox(height: 16),
        Text(l10n.orderMeetingWhen, style: theme.textTheme.titleSmall),
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(
              _meetAt == null
                  ? l10n.orderMeetingWhen
                  : Formatters.dayTime(context, _meetAt!),
            ),
            onTap: _pickTime,
            trailing: _meetAt == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: l10n.orderMeetingClearTime,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _meetAt = null),
                  ),
          ),
        ),
        if (_showErrors && _timePassed) InlineError(l10n.orderMeetingPast),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          maxLength: OrderRules.meetingNoteMax,
          decoration: InputDecoration(
            labelText: l10n.orderMeetingNote,
            hintText: l10n.orderMeetingNoteHint,
            errorText: _showErrors ? _noteError(l10n) : null,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
        ),
        InlineError(_error),
        const SizedBox(height: 16),
        BusyButton(
          label: l10n.orderMeetingSuggest,
          busy: _busy,
          onPressed: _send,
        ),
      ],
    );
  }

  List<Widget> _places(BuildContext context, AppLocalizations l10n) {
    final Locale locale = Localizations.localeOf(context);
    return switch (ref.watch(placesProvider)) {
      AsyncData(value: final List<Place> all) => <Widget>[
        if (all.any((Place p) => p.isSample)) ...<Widget>[
          const SampleDataBanner(),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _search,
          decoration: InputDecoration(
            labelText: l10n.orderMeetingSearch,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        RadioGroup<String>(
          groupValue: _placeId,
          onChanged: (String? v) => setState(() => _placeId = v),
          child: Column(
            children: <Widget>[
              for (final Place p in _matches(all))
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: p.id,
                  title: Text(p.name.resolve(locale)),
                  subtitle: Text(p.area.resolve(locale)),
                ),
            ],
          ),
        ),
        if (_matches(all).isEmpty) Text(l10n.orderMeetingNoPlace),
        if (_showErrors && _placeId == null)
          InlineError(l10n.orderMeetingChoose),
      ],
      AsyncError() => <Widget>[
        ErrorView(onRetry: () => ref.invalidate(placesProvider)),
      ],
      _ => const <Widget>[LoadingView()],
    };
  }

  /// The chosen place first, then the places that match the search (both
  /// languages).
  List<Place> _matches(List<Place> all) {
    final String q = _search.text.trim().toLowerCase();
    bool found(Place p) =>
        q.isEmpty ||
        p.name.en.toLowerCase().contains(q) ||
        p.name.ar.contains(q) ||
        p.area.en.toLowerCase().contains(q) ||
        p.area.ar.contains(q);
    return <Place>[
      ...all.where((Place p) => p.id == _placeId),
      ...all.where((Place p) => p.id != _placeId && found(p)).take(_maxShown),
    ];
  }
}
