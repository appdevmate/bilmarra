import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_environment.dart';

/// Firebase SDK instances. Overridden in main.dart after start-up, the same
/// way as sharedPreferencesProvider. Only the data layer reads these;
/// widgets and controllers use repositories.
final firebaseEnvironmentProvider = Provider<FirebaseEnvironment>(
  (ref) => FirebaseEnvironment.fromDefines(),
);

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => throw UnimplementedError('Override firebaseAuthProvider in main'),
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => throw UnimplementedError('Override firestoreProvider in main'),
);

final functionsProvider = Provider<FirebaseFunctions>(
  (ref) => throw UnimplementedError('Override functionsProvider in main'),
);

final storageProvider = Provider<FirebaseStorage>(
  (ref) => throw UnimplementedError('Override storageProvider in main'),
);
