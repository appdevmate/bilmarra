import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/domain/auth_user.dart';
import '../../notifications/presentation/app_notifications.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/data/photo_processor.dart';
import '../../profile/domain/policy.dart';
import '../../trips/application/trips_providers.dart';
import '../../trips/domain/trip.dart';
import '../../trips/domain/trip_enums.dart';
import '../../trips/presentation/trip_labels.dart';
import '../application/requests_providers.dart';
import '../domain/request_failure.dart';
import '../domain/request_form.dart';
import 'request_labels.dart';

/// "Ask Them to Bring It" form (SPEC 10, screen 14). Signed-in users with a
/// phone number only (Phase 2 decision D3; the backend checks both again).
/// No payment of any kind: amounts are information only.
class RequestFormScreen extends ConsumerWidget {
  const RequestFormScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AuthUser?> auth = ref.watch(authStateProvider);
    final bool hasPhone = auth.value?.hasPhone ?? false;
    Widget scaffold(Widget body) => Scaffold(
      appBar: AppBar(title: Text(l10n.requestFormTitle)),
      body: body,
    );
    // While sign-in is still loading, wait instead of flashing the
    // "phone needed" screen.
    if (auth.hasError && !auth.hasValue) {
      return scaffold(
        ErrorView(onRetry: () => ref.invalidate(authStateProvider)),
      );
    }
    if (!auth.hasValue) return scaffold(const LoadingView());
    if (!hasPhone) {
      return scaffold(
        EmptyView(
          icon: Icons.phone_android_outlined,
          title: l10n.phoneNeededTitle,
          message: l10n.requestPhoneNeededBody,
          action: FilledButton(
            onPressed: () => context.push(AppRoutes.addPhone),
            child: Text(l10n.phoneNeededAction),
          ),
        ),
      );
    }
    final AsyncValue<Trip?> trip = ref.watch(tripDetailsProvider(tripId));
    final String? uid = ref.watch(currentUidProvider);
    final DateTime now = ref.watch(clockProvider)();
    return switch (trip) {
      AsyncData(value: final Trip t)
          when t.isAcceptingRequests(now) && t.traveler.id != uid =>
        _RequestForm(trip: t),
      AsyncData() => scaffold(
        EmptyView(
          icon: Icons.event_busy_outlined,
          title: l10n.requestFormClosed,
          action: OutlinedButton(
            onPressed: () => context.go(AppRoutes.tripDetails(tripId)),
            child: Text(l10n.backToTrip),
          ),
        ),
      ),
      AsyncError() => scaffold(
        ErrorView(onRetry: () => ref.invalidate(tripDetailsProvider(tripId))),
      ),
      _ => scaffold(const LoadingView()),
    };
  }
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({required this.trip});

  final Trip trip;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _quantity = TextEditingController(text: '1');
  final TextEditingController _price = TextEditingController();
  final TextEditingController _budget = TextEditingController();
  final TextEditingController _fee = TextEditingController();
  final TextEditingController _link = TextEditingController();
  final TextEditingController _brand = TextEditingController();
  final TextEditingController _instructions = TextEditingController();

  bool _altAllowed = false;
  bool _allowed = false;
  DeliveryMethod? _delivery;
  Uint8List? _photo;
  bool _showErrors = false;
  bool _busy = false;
  bool _photoBusy = false;
  bool _prefilled = false;
  bool _moreOpen = false;
  String? _error;

  /// One key per field, to scroll to the first wrong field on send.
  final Map<RequestField, GlobalKey> _keys = <RequestField, GlobalKey>{
    for (final RequestField f in RequestField.values) f: GlobalKey(),
  };

  /// The fields in the order the form shows them (the folded optional
  /// details come after the hand-over choice).
  static const List<RequestField> _screenOrder = <RequestField>[
    RequestField.itemName,
    RequestField.quantity,
    RequestField.price,
    RequestField.budget,
    RequestField.fee,
    RequestField.delivery,
    RequestField.description,
    RequestField.brand,
    RequestField.productUrl,
    RequestField.instructions,
    RequestField.allowed,
    RequestField.note,
  ];

  static const Set<RequestField> _optionalFields = <RequestField>{
    RequestField.description,
    RequestField.brand,
    RequestField.productUrl,
    RequestField.instructions,
  };

  @override
  void initState() {
    super.initState();
    final Set<DeliveryMethod> methods = widget.trip.deliveryMethods;
    if (methods.length == 1) _delivery = methods.first;
    _fee.text = '${widget.trip.minServiceFeeQar}';
    // "Request again" (SPEC 22-D): fill in the earlier request once.
    final RequestDraft? repeat = ref
        .read(repeatRequestProvider)
        .take(widget.trip.destination.id);
    if (repeat != null) {
      _prefilled = true;
      _name.text = repeat.itemName;
      _description.text = repeat.description;
      _quantity.text = repeat.quantityText;
      _price.text = repeat.priceText;
      _budget.text = repeat.budgetText;
      _fee.text = repeat.feeText;
      _link.text = repeat.productUrl;
      _brand.text = repeat.brand;
      _instructions.text = repeat.instructions;
      _altAllowed = repeat.altAllowed;
      _moreOpen = true;
    }
    for (final TextEditingController c in _controllers) {
      c.addListener(_onChanged);
    }
  }

  List<TextEditingController> get _controllers => <TextEditingController>[
    _name,
    _description,
    _quantity,
    _price,
    _budget,
    _fee,
    _link,
    _brand,
    _instructions,
  ];

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    for (final TextEditingController c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  RequestDraft get _draft => RequestDraft(
    itemName: _name.text,
    description: _description.text,
    quantityText: _quantity.text,
    priceText: _price.text,
    budgetText: _budget.text,
    feeText: _fee.text,
    productUrl: _link.text,
    brand: _brand.text,
    altAllowed: _altAllowed,
    deliveryMethod: _delivery,
    instructions: _instructions.text,
    allowedConfirmed: _allowed,
    photo: _photo,
  );

  Future<void> _pickPhoto() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
      );
    } on Exception {
      if (mounted) setState(() => _error = l10n.photoPickFailed);
      return;
    }
    if (file == null || !mounted) return;
    setState(() {
      _photoBusy = true;
      _error = null;
    });
    try {
      // Re-encoding removes EXIF data, including the GPS location.
      final Uint8List? jpeg = await PhotoProcessor.prepareItemPhoto(
        await file.readAsBytes(),
      );
      if (!mounted) return;
      setState(() {
        if (jpeg == null) {
          _error = l10n.photoInvalid;
        } else {
          _photo = jpeg;
        }
      });
    } on Exception {
      if (mounted) setState(() => _error = l10n.photoInvalid);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final RequestDraft draft = _draft;
    final Map<RequestField, RequestFieldError> errors =
        RequestValidator.validate(draft);
    if (errors.isNotEmpty) {
      // The first wrong field, in the order the form shows them.
      final RequestField first = _screenOrder.firstWhere(errors.containsKey);
      setState(() {
        _showErrors = true;
        _error = l10n.requestFixErrors;
        if (errors.keys.any(_optionalFields.contains)) _moreOpen = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? target = _keys[first]?.currentContext;
        if (target != null && target.mounted) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 250),
            alignment: 0.1,
          );
        }
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final String id = await ref
          .read(requestActionsProvider)
          .create(widget.trip.id, draft);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.requestSentMessage)));
      context.go(AppRoutes.requestDetails(id));
      ref.read(pushAskProvider.notifier).ask();
    } on RequestFailure catch (e) {
      if (mounted) setState(() => _error = e.message(l10n));
    } on Object {
      if (mounted) setState(() => _error = l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final Trip trip = widget.trip;
    final RequestDraft draft = _draft;
    final Map<RequestField, RequestFieldError> errors = _showErrors
        ? RequestValidator.validate(draft)
        : const <RequestField, RequestFieldError>{};
    String? err(RequestField f) => requestFieldMessage(l10n, f, errors[f]);
    final int? total = draft.totalEstimateQar;

    InputDecoration deco(String label, RequestField field, {String? hint}) =>
        InputDecoration(
          labelText: label,
          helperText: hint,
          helperMaxLines: 3,
          errorText: err(field),
          errorMaxLines: 3,
        );

    final List<TextInputFormatter> digitsOnly = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
      LengthLimitingTextInputFormatter(4),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestFormTitle)),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          // Build every field (the form is short), so "scroll to the first
          // wrong field" always finds it, even far off screen.
          scrollCacheExtent: const ScrollCacheExtent.pixels(100000),
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (trip.isSample) ...<Widget>[
              const SampleDataBanner(),
              const SizedBox(height: 12),
            ],
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(trip.category.icon),
                title: Text(trip.destination.name.resolve(locale)),
                subtitle: Text(
                  l10n.requestTravelerLine(trip.traveler.displayName),
                ),
              ),
            ),
            if (_prefilled) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.requestRepeatPrefilled,
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            KeyedSubtree(
              key: _keys[RequestField.itemName],
              child: TextField(
                controller: _name,
                maxLength: RequestLimits.itemNameMax,
                textInputAction: TextInputAction.next,
                decoration: deco(
                  l10n.requestItemName,
                  RequestField.itemName,
                  hint: l10n.requestItemNameHint,
                ),
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: _keys[RequestField.quantity],
              child: TextField(
                controller: _quantity,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                decoration: deco(l10n.requestQuantity, RequestField.quantity),
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: _keys[RequestField.price],
              child: TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                decoration: deco(l10n.requestPrice, RequestField.price),
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: _keys[RequestField.budget],
              child: TextField(
                controller: _budget,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                decoration: deco(
                  l10n.requestBudget,
                  RequestField.budget,
                  hint: l10n.requestBudgetHint,
                ),
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: _keys[RequestField.fee],
              child: TextField(
                controller: _fee,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                decoration: deco(
                  l10n.requestFee,
                  RequestField.fee,
                  hint: l10n.requestFeeHint(
                    Formatters.qar(context, trip.minServiceFeeQar),
                  ),
                ),
              ),
            ),
            if (total != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                l10n.requestTotalInfo(
                  Formatters.qar(context, total),
                  Formatters.qar(context, draft.estimatedPriceQar!),
                  Formatters.qar(context, draft.suggestedFeeQar!),
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 16),
            Semantics(
              key: _keys[RequestField.delivery],
              header: true,
              child: Text(
                l10n.requestDelivery,
                style: theme.textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final DeliveryMethod m in trip.deliveryMethods)
                  ChoiceChip(
                    avatar: Icon(m.icon, size: 18),
                    label: Text(m.label(l10n)),
                    selected: _delivery == m,
                    onSelected: (_) => setState(() => _delivery = m),
                  ),
              ],
            ),
            if (err(RequestField.delivery) case final String e)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4),
                child: Text(
                  e,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            // Optional details stay folded, so the form stays short (SPEC 26).
            Semantics(
              expanded: _moreOpen,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.requestMoreDetails),
                subtitle: Text(l10n.requestMoreDetailsHint),
                trailing: Icon(
                  _moreOpen ? Icons.expand_less : Icons.expand_more,
                ),
                onTap: () => setState(() => _moreOpen = !_moreOpen),
              ),
            ),
            if (_moreOpen) ...<Widget>[
              KeyedSubtree(
                key: _keys[RequestField.description],
                child: TextField(
                  controller: _description,
                  maxLength: RequestLimits.descriptionMax,
                  minLines: 1,
                  maxLines: 4,
                  decoration: deco(
                    l10n.requestDescription,
                    RequestField.description,
                  ),
                ),
              ),
              KeyedSubtree(
                key: _keys[RequestField.brand],
                child: TextField(
                  controller: _brand,
                  maxLength: RequestLimits.brandMax,
                  decoration: deco(l10n.requestBrand, RequestField.brand),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _altAllowed,
                onChanged: (bool v) => setState(() => _altAllowed = v),
                title: Text(l10n.requestAltAllowed),
                subtitle: Text(l10n.requestAltAllowedHint),
              ),
              const SizedBox(height: 8),
              KeyedSubtree(
                key: _keys[RequestField.productUrl],
                child: TextField(
                  controller: _link,
                  keyboardType: TextInputType.url,
                  maxLength: RequestLimits.urlMax,
                  decoration: deco(
                    l10n.requestLink,
                    RequestField.productUrl,
                    hint: l10n.requestLinkHint,
                  ),
                ),
              ),
              KeyedSubtree(
                key: _keys[RequestField.instructions],
                child: TextField(
                  controller: _instructions,
                  maxLength: RequestLimits.instructionsMax,
                  minLines: 1,
                  maxLines: 4,
                  decoration: deco(
                    l10n.requestInstructions,
                    RequestField.instructions,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _PhotoPicker(
                photo: _photo,
                busy: _photoBusy,
                onPick: _pickPhoto,
                onRemove: () => setState(() => _photo = null),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.shield_outlined,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              l10n.requestSafetyTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.requestSafetyNote,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: _keys[RequestField.allowed],
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _allowed,
                onChanged: (bool? v) => setState(() => _allowed = v ?? false),
                title: Text(l10n.requestAllowedConfirm),
                subtitle: err(RequestField.allowed) == null
                    ? null
                    : Text(
                        err(RequestField.allowed)!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () =>
                    context.push(AppRoutes.policy(PolicyType.guidelines)),
                child: Text(l10n.requestSeeGuidelines),
              ),
            ),
            InlineError(_error),
            const SizedBox(height: 16),
            BusyButton(busy: _busy, onPressed: _send, label: l10n.requestSend),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.photo,
    required this.busy,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? photo;
  final bool busy;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Uint8List? bytes = photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(l10n.requestPhoto, style: theme.textTheme.titleSmall),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            if (bytes != null) ...<Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  bytes,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  semanticLabel: l10n.requestPhoto,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Flexible(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: busy ? null : onPick,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(l10n.requestPhotoAdd),
                  ),
                  if (bytes != null)
                    TextButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.requestPhotoRemove),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(l10n.requestPhotoPrivacy, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
