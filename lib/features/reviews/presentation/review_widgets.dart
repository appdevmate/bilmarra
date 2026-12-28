import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../orders/application/orders_providers.dart' show momentProvider;
import '../../orders/domain/order.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../application/reviews_providers.dart';
import '../domain/review.dart';

/// When the 7 days to review [o] are over. Null: the order is not completed.
DateTime? reviewDeadline(Order o) =>
    o.status != OrderStatus.completed || o.closedAt == null
    ? null
    : o.closedAt!.add(const Duration(days: ReviewRules.openDays));

/// Five stars, [count] of them filled. Read as "4 of 5".
class StarRow extends StatelessWidget {
  const StarRow({required this.count, this.size = 18, super.key});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      label: AppLocalizations.of(context).reviewStars(count),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 1; i <= ReviewRules.stars; i++)
            Icon(
              i <= count ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: i <= count ? AppColors.accent : colors.outline,
            ),
        ],
      ),
    );
  }
}

/// One line of the form: a name and five stars to tap (48 px each).
class StarInput extends StatelessWidget {
  const StarInput({
    required this.name,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String name;

  /// 0: not chosen yet.
  final int value;

  /// Null while the review is being sent.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ExcludeSemantics(child: Text(name, style: theme.textTheme.bodyLarge)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 1; i <= ReviewRules.stars; i++)
                Semantics(
                  button: true,
                  enabled: onChanged != null,
                  inMutuallyExclusiveGroup: true,
                  checked: value == i,
                  label: l10n.reviewStarsFor(name, i),
                  onTap: onChanged == null ? null : () => onChanged!(i),
                  excludeSemantics: true,
                  child: InkResponse(
                    radius: 24,
                    onTap: onChanged == null ? null : () => onChanged!(i),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        i <= value
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 32,
                        color: i <= value
                            ? AppColors.accent
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Trusted traveler" (SPEC 6, Level 3): a small mark, or a label that
/// explains itself when tapped. The backend decides who has it.
class TrustedBadge extends StatelessWidget {
  const TrustedBadge({this.withLabel = false, super.key});

  final bool withLabel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (!withLabel) {
      return Tooltip(
        message: l10n.trustedTraveler,
        child: Semantics(
          label: l10n.trustedTraveler,
          excludeSemantics: true,
          child: Icon(Icons.workspace_premium, color: colors.primary, size: 22),
        ),
      );
    }
    return ActionChip(
      avatar: Icon(Icons.workspace_premium, color: colors.primary),
      label: Text(l10n.trustedTraveler),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (BuildContext dialog) => AlertDialog(
          icon: Icon(Icons.workspace_premium, color: colors.primary),
          title: Text(l10n.trustedTraveler),
          content: SingleChildScrollView(child: Text(l10n.trustedTravelerBody)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(l10n.ok),
            ),
          ],
        ),
      ),
    );
  }
}

/// One review: who, stars, when, the text and the single scores.
class ReviewTile extends StatelessWidget {
  const ReviewTile({required this.review, this.onReport, super.key});

  final Review review;

  /// Null: no report button (the user's own review).
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Review r = review;
    final String name = r.fromName ?? l10n.requestDeletedUser;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ProfileAvatar(name: name, photoPath: r.fromPhotoPath, radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: <Widget>[
                Text(name, style: theme.textTheme.titleSmall),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    StarRow(count: r.overall),
                    if (r.publishedAt != null)
                      Text(
                        Formatters.date(context, r.publishedAt!),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
                if (r.text != null) Text(r.text!),
                Text(
                  <String>[
                    for (final ReviewScore s in ReviewScore.values)
                      if (s != ReviewScore.overall)
                        l10n.reviewStarsFor(
                          l10n.reviewScoreName(s.name),
                          r.scores[s] ?? 0,
                        ),
                  ].reduce(l10n.joinDot),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (onReport != null)
            IconButton(
              tooltip: l10n.reviewReport,
              icon: const Icon(Icons.flag_outlined),
              onPressed: onReport,
            ),
        ],
      ),
    );
  }
}

/// The review part of a completed order: asks for one, or says where it is.
class OrderReviewCard extends ConsumerWidget {
  const OrderReviewCard({required this.order, required this.role, super.key});

  final Order order;
  final RequestRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime? until = reviewDeadline(order);
    if (until == null) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    ref.watch(momentProvider(until));
    final bool open = ref.watch(clockProvider)().isBefore(until);
    final OrderReviewKey key = (orderId: order.id, me: role);
    final AsyncValue<Review?> mine = ref.watch(myReviewProvider(key));
    final bool theirs = ref.watch(otherReviewProvider(key)).value != null;
    void go() => context.push(AppRoutes.orderReview(order.id));

    final (String text, String? button, bool main) = switch (mine) {
      AsyncData(value: final Review r) when r.state == ReviewState.waiting => (
        l10n.reviewSaved(Formatters.date(context, r.revealAt ?? until)),
        null,
        false,
      ),
      AsyncData(value: Review()) => (
        theirs ? l10n.reviewPublished : l10n.reviewSavedShort,
        l10n.reviewSee,
        false,
      ),
      AsyncData() when open => (
        l10n.reviewUntil(Formatters.date(context, until)),
        l10n.reviewLeave,
        true,
      ),
      AsyncData() => (
        l10n.reviewTimeOver,
        theirs ? l10n.reviewSee : null,
        false,
      ),
      AsyncError() => (l10n.errorGeneric, l10n.retry, false),
      _ => ('', null, false),
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.star_rounded, color: AppColors.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.reviewAskTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (text.isEmpty) const LinearProgressIndicator() else Text(text),
            if (button != null)
              main
                  ? FilledButton(onPressed: go, child: Text(button))
                  : OutlinedButton(
                      onPressed: mine.hasError
                          ? () => ref.invalidate(myReviewProvider(key))
                          : go,
                      child: Text(button),
                    ),
          ],
        ),
      ),
    );
  }
}

/// Loads the next page of a list, or tries again.
class LoadMoreButton extends StatelessWidget {
  const LoadMoreButton({
    required this.busy,
    required this.onPressed,
    super.key,
  });

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => BusyButton(
    label: AppLocalizations.of(context).loadMore,
    outlined: true,
    busy: busy,
    onPressed: onPressed,
  );
}
