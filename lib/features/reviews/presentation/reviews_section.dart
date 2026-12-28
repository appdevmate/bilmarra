import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../trips/application/trips_providers.dart'
    show reportRepositoryProvider;
import '../../trips/domain/trip_report.dart';
import '../../trips/presentation/details/report_trip_sheet.dart';
import '../application/reviews_providers.dart';
import '../domain/review.dart';
import 'review_widgets.dart';

/// Reports a published review to our team.
Future<void> reportReview(BuildContext context, WidgetRef ref, Review r) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final bool? sent = await showReportSheet(
    context,
    title: l10n.reviewReport,
    body: l10n.reviewReportBody,
    send: (ReportReason reason, String? note) =>
        ref.read(reportRepositoryProvider).reportReview(r.id, reason, note),
  );
  if (sent ?? false) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.reportSent)));
  }
}

/// Published reviews about a person, as a traveler or as a customer, page by
/// page (SPEC 17). Part of the profile page.
class ReviewsSection extends ConsumerStatefulWidget {
  const ReviewsSection({
    required this.uid,
    this.initialRole = RequestRole.traveler,
    super.key,
  });

  final String uid;
  final RequestRole initialRole;

  @override
  ConsumerState<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<ReviewsSection> {
  late RequestRole _role = widget.initialRole;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? me = ref.watch(currentUidProvider);
    final ReviewListKey key = (uid: widget.uid, role: _role);
    final AsyncValue<ReviewListState> list = ref.watch(reviewListProvider(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.reviewsTitle,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<RequestRole>(
          showSelectedIcon: false,
          segments: <ButtonSegment<RequestRole>>[
            ButtonSegment<RequestRole>(
              value: RequestRole.traveler,
              label: Text(l10n.reviewsAsTraveler),
            ),
            ButtonSegment<RequestRole>(
              value: RequestRole.customer,
              label: Text(l10n.reviewsAsCustomer),
            ),
          ],
          selected: <RequestRole>{_role},
          onSelectionChanged: (Set<RequestRole> s) =>
              setState(() => _role = s.first),
        ),
        const SizedBox(height: 8),
        ...switch (list) {
          AsyncData(value: final ReviewListState s)
              when s.items.isEmpty && !s.hasMore =>
            <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(l10n.reviewsEmpty, textAlign: TextAlign.center),
              ),
            ],
          AsyncData(value: final ReviewListState s) => <Widget>[
            if (s.items.any((Review r) => r.isSample)) const SampleDataBanner(),
            for (final Review r in s.items)
              ReviewTile(
                review: r,
                onReport: r.fromUid == me
                    ? null
                    : () => reportReview(context, ref, r),
              ),
            if (s.moreFailed) InlineError(l10n.reviewsMoreFailed),
            if (s.hasMore)
              LoadMoreButton(
                busy: s.loadingMore,
                onPressed: () =>
                    ref.read(reviewListProvider(key).notifier).loadMore(),
              ),
          ],
          AsyncError() => <Widget>[
            ErrorView(onRetry: () => ref.invalidate(reviewListProvider(key))),
          ],
          _ => const <Widget>[
            Padding(padding: EdgeInsets.all(24), child: LoadingView()),
          ],
        },
      ],
    );
  }
}
