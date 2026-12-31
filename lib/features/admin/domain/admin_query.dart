/// The lists of the dashboard. `name` is the `kind` of the callable.
enum AdminListKind {
  /// People an admin should look at (Phase 10, D2).
  signals(<String>['open', 'looked']),
  reports(<String>['open', 'resolved', 'dismissed'], byPerson: true),
  problems(<String>['open', 'resolved']),
  users(<String>['suspended']),
  trips(<String>[
    'published',
    'active',
    'completed',
    'cancelled',
    'expired',
  ], byPerson: true),
  requests(<String>[
    'submitted',
    'reviewing',
    'negotiating',
    'quote_accepted',
    'traveler_accepted',
    'shopping',
    'item_purchased',
    'ready_for_handover',
    'delivered',
    'customer_confirmed',
    'disputed',
    'completed',
    'rejected',
    'cancelled',
    'expired',
  ], byPerson: true),
  support(<String>['waiting', 'answered', 'closed']),
  identity(<String>['pending', 'approved', 'rejected', 'revoked']),
  log(<String>[], byPerson: true);

  const AdminListKind(this.statuses, {this.byPerson = false});

  final List<String> statuses;

  /// The server can list the entries of one person.
  final bool byPerson;

  /// Queues open on the work that waits.
  String? get firstStatus => switch (this) {
    signals || reports || problems || support || identity => statuses.first,
    users || trips || requests || log => null,
  };
}

/// What a list shows. A record: equal filters share one loaded list.
typedef AdminQuery = ({
  AdminListKind kind,
  String? status,
  String? userId,
  int? from,
  int? to,
  String? search,
});

/// The pages. `name` is the `kind` of adminGet.
enum AdminPageKind {
  report,
  problem,
  request,
  support,
  identity,
  user,
  trip,
  settings,
}

typedef AdminPageKey = ({AdminPageKind kind, String id});

/// Where a photo comes from (`wire` is the `kind` of adminGetPhoto).
enum AdminPhotoKind {
  report('report'),
  problem('problem'),
  problemAtDeletion('problem_at_deletion'),
  item('item'),
  profile('profile');

  const AdminPhotoKind(this.wire);
  final String wire;
}
