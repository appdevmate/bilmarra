import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../data/support_repository.dart';
import '../domain/support_request.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => FirebaseSupportRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
  ),
);

/// The user's own questions, newest first. Empty for guests.
final mySupportRequestsProvider =
    StreamProvider.autoDispose<List<SupportRequest>>((ref) {
      final String? uid = ref.watch(currentUidProvider);
      if (uid == null) {
        return Stream<List<SupportRequest>>.value(const <SupportRequest>[]);
      }
      return ref.watch(supportRepositoryProvider).watchMine(uid);
    });

final supportRequestProvider = StreamProvider.autoDispose
    .family<SupportRequest?, String>((ref, String id) {
      ref.watch(currentUidProvider);
      return ref.watch(supportRepositoryProvider).watch(id);
    });

final supportMessagesProvider = StreamProvider.autoDispose
    .family<List<SupportMessage>, String>((ref, String id) {
      ref.watch(currentUidProvider);
      return ref.watch(supportRepositoryProvider).watchMessages(id);
    });
