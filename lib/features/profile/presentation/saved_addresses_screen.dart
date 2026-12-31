import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../core/errors/app_failure.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../application/profile_providers.dart';
import '../data/saved_location_repository.dart';
import '../domain/profile_validators.dart';
import '../domain/qatar_area.dart';
import '../domain/saved_location.dart';
import 'widgets/profile_widgets.dart';

/// Saved delivery addresses (SPEC 22-J). Private to the owner; up to 10.
/// Phase 2: label, area and a note. A map point comes with maps (Phase 3).
class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // Read outside the list: its built items do not follow a theme change.
    final TextStyle? small = Theme.of(context).textTheme.bodySmall;
    final AsyncValue<List<SavedLocation>> addresses = ref.watch(
      savedLocationsProvider,
    );
    final bool full =
        (addresses.value?.length ?? 0) >= SavedLocation.maxPerUser;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addressesTitle)),
      // At the limit the button is hidden and a note explains why.
      floatingActionButton: addresses.hasValue && !full
          ? FloatingActionButton.extended(
              onPressed: () => showAddressForm(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(l10n.addressesAdd),
            )
          : null,
      body: SafeArea(
        child: switch (addresses) {
          AsyncData<List<SavedLocation>>(:final List<SavedLocation> value)
              when value.isEmpty =>
            EmptyView(
              icon: Icons.bookmark_border,
              title: l10n.addressesEmptyTitle,
              message: l10n.addressesEmptyBody,
            ),
          AsyncData<List<SavedLocation>>(:final List<SavedLocation> value) =>
            ListView.separated(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 96),
              itemCount: value.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int i) {
                if (i == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(l10n.addressesPrivacyNote, style: small),
                      if (full) ...<Widget>[
                        const SizedBox(height: 8),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.info_outline),
                            title: Text(
                              l10n.addressesFull(SavedLocation.maxPerUser),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                }
                final SavedLocation a = value[i - 1];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(a.label),
                    subtitle: Text(
                      a.details == null
                          ? l10n.area(a.area)
                          : '${l10n.area(a.area)} · ${a.details}',
                    ),
                    onTap: () => showAddressForm(context, existing: a),
                    trailing: IconButton(
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context, ref, a),
                    ),
                  ),
                );
              },
            ),
          AsyncError<List<SavedLocation>>() => ErrorView(
            onRetry: () => ref.invalidate(savedLocationsProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SavedLocation a,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialog) => AlertDialog(
        title: Text(l10n.addressesDeleteTitle),
        content: Text(l10n.addressesDeleteBody(a.label)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialog).colorScheme.error,
              foregroundColor: Theme.of(dialog).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(savedLocationRepositoryProvider).delete(a.id);
    } on AppFailure catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.authFailure(e.code))));
      }
    }
  }
}

/// Add or edit an address in a bottom sheet.
Future<void> showAddressForm(BuildContext context, {SavedLocation? existing}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddressForm(existing: existing),
    );

class _AddressForm extends ConsumerStatefulWidget {
  const _AddressForm({this.existing});

  final SavedLocation? existing;

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _label = TextEditingController(
    text: widget.existing?.label,
  );
  late final TextEditingController _details = TextEditingController(
    text: widget.existing?.details,
  );
  late QatarArea? _area = widget.existing?.area;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _label.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? uid = ref.read(currentUidProvider);
    if (uid == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final SavedLocationRepository repo = ref.read(
        savedLocationRepositoryProvider,
      );
      if (widget.existing == null) {
        await repo.add(
          uid: uid,
          label: _label.text,
          area: _area!,
          details: _details.text,
        );
      } else {
        await repo.update(
          id: widget.existing!.id,
          label: _label.text,
          area: _area!,
          details: _details.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on SavedLocationLimitReached {
      if (mounted) {
        setState(() => _error = l10n.addressesFull(SavedLocation.maxPerUser));
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: 24,
        end: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                widget.existing == null
                    ? l10n.addressesAdd
                    : l10n.addressesEdit,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _label,
                maxLength: SavedLocation.labelMax,
                decoration: InputDecoration(
                  labelText: l10n.addressLabel,
                  hintText: l10n.addressLabelHint,
                ),
                validator: (String? v) => l10n.profileField(
                  ProfileValidators.addressLabel(v),
                  max: SavedLocation.labelMax,
                ),
              ),
              const SizedBox(height: 8),
              AreaField(
                value: _area,
                label: l10n.addressArea,
                onChanged: (QatarArea? v) => setState(() => _area = v),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _details,
                maxLines: 2,
                maxLength: SavedLocation.detailsMax,
                decoration: InputDecoration(
                  labelText: l10n.addressDetails,
                  hintText: l10n.addressDetailsHint,
                ),
                validator: (String? v) => l10n.profileField(
                  ProfileValidators.addressDetails(v),
                  max: SavedLocation.detailsMax,
                ),
              ),
              InlineError(_error),
              const SizedBox(height: 16),
              BusyButton(label: l10n.save, busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
