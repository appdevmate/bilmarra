import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../data/invites_repository.dart';

final invitesRepositoryProvider = Provider<InvitesRepository>(
  (ref) => FirebaseInvitesRepository(ref.watch(functionsProvider)),
);

/// No automatic retry: the backend limits the calls, and "switched off" is a
/// final answer. The page has a "Try again" button.
final myInviteProvider = FutureProvider.autoDispose<InviteInfo>((ref) {
  ref.watch(currentUidProvider);
  return ref.watch(invitesRepositoryProvider).myInvite();
}, retry: (_, _) => null);
