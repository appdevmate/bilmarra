import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/admin/application/admin_providers.dart';
import 'package:bilmarra/features/admin/data/admin_auth_repository.dart';
import 'package:bilmarra/features/admin/data/admin_repository.dart';
import 'package:bilmarra/features/admin/domain/admin_command.dart';
import 'package:bilmarra/features/admin/domain/admin_data.dart';
import 'package:bilmarra/features/admin/domain/admin_failure.dart';
import 'package:bilmarra/features/admin/domain/admin_query.dart';
import 'package:bilmarra/features/admin/presentation/admin_app.dart';
import 'package:bilmarra/shared/utils/formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAdminAuth implements AdminAuthRepository {
  FakeAdminAuth({this.admin = 'admin@bilmarra.test'});

  String? admin;
  AdminFailure? failure;

  /// Told when the person signs out.
  void Function()? onSignOut;
  final StreamController<String?> _changes =
      StreamController<String?>.broadcast();

  @override
  Stream<String?> watchAdmin() async* {
    yield admin;
    yield* _changes.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (failure != null) throw failure!;
    _changes.add(admin = email.trim());
  }

  @override
  Future<void> signOut() async {
    onSignOut?.call();
    _changes.add(admin = null);
  }
}

/// 14 Dec 2026, 22:30 UTC: the next day in Qatar.
final int _at = DateTime.utc(2026, 12, 14, 22, 30).millisecondsSinceEpoch;

Map<String, Object?> person(
  String uid,
  String name, {
  bool suspended = false,
  bool deleted = false,
}) => <String, Object?>{
  'uid': uid,
  'displayName': deleted ? null : name,
  'deleted': deleted,
  'suspended': suspended,
  'verificationLevel': 1,
  'createdAt': _at,
};

/// The same shapes as functions/src/admin_read.ts.
class FakeAdmin implements AdminRepository {
  AdminFailure? readFailure;
  AdminFailure? runFailure;

  /// Holds commands until completed (to see the loader).
  Completer<void>? gate;

  final List<AdminQuery> queries = <AdminQuery>[];
  final List<AdminPageKey> pages = <AdminPageKey>[];
  final List<AdminCommand> commands = <AdminCommand>[];
  final List<String> privateLooks = <String>[];
  bool secondPage = false;

  /// Replaces fields of the rows.
  Map<String, Object?> changeRow = <String, Object?>{};

  /// Replaces fields of a page.
  Map<String, Object?> change = <String, Object?>{};

  @override
  Future<AdminData> overview(int days) async {
    if (readFailure != null) throw readFailure!;
    final int step = 86400000 * (days == 90 ? 7 : 1);
    return AdminData(<String, Object?>{
      'days': days,
      'totalUsers': 1234,
      'activeTravelers': 7,
      'openTrips': 3,
      'newTrips': 5,
      'completedOrders': 4,
      'joinedByInvite': 2,
      'newUsers': <Object?>[
        for (int i = 0; i < 7; i++)
          <String, Object?>{
            'from': _at + i * step,
            'to': _at + (i + 1) * step,
            'count': i,
          },
      ],
      'waiting': <String, Object?>{
        'problems': <String, Object?>{'count': 2, 'oldestAt': _at},
        'reports': <String, Object?>{'count': 0, 'oldestAt': null},
        'support': <String, Object?>{'count': 1, 'oldestAt': _at},
        'identity': <String, Object?>{'count': 0, 'oldestAt': null},
        'signals': <String, Object?>{'count': 3, 'oldestAt': _at},
      },
    });
  }

  static const Map<String, Object?> _names = <String, Object?>{
    't1': 'Khalid',
    'c1': 'سارة',
  };

  static final Map<AdminListKind, Map<String, Object?>> rows =
      <AdminListKind, Map<String, Object?>>{
        AdminListKind.signals: <String, Object?>{
          'id': 't1',
          'uid': 't1',
          'status': 'open',
          'signals': <Object?>[
            <String, Object?>{'kind': 'reported', 'count': 3, 'of': null},
            <String, Object?>{'kind': 'cancelled', 'count': 5, 'of': 6},
          ],
          'lookedAt': null,
        },
        AdminListKind.reports: <String, Object?>{
          'id': 'r1',
          'targetType': 'user',
          'targetId': 't1',
          'reason': 'scam',
          'source': 'person',
          'reportedUid': 't1',
          'status': 'open',
        },
        AdminListKind.problems: <String, Object?>{
          'id': 'p1',
          'orderId': 'o1',
          'customerId': 'c1',
          'travelerId': 't1',
          'reason': 'wrong_item',
          'status': 'open',
        },
        AdminListKind.users: <String, Object?>{
          'id': 't1',
          'displayName': 'Khalid',
          'city': 'doha',
          'verificationLevel': 1,
          'suspended': false,
        },
        AdminListKind.trips: <String, Object?>{
          'id': 'trip1',
          'travelerId': 't1',
          'placeName': <String, Object?>{'ar': 'فيلاجيو', 'en': 'Villaggio'},
          'departureAt': _at,
          'status': 'published',
        },
        AdminListKind.requests: _request,
        AdminListKind.support: <String, Object?>{
          'id': 's1',
          'uid': 'c1',
          'topic': 'account',
          'status': 'waiting',
        },
        AdminListKind.identity: <String, Object?>{
          'id': 'c1',
          'uid': 'c1',
          'status': 'pending',
        },
        AdminListKind.log: <String, Object?>{
          'id': 'l1',
          'action': 'suspend',
          'target': 'users/gone',
          'targetUids': <Object?>['gone'],
          'before': 'active',
          'after': 'suspended',
          'reason': 'scam',
          'note': 'Two reports',
        },
      };

  static const Map<String, Object?> _request = <String, Object?>{
    'id': 'o1',
    'itemName': 'Coffee',
    'placeName': <String, Object?>{'ar': 'فيلاجيو', 'en': 'Villaggio'},
    'customerId': 'c1',
    'travelerId': 't1',
    'tripId': 'trip1',
    'status': 'quote_accepted',
    'orderStatus': 'traveler_accepted',
  };

  @override
  Future<AdminData> list(AdminQuery query, {String? cursor}) async {
    queries.add(query);
    if (readFailure != null) throw readFailure!;
    return AdminData(<String, Object?>{
      'rows': <Object?>[
        if (query.status != 'cancelled')
          <String, Object?>{
            ...rows[query.kind]!,
            'at': _at,
            ...changeRow,
            if (cursor != null) 'itemName': 'Tea',
          },
      ],
      if (query.kind != AdminListKind.users) 'names': _names,
      'next': secondPage && cursor == null ? 'cursor1' : null,
    });
  }

  @override
  Future<AdminData> page(AdminPageKey key) async {
    pages.add(key);
    if (readFailure != null) throw readFailure!;
    final Map<String, Object?> item = <String, Object?>{
      'name': 'Coffee',
      'description': 'Medium roast',
      'quantity': 2,
      'estimatedPriceQar': 40,
      'hasPhoto': true,
      'url': 'https://shop.example/coffee',
    };
    final List<Object?> chat = <Object?>[
      <String, Object?>{
        'senderId': 'c1',
        'kind': 'text',
        'text': 'وين الطلب؟',
        'at': _at,
        'photo': null,
      },
      <String, Object?>{
        'senderId': 't1',
        'kind': 'photo',
        'text': null,
        'at': _at,
        'photo': 1,
      },
      <String, Object?>{
        'senderId': 't1',
        'kind': 'phone',
        'text': null,
        'at': _at,
        'photo': null,
      },
    ];
    final Map<String, Object?> data = switch (key.kind) {
      AdminPageKind.report => <String, Object?>{
        'targetType': 'user',
        'targetId': 't1',
        'reason': 'scam',
        'note': 'Asked for money first',
        'words': <Object?>[],
        'source': 'person',
        'status': 'open',
        'createdAt': _at,
        'reporter': person('c1', 'سارة'),
        'reported': person('t1', 'Khalid'),
        'differentReporters': 2,
        'reporterCreatedAt': <Object?>[_at, null],
        'evidence': chat,
        'reviewState': null,
      },
      AdminPageKind.problem => <String, Object?>{
        'orderId': 'o1',
        'status': 'open',
        'byRole': 'customer',
        'reason': 'wrong_item',
        'createdAt': _at,
        'customer': person('c1', 'سارة'),
        'traveler': person('t1', 'Khalid'),
        'customerSide': <String, Object?>{
          'reason': 'wrong_item',
          'note': 'It is tea',
          'at': _at,
        },
        'travelerSide': null,
        'orderStatus': 'disputed',
        'fromStatus': 'item_purchased',
        'agreedFeeQar': 10,
        'item': item,
        'events': <Object?>[
          <String, Object?>{'to': 'disputed', 'byRole': 'customer', 'at': _at},
        ],
        'evidence': chat,
        'evidenceAtDeletion': <Object?>[],
      },
      AdminPageKind.request => <String, Object?>{
        ..._request,
        'createdAt': _at,
        'customer': person('c1', 'سارة'),
        'traveler': person('t1', 'Khalid'),
        'item': item,
        'agreedFeeQar': 10,
        'offers': <Object?>[
          <String, Object?>{
            'byRole': 'customer',
            'feeQar': 10,
            'status': 'accepted',
            'at': _at,
          },
        ],
        'events': <Object?>[],
        'meetingPoint': <String, Object?>{'address': 'Gate 3', 'meetAt': _at},
      },
      AdminPageKind.support => <String, Object?>{
        'topic': 'account',
        'status': 'waiting',
        'orderId': null,
        'createdAt': _at,
        'person': person('c1', 'سارة'),
        'messages': <Object?>[
          <String, Object?>{
            'byRole': 'person',
            'text': 'How do I change my city?',
            'at': _at,
          },
        ],
      },
      AdminPageKind.identity => <String, Object?>{
        'status': 'pending',
        'createdAt': _at,
        'provider': 'mock',
        'person': person('c1', 'سارة'),
      },
      AdminPageKind.user => <String, Object?>{
        'displayName': 'Khalid',
        'bio': 'Weekly trips',
        'city': 'doha',
        'hasPhoto': true,
        'createdAt': _at,
        'verificationLevel': 1,
        'ratingAvg': 4.5,
        'ratingCount': 6,
        'suspended': false,
        'facts': <String, Object?>{
          for (final (int i, String f) in <String>[
            'trips',
            'requestsAsCustomer',
            'requestsAsTraveler',
            'completedOrders',
            'cancelledOrders',
            'problemsOpenedByThem',
            'problemsOpenedByOthers',
            'reports',
            'differentReporters',
            'blockedByOthers',
            'mostOrdersWithOnePerson',
          ].indexed)
            f: 101 + i,
        },
        'signals': rows[AdminListKind.signals]!['signals'],
        'signalStatus': 'open',
        'lookedAt': null,
        'sanctions': <Object?>[],
      },
      AdminPageKind.trip => <String, Object?>{
        ...rows[AdminListKind.trips]!,
        'createdAt': _at,
        'expectedReturnAt': _at,
        'minServiceFeeQar': 10,
        'maxRequests': 4,
        'acceptedRequests': 1,
        'notes': 'Small bags only',
        'traveler': person('t1', 'Khalid'),
        'requests': <Object?>[_request],
        'names': _names,
      },
      AdminPageKind.settings => <String, Object?>{
        'referralEnabled': true,
        'policyVersions': <String, Object?>{'terms': '1'},
        'refuse': <Object?>['drugs'],
        'check': <Object?>['alcohol'],
      },
    };
    return AdminData(<String, Object?>{'id': key.id, ...data, ...change});
  }

  @override
  Future<Uint8List> photo(AdminPhotoKind kind, String id, {int? index}) async {
    privateLooks.add('${kind.wire}/$id/$index');
    if (readFailure != null) throw readFailure!;
    // 1 x 1 pixel.
    return base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9Q'
      'DwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
  }

  @override
  Future<AdminData> contact(String uid) async {
    privateLooks.add('contact/$uid');
    return const AdminData(<String, Object?>{
      'email': 'khalid@example.com',
      'phone': null,
    });
  }

  @override
  Future<void> run(AdminCommand command) async {
    await gate?.future;
    if (runFailure != null) throw runFailure!;
    commands.add(command);
  }
}

/// Opens the dashboard at [location]. Wide PC window by default.
Future<GoRouter> pumpAdmin(
  WidgetTester tester, {
  FakeAdmin? admin,
  FakeAdminAuth? auth,
  String location = '/overview',
  String locale = 'en',
  bool dark = false,
  Size size = const Size(1360, 2400),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{
    PrefKeys.localeCode: locale,
    PrefKeys.themeMode: dark ? 'dark' : 'light',
  });
  Formatters.init();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        adminAuthRepositoryProvider.overrideWithValue(auth ?? FakeAdminAuth()),
        adminRepositoryProvider.overrideWithValue(admin ?? FakeAdmin()),
      ],
      child: const AdminApp(),
    ),
  );
  await tester.pumpAndSettle();
  final GoRouter router = ProviderScope.containerOf(
    tester.element(find.byType(AdminApp)),
  ).read(adminRouterProvider);
  if (location != '/overview') {
    router.go(location);
    await tester.pumpAndSettle();
  }
  return router;
}
