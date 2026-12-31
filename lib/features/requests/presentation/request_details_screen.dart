import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/trust_widgets.dart';
import '../../../shared/widgets/user_text.dart';
import '../../chat/presentation/chat_widgets.dart';
import '../../orders/presentation/order_actions_bar.dart';
import '../../orders/presentation/order_panel.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../trips/presentation/trip_labels.dart';
import '../../trips/presentation/widgets/trip_card.dart' show VerificationBadge;
import '../application/requests_providers.dart';
import '../domain/item_request.dart';
import '../domain/request_failure.dart';
import 'request_actions_bar.dart';
import 'request_labels.dart';
import '../../../shared/widgets/screen_image.dart';

/// Request details and negotiation (SPEC 10-11, screens 15-16). Only the
/// customer and the traveler of the request can open it (firestore.rules);
/// anyone else sees "not available". Amounts are information only.
class RequestDetailsScreen extends ConsumerWidget {
  const RequestDetailsScreen({required this.requestId, super.key});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<ItemRequest?> request = ref.watch(
      requestProvider(requestId),
    );
    final String? uid = ref.watch(currentUidProvider);
    Widget scaffold(Widget body) => Scaffold(
      appBar: AppBar(title: Text(l10n.requestDetailsTitle)),
      body: body,
    );
    return switch (request) {
      AsyncData(value: final ItemRequest r) when r.roleOf(uid) != null =>
        _Details(request: r, role: r.roleOf(uid)!),
      AsyncData() => scaffold(
        EmptyView(
          icon: Icons.lock_outline,
          title: l10n.requestNotAvailable,
          message: l10n.requestNotAvailableHint,
          action: OutlinedButton(
            onPressed: () => context.go(AppRoutes.orders),
            child: Text(l10n.requestsTitle),
          ),
        ),
      ),
      AsyncError() => scaffold(
        ErrorView(onRetry: () => ref.invalidate(requestProvider(requestId))),
      ),
      _ => scaffold(const LoadingView()),
    };
  }
}

class _Details extends ConsumerStatefulWidget {
  const _Details({required this.request, required this.role});

  final ItemRequest request;
  final RequestRole role;

  @override
  ConsumerState<_Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<_Details> {
  Timer? _expiryTimer;

  /// Rebuilds once when the open offer expires, so Accept and Counter go
  /// away at that moment, not only when the 15-minute job closes it.
  void _scheduleExpiry() {
    _expiryTimer?.cancel();
    final DateTime? at = widget.request.openOfferExpiresAt;
    if (at == null || !widget.request.status.isOpen) return;
    final Duration left = at.difference(ref.read(clockProvider)());
    if (left.isNegative) return;
    _expiryTimer = Timer(left + const Duration(seconds: 1), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(_Details old) {
    super.didUpdateWidget(old);
    if (old.request.openOfferExpiresAt != widget.request.openOfferExpiresAt ||
        old.request.status != widget.request.status) {
      _scheduleExpiry();
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _scheduleExpiry();
    // The traveler opened it: submitted -> reviewing (best effort, once).
    final ItemRequest r = widget.request;
    if (widget.role == RequestRole.traveler &&
        r.status == RequestStatus.submitted) {
      ref.read(requestActionsProvider).markSeen(r.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final ItemRequest r = widget.request;
    final RequestRole role = widget.role;
    final DateTime now = ref.watch(clockProvider)();
    final RequestOptions options = RequestOptions(r, role, now);
    final AsyncValue<List<RequestOffer>> offers = ref.watch(
      requestOffersProvider(r.id),
    );
    final String amountNow = Formatters.qar(context, r.currentFeeQar);
    final bool offerExpired =
        r.status.isOpen &&
        (r.openOfferExpiresAt == null || !r.openOfferExpiresAt!.isAfter(now));

    // From the agreed fee on, this page is the order page (Phase 7).
    final bool isOrder =
        r.status == RequestStatus.quoteAccepted || r.orderStatus != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isOrder ? l10n.orderTitle : l10n.requestDetailsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (r.isSample) ...<Widget>[
            const SampleDataBanner(),
            const SizedBox(height: 12),
          ],
          Semantics(
            header: true,
            child: Text(
              r.item.name ?? l10n.requestTextRemoved,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // The order card below says the status of an order.
          if (!isOrder) ...<Widget>[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RequestStatusChip(status: r.status),
            ),
            const SizedBox(height: 12),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChatButton(
              requestId: r.id,
              onPressed: () => context.push(AppRoutes.requestChat(r.id)),
            ),
          ),
          const SizedBox(height: 12),
          if (isOrder)
            OrderPanel(
              orderId: r.id,
              role: role,
              closeText: r.status.isFinal
                  ? closeReasonText(l10n, r.closeReason)
                  : null,
            )
          else if (r.status.isFinal)
            _Banner(
              icon: r.status.icon,
              title: r.status.label(l10n),
              body: <String>[
                closeReasonText(l10n, r.closeReason),
                if (r.declineReason != null) r.declineReason!.label(l10n),
              ].join('\n'),
              color: theme.colorScheme.surfaceContainerHighest,
              onColor: theme.colorScheme.onSurface,
            )
          else
            _Banner(
              icon: offerExpired ? Icons.timer_off_outlined : Icons.swap_horiz,
              title: l10n.requestCurrentOffer(amountNow),
              body: <String>[
                if (offerExpired)
                  l10n.requestOfferExpiredWaiting
                else if (r.openOfferExpiresAt != null)
                  l10n.requestOfferExpires(
                    Formatters.dayTime(context, r.openOfferExpiresAt!),
                  ),
                if (options.canAccept) l10n.requestYourTurn,
                if (options.waitingForOther) l10n.requestWaitingOther,
                l10n.requestTotalInfo(
                  Formatters.qar(context, r.totalEstimateQar),
                  Formatters.qar(context, r.estimatedPriceQar),
                  amountNow,
                ),
              ].join('\n'),
              color: theme.colorScheme.tertiaryContainer,
              onColor: theme.colorScheme.onTertiaryContainer,
            ),
          _Section(
            title: l10n.requestSectionItem,
            children: <Widget>[
              if (r.item.imagePath != null) _ItemPhoto(path: r.item.imagePath!),
              if (r.item.description != null) UserText(r.item.description!),
              _Line(
                icon: Icons.numbers,
                text: l10n.requestQuantityLine(r.item.quantity),
              ),
              if (r.item.brand != null)
                _Line(
                  icon: Icons.sell_outlined,
                  text: l10n.requestBrandLine(UserText.isolate(r.item.brand!)),
                ),
              _Line(
                icon: Icons.compare_arrows,
                text: r.item.altAllowed
                    ? l10n.requestAltAllowed
                    : l10n.requestAltNo,
              ),
              _Line(
                icon: Icons.receipt_long_outlined,
                text: l10n.requestPriceLine(
                  Formatters.qar(context, r.estimatedPriceQar),
                ),
              ),
              _Line(
                icon: Icons.account_balance_wallet_outlined,
                text: l10n.requestBudgetLine(
                  Formatters.qar(context, r.maxBudgetQar),
                ),
              ),
              _Line(
                icon: r.deliveryMethod.icon,
                text: r.deliveryMethod.label(l10n),
              ),
              if (r.instructions != null)
                _Line(
                  icon: Icons.notes,
                  text: l10n.requestInstructionsLine(
                    UserText.isolate(r.instructions!),
                  ),
                ),
              if (r.item.urlHost != null) _LinkRow(request: r),
              _Note(text: l10n.requestFeeInfoNote),
            ],
          ),
          _Section(
            title: l10n.requestSectionTrip,
            children: <Widget>[
              if (r.trip.placeName != null)
                _Line(
                  icon: r.trip.category?.icon ?? Icons.place_outlined,
                  text: r.trip.placeName!.resolve(locale),
                ),
              if (r.trip.departureAt != null)
                _Line(
                  icon: Icons.schedule,
                  text: l10n.tripDeparts(
                    Formatters.dayTime(context, r.trip.departureAt!),
                  ),
                ),
              if (role == RequestRole.customer) ...<Widget>[
                _Line(
                  icon: Icons.person_outline,
                  text: l10n.requestCustomerLine(l10n.travelerYou),
                ),
                _OtherPerson(
                  person: r.trip.traveler,
                  uid: r.travelerId,
                  role: RequestRole.traveler,
                ),
              ] else ...<Widget>[
                _OtherPerson(
                  person: r.customer,
                  uid: r.customerId,
                  role: RequestRole.customer,
                ),
                _Line(
                  icon: Icons.directions_car_outlined,
                  text: l10n.requestTravelerLine(l10n.travelerYou),
                ),
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      context.push(AppRoutes.tripDetails(r.tripId)),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.requestViewTrip),
                ),
              ),
            ],
          ),
          _Section(
            title: l10n.requestSectionOffers,
            children: <Widget>[
              switch (offers) {
                AsyncData(value: final List<RequestOffer> list)
                    when list.isEmpty =>
                  Text(l10n.requestOffersEmpty),
                AsyncData(value: final List<RequestOffer> list) => Column(
                  children: <Widget>[
                    for (final RequestOffer o in list)
                      _OfferTile(offer: o, mine: o.byRole == role),
                  ],
                ),
                AsyncError() => InlineError(l10n.errorGeneric),
                _ => const Padding(
                  padding: EdgeInsets.all(12),
                  child: LinearProgressIndicator(),
                ),
              },
            ],
          ),
          if (role == RequestRole.customer &&
              (r.status.isFinal || r.status == RequestStatus.quoteAccepted) &&
              r.item.name != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.replay),
                label: Text(l10n.requestAgain),
                onPressed: () => _requestAgain(context, r),
              ),
            ),
          if (isOrder)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 8),
              child: TextButton.icon(
                icon: const Icon(Icons.help_outline),
                label: Text(l10n.helpWithOrder),
                onPressed: () =>
                    context.push(AppRoutes.helpNewAbout(orderId: r.id)),
              ),
            ),
          const SizedBox(height: 96),
        ],
      ),
      bottomNavigationBar: isOrder
          ? OrderActionsBar(orderId: r.id, role: role)
          : options.any
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
                child: RequestActionsBar(request: r, options: options),
              ),
            )
          : null,
    );
  }

  void _requestAgain(BuildContext context, ItemRequest r) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    ref.read(repeatRequestProvider).start(r);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.requestAgainHint)));
    final String? place = r.trip.placeName?.resolve(
      Localizations.localeOf(context),
    );
    context.go(AppRoutes.tripsFiltered(query: place));
  }
}

/// Shows an action error as a snack bar (used by the actions bar too).
void showRequestFailure(BuildContext context, Object error) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String text = error is RequestFailure
      ? error.message(l10n)
      : l10n.errorGeneric;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({required this.offer, required this.mine});

  final RequestOffer offer;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final String amount = Formatters.qar(context, offer.feeQar);
    final String who = mine
        ? l10n.requestOfferYou(amount)
        : offer.byRole == RequestRole.customer
        ? l10n.requestOfferCustomer(amount)
        : l10n.requestOfferTraveler(amount);
    final bool accepted = offer.status == OfferStatus.accepted;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            accepted
                ? Icons.check_circle
                : mine
                ? Icons.outbox_outlined
                : Icons.move_to_inbox_outlined,
            size: 20,
            color: accepted
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(who, style: theme.textTheme.bodyLarge),
                Text(
                  <String>[
                    offer.status.label(l10n),
                    if (offer.createdAt != null)
                      Formatters.dayTime(context, offer.createdAt!),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
                if (offer.note != null)
                  Text(
                    l10n.requestOfferNote(UserText.isolate(offer.note!)),
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Product link: only the host is shown, and it is never opened by the
/// app (ADR 0008). The user can copy it and check it first.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.request});

  final ItemRequest request;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: _Line(
            icon: Icons.link,
            text: l10n.requestLinkLine(request.item.urlHost!),
          ),
        ),
        TextButton(
          onPressed: () async {
            final ScaffoldMessengerState messenger = ScaffoldMessenger.of(
              context,
            );
            await Clipboard.setData(ClipboardData(text: request.item.url!));
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.requestLinkCopied)));
          },
          child: Text(l10n.requestLinkCopy),
        ),
      ],
    );
  }
}

class _ItemPhoto extends ConsumerWidget {
  const _ItemPhoto({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? url = ref.watch(photoUrlProvider(path)).value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 180,
          width: double.infinity,
          child: url == null
              ? ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.image_outlined, size: 40),
                )
              : Image(
                  image: screenImage(
                    context,
                    url,
                    width: MediaQuery.sizeOf(context).width,
                  ),
                  fit: BoxFit.cover,
                  semanticLabel: AppLocalizations.of(context).requestPhoto,
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
    required this.onColor,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: onColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: onColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (body.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// The other person of the request: name, rating in their role and badges.
/// A tap opens their profile with their reviews (Phase 8).
class _OtherPerson extends StatelessWidget {
  const _OtherPerson({
    required this.person,
    required this.uid,
    required this.role,
  });

  final PersonSummary person;
  final String uid;
  final RequestRole role;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PersonSummary p = person;
    final bool gone = p.deleted || p.displayName == null;
    final bool traveler = role == RequestRole.traveler;
    final String name = gone ? l10n.requestDeletedUser : p.displayName!;
    final int count = traveler ? p.ratingCount : p.customerRatingCount;
    final double average = traveler ? p.ratingAvg : p.customerRatingAvg;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ProfileAvatar(name: name, photoPath: p.photoPath, radius: 20),
      title: Text(
        traveler
            ? l10n.requestTravelerLine(name)
            : l10n.requestCustomerLine(name),
      ),
      subtitle: gone
          ? null
          : Text(
              count > 0
                  ? l10n.ratingWithCount(
                      Formatters.decimal(context, average),
                      count,
                    )
                  : traveler
                  ? l10n.newTraveler
                  : l10n.customerRatingNone,
            ),
      trailing: gone
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (traveler && p.isTrusted) ...const <Widget>[
                  TrustedBadge(),
                  SizedBox(width: 4),
                ],
                VerificationBadge(level: p.verificationLevel),
                const Icon(Icons.chevron_right),
              ],
            ),
      onTap: gone
          ? null
          : () => context.push(AppRoutes.traveler(uid, asCustomer: !traveler)),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 2, bottom: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
