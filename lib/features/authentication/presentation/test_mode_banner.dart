import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../application/auth_providers.dart';

/// Shows the "test server" banner (with spacing below) while the app runs
/// on the Firebase emulators. Nothing in a real project.
class TestModeBanner extends ConsumerWidget {
  const TestModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(authRepositoryProvider).usesTestAccounts) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsetsDirectional.only(bottom: 16),
      child: TestServerBanner(),
    );
  }
}
