import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/user_text.dart';
import '../application/admin_providers.dart';
import '../domain/admin_data.dart';
import '../domain/admin_failure.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';

extension AdminContext on BuildContext {
  AdminLocalizations get l => AdminLocalizations.of(this);

  /// "29 Dec 2026, 1:51 PM", or a dash.
  String when(DateTime? value) => value == null
      ? '-'
      : DateFormat.yMMMd(Localizations.localeOf(this).toLanguageTag())
            .add_jm()
            .format(value);

  String day(DateTime? value) => value == null
      ? '-'
      : DateFormat.yMMMd(Localizations.localeOf(this).toLanguageTag())
            .format(value);

  String get language => Localizations.localeOf(this).languageCode;
}

String failureText(AdminLocalizations l, Object error) =>
    switch (error is AdminFailure ? error.code : AdminFailureCode.unknown) {
      AdminFailureCode.own => l.errorOwn,
      AdminFailureCode.decided => l.errorDecided,
      AdminFailureCode.changed => l.errorChanged,
      AdminFailureCode.purchased => l.errorPurchased,
      AdminFailureCode.notAllowed => l.errorNotAllowed,
      AdminFailureCode.adminTarget => l.errorAdminTarget,
      AdminFailureCode.rate => l.errorRate,
      AdminFailureCode.gone => l.errorGone,
      AdminFailureCode.noBlock => l.rejoinNone,
      AdminFailureCode.accountExists => l.rejoinAccountExists,
      AdminFailureCode.network => l.errorNetwork,
      AdminFailureCode.sessionEnded => l.sessionEnded,
      AdminFailureCode.noAccess => l.noAccess,
      AdminFailureCode.wrongPassword => l.signInWrong,
      AdminFailureCode.tooManyTries => l.signInTooMany,
      AdminFailureCode.unknown => l.errorUnknown,
    };

/// Icon, text and an optional button in the middle of the page.
class AdminMessage extends StatelessWidget {
  const AdminMessage({
    required this.icon,
    required this.text,
    this.action,
    super.key,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      EmptyView(icon: icon, title: text, action: action);
}

/// A dashboard page: title, buttons, and one column of content. It shows
/// the loader, the error with "Try again", and a thin bar while it refreshes.
class AdminPage<T> extends StatelessWidget {
  const AdminPage({
    required this.title,
    required this.value,
    required this.onRefresh,
    required this.builder,
    this.header = const <Widget>[],
    this.onBack,
    super.key,
  });

  final VoidCallback? onBack;
  final String title;
  final AsyncValue<T> value;
  final VoidCallback onRefresh;

  /// Stays visible while the content loads (filters).
  final List<Widget> header;
  final List<Widget> Function(BuildContext context, T data) builder;

  static const double maxWidth = 1100;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return Column(
      children: <Widget>[
        SizedBox(
          height: 4,
          child: value.isLoading && value.hasValue
              ? const LinearProgressIndicator()
              : null,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              for (final Widget child in <Widget>[
                Row(
                  children: <Widget>[
                    if (onBack != null)
                      IconButton(
                        onPressed: onBack,
                        tooltip: l.goBack,
                        icon: const BackButtonIcon(),
                      ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: value.isLoading ? null : onRefresh,
                      tooltip: l.refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                ...header,
                ...value.when(
                  skipLoadingOnRefresh: true,
                  loading: () => const <Widget>[
                    Padding(padding: EdgeInsets.all(48), child: LoadingView()),
                  ],
                  error: (Object e, _) => <Widget>[
                    AdminMessage(
                      icon: Icons.error_outline,
                      text: failureText(l, e),
                      action: OutlinedButton.icon(
                        onPressed: onRefresh,
                        icon: const Icon(Icons.refresh),
                        label: Text(l.tryAgain),
                      ),
                    ),
                  ],
                  data: (T data) => builder(context, data),
                ),
              ])
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 16),
                      child: SizedBox(width: double.infinity, child: child),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One detail page: loads it and gives the data to [builder].
class AdminDetail extends ConsumerWidget {
  const AdminDetail({
    required this.kind,
    required this.id,
    required this.title,
    required this.builder,
    super.key,
  });

  final AdminPageKind kind;
  final String id;
  final String title;
  final List<Widget> Function(BuildContext context, AdminData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminPageKey key = (kind: kind, id: id);
    return AdminPage<AdminData>(
      title: title,
      value: ref.watch(adminPageProvider(key)),
      onRefresh: () => ref.invalidate(adminPageProvider(key)),
      // To the page before this one, or to the list after a direct link.
      onBack: kind == AdminPageKind.settings
          ? null
          : () => context.go(
              ref
                      .read(adminHistoryProvider.notifier)
                      .before('${GoRouterState.of(context).uri}') ??
                  AdminRoutes.list(AdminRoutes.sectionOf(kind)),
            ),
      builder: builder,
    );
  }
}

/// A card with a title.
class AdminSection extends StatelessWidget {
  const AdminSection({
    required this.title,
    required this.children,
    this.help,
    super.key,
  });

  final String title;
  final String? help;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              // Can be the name of a person.
              child: UserText(title, style: theme.textTheme.titleMedium),
            ),
            if (help != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4),
                child: Text(
                  help!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// "Label   value". On a narrow screen the value goes below.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {this.byUser = false, super.key});

  final String label;
  final String? value;

  /// Written by a person: keeps its own direction, and can be selected.
  final bool byUser;

  @override
  Widget build(BuildContext context) {
    if (value == null) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    final Widget name = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final Widget text = byUser
        ? SelectionArea(child: UserText(value!))
        : Text(value!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (_, BoxConstraints size) => size.maxWidth < 480
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[name, text],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(width: 220, child: name),
                  const SizedBox(width: 12),
                  Expanded(child: text),
                ],
              ),
      ),
    );
  }
}

/// The colored label for any status word of the server.
class AdminStatus extends StatelessWidget {
  const AdminStatus(this.status, {this.label, super.key});

  final String status;

  /// Instead of the usual word for [status].
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (StatusTone tone, IconData icon) = switch (status) {
      'open' ||
      'waiting' ||
      'pending' => (StatusTone.waiting, Icons.hourglass_empty),
      'disputed' ||
      'suspended' ||
      'hidden' => (StatusTone.problem, Icons.error_outline),
      'resolved' ||
      'approved' ||
      'answered' ||
      'looked' ||
      'completed' ||
      'published' ||
      'active' ||
      'delivered' ||
      'customer_confirmed' => (StatusTone.good, Icons.check_circle_outline),
      'dismissed' ||
      'closed' ||
      'rejected' ||
      'revoked' ||
      'cancelled' ||
      'expired' ||
      'declined' ||
      'countered' ||
      'replaced' ||
      'withdrawn' => (StatusTone.closed, Icons.remove_circle_outline),
      _ => (StatusTone.waiting, Icons.sync),
    };
    return StatusChip(
      tone: tone,
      icon: icon,
      label: label ?? context.l.statusName(status),
    );
  }
}

/// A person with a link to their page.
class PersonTile extends StatelessWidget {
  const PersonTile({required this.label, required this.person, super.key});

  final String label;

  /// A person card of the server, or null (a report by the system).
  final AdminData? person;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final AdminData? p = person;
    if (p == null) return const SizedBox.shrink();
    final bool deleted = p.flag('deleted');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(deleted ? Icons.person_off_outlined : Icons.person_outline),
      title: UserText(
        deleted ? l.deletedPerson : p.text('displayName') ?? l.unnamed,
      ),
      subtitle: Text(
        deleted
            ? label
            : '$label · ${l.level(p.count('verificationLevel'))} · '
                  '${l.accountFrom(context.day(p.time('createdAt')))}',
      ),
      trailing: p.flag('suspended') ? const AdminStatus('suspended') : null,
      onTap: deleted
          ? null
          : () => context.go(
              AdminRoutes.page(AdminPageKind.user, p.text('uid') ?? ''),
            ),
    );
  }
}

/// A private photo. It loads only after a tap, because each look is logged.
class AdminPhoto extends ConsumerStatefulWidget {
  const AdminPhoto({
    required this.kind,
    required this.id,
    this.index,
    super.key,
  });

  final AdminPhotoKind kind;
  final String id;
  final int? index;

  @override
  ConsumerState<AdminPhoto> createState() => _AdminPhotoState();
}

class _AdminPhotoState extends ConsumerState<AdminPhoto> {
  Uint8List? _bytes;
  Object? _error;
  bool _busy = false;

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final Uint8List bytes = await ref
          .read(adminRepositoryProvider)
          .photo(widget.kind, widget.id, index: widget.index);
      if (mounted) setState(() => _bytes = bytes);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    if (_bytes case final Uint8List bytes) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 420),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            semanticLabel: l.photoMessage,
            errorBuilder: (_, _, _) => Text(l.photoGone),
          ),
        ),
      );
    }
    final bool gone =
        _error is AdminFailure &&
        (_error! as AdminFailure).code == AdminFailureCode.gone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ActionButton(
          icon: Icons.image_outlined,
          label: l.showPhoto,
          busy: _busy,
          onPressed: _load,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            l.showPhotoNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        InlineError(
          _error == null
              ? null
              : gone
              ? l.photoGone
              : failureText(l, _error!),
        ),
      ],
    );
  }
}

/// Copied chat messages or texts. [names] says who wrote a message.
class EvidenceList extends StatelessWidget {
  const EvidenceList({
    required this.items,
    required this.photoKind,
    required this.id,
    this.names = const <String, String>{},
    super.key,
  });

  final List<AdminData> items;
  final AdminPhotoKind photoKind;
  final String id;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final ThemeData theme = Theme.of(context);
    if (items.every(
      (AdminData m) =>
          m.text('text') == null &&
          m.number('photo') == null &&
          m.child('scores') == null &&
          m.text('kind') != 'phone',
    )) {
      return Text(l.evidenceNone);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final AdminData m in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (m.text('senderId') != null || m.time('at') != null)
                  Text(
                    <String>[
                      if (names[m.text('senderId')] case final String n)
                        UserText.isolate(n),
                      if (m.time('at') != null) context.when(m.time('at')),
                    ].join(' · '),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (m.child('scores') case final AdminData scores)
                  Text(
                    <String>[
                      for (final String s in scores.json.keys)
                        '${AppLocalizations.of(context).reviewScoreName(s)}: '
                            '${scores.count(s)}',
                    ].join(' · '),
                  ),
                if (m.text('kind') == 'phone')
                  Text(l.phoneMessage)
                else if (m.text('text') case final String text)
                  SelectionArea(child: UserText(text)),
                if (m.number('photo') case final num index)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: AdminPhoto(
                      kind: photoKind,
                      id: id,
                      index: index.toInt(),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The loader inside a button. A screen reader says that it is loading.
class SmallLoader extends StatelessWidget {
  const SmallLoader({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: AppLocalizations.of(context).loading,
    ),
  );
}

/// A normal-size button (the theme makes full-width ones for the phone).
class ActionButton extends StatelessWidget {
  const ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.danger = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(64, 48),
      foregroundColor: danger
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.onPrimaryContainer,
    ),
    onPressed: busy ? null : onPressed,
    icon: busy ? const SmallLoader() : Icon(icon, size: 20),
    label: Text(label),
  );
}
