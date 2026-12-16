import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/clock_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../application/trip_wizard_controller.dart';
import '../../application/trips_providers.dart';
import '../../domain/place.dart';
import '../../domain/trip_draft.dart';
import '../../domain/trip_enums.dart';
import '../../domain/trip_validator.dart';
import '../trip_labels.dart';

/// The body of one wizard step.
class WizardStepBody extends StatelessWidget {
  const WizardStepBody({
    required this.step,
    this.errors = const <TripValidationError>[],
    super.key,
  });

  final TripWizardStep step;

  /// Shown right under the step's fields, so users see what to fix.
  final List<TripValidationError> errors;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final (String title, Widget child) = switch (step) {
      TripWizardStep.destination => (
        l10n.stepDestinationTitle,
        const _DestinationStep(),
      ),
      TripWizardStep.category => (
        l10n.stepCategoryTitle,
        const _CategoryStep(),
      ),
      TripWizardStep.departure => (
        l10n.stepDepartureTitle,
        const _DateTimeStep(isReturn: false),
      ),
      TripWizardStep.expectedReturn => (
        l10n.stepReturnTitle,
        const _DateTimeStep(isReturn: true),
      ),
      TripWizardStep.startArea => (
        l10n.stepStartAreaTitle,
        const _StartAreaStep(),
      ),
      TripWizardStep.delivery => (
        l10n.stepDeliveryTitle,
        const _DeliveryStep(),
      ),
      TripWizardStep.capacity => (
        l10n.stepCapacityTitle,
        const _CapacityStep(),
      ),
      TripWizardStep.fee => (l10n.stepFeeTitle, const _FeeStep()),
      TripWizardStep.notes => (l10n.stepNotesTitle, const _NotesStep()),
      TripWizardStep.review => (l10n.stepReviewTitle, const _ReviewStep()),
    };
    return _StepScaffold(title: title, errors: errors, child: child);
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.errors,
    required this.child,
  });

  final String title;
  final List<TripValidationError> errors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 16),
        // Errors sit at the top of the step, next to the fields, so they
        // are visible even on long steps like the destination list.
        if (errors.isNotEmpty) ...<Widget>[
          _ErrorBox(errors: errors),
          const SizedBox(height: 16),
        ],
        child,
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.errors});

  final List<TripValidationError> errors;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final TripValidationError e in errors)
              Row(
                children: <Widget>[
                  Icon(Icons.error_outline, size: 18, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      e.message(l10n),
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: scheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

// Step 1 ---------------------------------------------------------------------

class _DestinationStep extends ConsumerStatefulWidget {
  const _DestinationStep();

  @override
  ConsumerState<_DestinationStep> createState() => _DestinationStepState();
}

class _DestinationStepState extends ConsumerState<_DestinationStep> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final Place? selected = ref.watch(
      tripWizardControllerProvider.select(
        (TripWizardState s) => s.draft.destination,
      ),
    );
    final AsyncValue<List<Place>> places = ref.watch(placesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          decoration: InputDecoration(
            hintText: l10n.stepDestinationSearchHint,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (String v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        _InfoNote(text: l10n.stepDestinationPlacesNote),
        const SizedBox(height: 8),
        switch (places) {
          AsyncData(:final List<Place> value) => Builder(
            builder: (BuildContext context) {
              final List<Place> matches = value
                  .where((Place p) => p.name.matches(_query))
                  .toList();
              if (matches.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.stepDestinationNoResults,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return Column(
                children: <Widget>[
                  for (final Place p in matches)
                    ListTile(
                      leading: Icon(p.category.icon),
                      title: Text(p.name.resolve(locale)),
                      subtitle: Text(p.area.resolve(locale)),
                      selected: selected?.id == p.id,
                      trailing: selected?.id == p.id
                          ? const Icon(Icons.check_circle)
                          : null,
                      onTap: () => ref
                          .read(tripWizardControllerProvider.notifier)
                          .setDestination(p),
                    ),
                ],
              );
            },
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(placesProvider),
          ),
          _ => const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
        },
      ],
    );
  }
}

// Step 2 ---------------------------------------------------------------------

class _CategoryStep extends ConsumerWidget {
  const _CategoryStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripCategory? selected = ref.watch(
      tripWizardControllerProvider.select(
        (TripWizardState s) => s.draft.category,
      ),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final TripCategory c in TripCategoryValues.visible)
          ChoiceChip(
            avatar: Icon(c.icon, size: 18),
            label: Text(c.label(l10n)),
            selected: selected == c,
            onSelected: (_) =>
                ref.read(tripWizardControllerProvider.notifier).setCategory(c),
          ),
      ],
    );
  }
}

// Steps 3 and 4 --------------------------------------------------------------

class _DateTimeStep extends ConsumerWidget {
  const _DateTimeStep({required this.isReturn});

  final bool isReturn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripDraft draft = ref.watch(
      tripWizardControllerProvider.select((TripWizardState s) => s.draft),
    );
    final TripWizardController controller = ref.read(
      tripWizardControllerProvider.notifier,
    );
    final DateTime now = ref.read(clockProvider)();
    final DateTime? value = isReturn
        ? draft.expectedReturnAt
        : draft.departureAt;
    final DateTime? departure = draft.departureAt;
    final DateTime base =
        value ??
        (isReturn && departure != null
            ? departure.add(const Duration(hours: 1))
            : _nextHour(now));

    void save(DateTime v) =>
        isReturn ? controller.setReturn(v) : controller.setDeparture(v);

    Future<void> pickDate() async {
      final DateTime? d = await showDatePicker(
        context: context,
        initialDate: base.isBefore(now) ? now : base,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 60)),
      );
      if (d != null) {
        save(DateTime(d.year, d.month, d.day, base.hour, base.minute));
      }
    }

    Future<void> pickTime() async {
      final TimeOfDay? t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (t != null) {
        save(DateTime(base.year, base.month, base.day, t.hour, t.minute));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: ListTile(
            leading: Icon(isReturn ? Icons.event_available : Icons.event),
            title: Text(
              value == null
                  ? l10n.notSelected
                  : Formatters.dayTime(context, value),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(l10n.pickDate),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: pickTime,
                icon: const Icon(Icons.access_time),
                label: Text(l10n.pickTime),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static DateTime _nextHour(DateTime now) =>
      DateTime(now.year, now.month, now.day, now.hour + 1);
}

// Step 5 ---------------------------------------------------------------------

class _StartAreaStep extends ConsumerWidget {
  const _StartAreaStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final Area? selected = ref.watch(
      tripWizardControllerProvider.select(
        (TripWizardState s) => s.draft.startArea,
      ),
    );
    final AsyncValue<List<Area>> areas = ref.watch(areasProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _InfoNote(
          text: l10n.stepStartAreaNote,
          icon: Icons.privacy_tip_outlined,
        ),
        const SizedBox(height: 12),
        switch (areas) {
          AsyncData(:final List<Area> value) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final Area a in value)
                ChoiceChip(
                  label: Text(a.name.resolve(locale)),
                  selected: selected?.id == a.id,
                  onSelected: (_) => ref
                      .read(tripWizardControllerProvider.notifier)
                      .setStartArea(a),
                ),
            ],
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(areasProvider),
          ),
          _ => const LoadingView(),
        },
      ],
    );
  }
}

// Step 6 ---------------------------------------------------------------------

class _DeliveryStep extends ConsumerWidget {
  const _DeliveryStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Set<DeliveryMethod> selected = ref.watch(
      tripWizardControllerProvider.select(
        (TripWizardState s) => s.draft.deliveryMethods,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DeliveryMethod m in DeliveryMethod.values)
          CheckboxListTile(
            secondary: Icon(m.icon),
            title: Text(m.label(l10n)),
            value: selected.contains(m),
            onChanged: (_) => ref
                .read(tripWizardControllerProvider.notifier)
                .toggleDelivery(m),
          ),
        const SizedBox(height: 12),
        _InfoNote(text: l10n.deliveryPublicTip, icon: Icons.shield_outlined),
      ],
    );
  }
}

// Step 7 ---------------------------------------------------------------------

class _CapacityStep extends ConsumerStatefulWidget {
  const _CapacityStep();

  @override
  ConsumerState<_CapacityStep> createState() => _CapacityStepState();
}

class _CapacityStepState extends ConsumerState<_CapacityStep> {
  late final TextEditingController _kg = TextEditingController(
    text: ref.read(tripWizardControllerProvider).draft.maxWeightKgText,
  );

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripDraft draft = ref.watch(
      tripWizardControllerProvider.select((TripWizardState s) => s.draft),
    );
    final TripWizardController controller = ref.read(
      tripWizardControllerProvider.notifier,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(l10n.capacityMaxRequests)),
            IconButton.outlined(
              tooltip: l10n.decrease,
              onPressed: draft.maxRequests > TripLimits.minRequests
                  ? () => controller.setMaxRequests(draft.maxRequests - 1)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '${draft.maxRequests}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton.outlined(
              tooltip: l10n.increase,
              onPressed: draft.maxRequests < TripLimits.maxRequests
                  ? () => controller.setMaxRequests(draft.maxRequests + 1)
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.capacitySmallOnly),
          value: draft.smallItemsOnly,
          onChanged: controller.setSmallItemsOnly,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.capacityNoFragile),
          value: draft.noFragile,
          onChanged: controller.setNoFragile,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _kg,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.capacityMaxKg),
          onChanged: controller.setMaxWeightText,
        ),
      ],
    );
  }
}

// Step 8 ---------------------------------------------------------------------

class _FeeStep extends ConsumerStatefulWidget {
  const _FeeStep();

  @override
  ConsumerState<_FeeStep> createState() => _FeeStepState();
}

class _FeeStepState extends ConsumerState<_FeeStep> {
  late final TextEditingController _fee = TextEditingController(
    text: ref.read(tripWizardControllerProvider).draft.minServiceFeeText,
  );

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _fee,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.stepFeeLabel,
            prefixIcon: const Icon(Icons.payments_outlined),
          ),
          onChanged: ref.read(tripWizardControllerProvider.notifier).setFeeText,
        ),
        const SizedBox(height: 16),
        _InfoNote(text: l10n.stepFeeInfo),
      ],
    );
  }
}

// Step 9 ---------------------------------------------------------------------

class _NotesStep extends ConsumerStatefulWidget {
  const _NotesStep();

  @override
  ConsumerState<_NotesStep> createState() => _NotesStepState();
}

class _NotesStepState extends ConsumerState<_NotesStep> {
  late final TextEditingController _notes = TextEditingController(
    text: ref.read(tripWizardControllerProvider).draft.notes,
  );

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return TextField(
      controller: _notes,
      minLines: 3,
      maxLines: 6,
      maxLength: TripLimits.maxNotesLength,
      decoration: InputDecoration(hintText: l10n.stepNotesHint),
      onChanged: ref.read(tripWizardControllerProvider.notifier).setNotes,
    );
  }
}

// Step 10 --------------------------------------------------------------------

class _ReviewStep extends ConsumerWidget {
  const _ReviewStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final TripDraft d = ref.watch(
      tripWizardControllerProvider.select((TripWizardState s) => s.draft),
    );
    String orNone(String? v) => (v == null || v.isEmpty) ? l10n.reviewNone : v;
    final List<String> capacity = <String>[
      l10n.capacitySummary(d.maxRequests),
      if (d.smallItemsOnly) l10n.capacitySmallOnly,
      if (d.noFragile) l10n.capacityNoFragile,
      if (d.maxWeightKg != null) l10n.capacityKgSummary(d.maxWeightKg!),
    ];
    final List<(String, String)> rows = <(String, String)>[
      (l10n.reviewDestination, orNone(d.destination?.name.resolve(locale))),
      (l10n.reviewCategory, orNone(d.category?.label(l10n))),
      (
        l10n.reviewDeparture,
        orNone(
          d.departureAt == null
              ? null
              : Formatters.dayTime(context, d.departureAt!),
        ),
      ),
      (
        l10n.reviewReturn,
        orNone(
          d.expectedReturnAt == null
              ? null
              : Formatters.dayTime(context, d.expectedReturnAt!),
        ),
      ),
      (l10n.reviewStartArea, orNone(d.startArea?.name.resolve(locale))),
      (
        l10n.reviewDelivery,
        orNone(
          DeliveryMethod.values
              .where(d.deliveryMethods.contains)
              .map((DeliveryMethod m) => m.label(l10n))
              .join(' · '),
        ),
      ),
      (l10n.reviewCapacity, capacity.join(' · ')),
      (
        l10n.reviewFee,
        orNone(
          d.minServiceFeeQar == null
              ? null
              : Formatters.qar(context, d.minServiceFeeQar!),
        ),
      ),
      (l10n.reviewNotes, orNone(d.notes.trim())),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Column(
            children: <Widget>[
              for (final (int i, (String label, String value)) in rows.indexed)
                Semantics(
                  button: true,
                  hint: l10n.reviewChange,
                  child: ListTile(
                    dense: true,
                    title: Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    subtitle: Text(
                      value,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    // Rows follow the step order: tap to change that step.
                    trailing: Icon(
                      Icons.edit_outlined,
                      semanticLabel: l10n.reviewChange,
                    ),
                    onTap: () => ref
                        .read(tripWizardControllerProvider.notifier)
                        .goToStep(TripWizardStep.values[i]),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _InfoNote(text: l10n.safetyReminder, icon: Icons.shield_outlined),
        const SizedBox(height: 8),
        _InfoNote(text: l10n.stepFeeInfo),
      ],
    );
  }
}
