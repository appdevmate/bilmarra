import 'package:bilmarra/features/trips/data/chunk_merge.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simulates the chunked place search (ADR 0006): each chunk is a sorted
/// list on the "server"; pages are fetched with a per-chunk cursor.
List<int> pageThrough(List<List<int>> server, int limit) {
  final List<int> taken = List<int>.filled(server.length, 0);
  final List<bool> done = List<bool>.filled(server.length, false);
  final List<int> all = <int>[];
  for (int guard = 0; guard < 100; guard++) {
    final List<List<int>> fetched = <List<int>>[
      for (int i = 0; i < server.length; i++)
        done[i] ? const <int>[] : server[i].skip(taken[i]).take(limit).toList(),
    ];
    final ChunkMerge<int> page = mergeSortedChunks(
      fetched,
      limit,
      (int a, int b) => a.compareTo(b),
    );
    expect(page.items.length, lessThanOrEqualTo(limit));
    all.addAll(page.items);
    for (int i = 0; i < server.length; i++) {
      if (done[i]) continue;
      taken[i] += page.takenPerChunk[i];
      done[i] = !chunkHasMore(
        fetched: fetched[i].length,
        taken: page.takenPerChunk[i],
        fetchLimit: limit,
      );
    }
    if (done.every((bool d) => d)) break;
  }
  return all;
}

void main() {
  chunkedPagerTests();

  group('mergeSortedChunks', () {
    test('takes the smallest items first, at most the limit', () {
      final ChunkMerge<int> m = mergeSortedChunks(
        <List<int>>[
          <int>[1, 4, 9],
          <int>[2, 3, 10],
        ],
        4,
        (int a, int b) => a.compareTo(b),
      );
      expect(m.items, <int>[1, 2, 3, 4]);
      expect(m.takenPerChunk, <int>[2, 2]);
    });

    test('empty chunks and fewer items than the limit', () {
      final ChunkMerge<int> m = mergeSortedChunks(
        <List<int>>[
          <int>[],
          <int>[5],
        ],
        20,
        (int a, int b) => a.compareTo(b),
      );
      expect(m.items, <int>[5]);
      expect(m.takenPerChunk, <int>[0, 1]);
    });

    test('chunkHasMore: a full fetch or unused items mean more', () {
      expect(chunkHasMore(fetched: 20, taken: 20, fetchLimit: 20), isTrue);
      expect(chunkHasMore(fetched: 7, taken: 3, fetchLimit: 20), isTrue);
      expect(chunkHasMore(fetched: 7, taken: 7, fetchLimit: 20), isFalse);
      expect(chunkHasMore(fetched: 0, taken: 0, fetchLimit: 20), isFalse);
    });
  });

  group('paging two chunks with their own cursors', () {
    test('every item once, in order, across pages', () {
      // 16 to 30 place ids -> 2 chunks; uneven sizes and interleaved order.
      final List<int> a = <int>[for (int i = 0; i < 45; i++) i * 2];
      final List<int> b = <int>[for (int i = 0; i < 12; i++) i * 4 + 1];
      final List<int> all = pageThrough(<List<int>>[a, b], 20);
      expect(all, hasLength(a.length + b.length));
      expect(all.toSet(), hasLength(all.length), reason: 'no duplicates');
      expect(all, orderedEquals(List<int>.of(all)..sort()));
    });

    test('one chunk empty, the other longer than a page', () {
      final List<int> a = <int>[for (int i = 0; i < 41; i++) i];
      expect(pageThrough(<List<int>>[a, <int>[]], 20), a);
    });

    test('exactly one page in total ends paging', () {
      final List<int> all = pageThrough(<List<int>>[
        <int>[1, 3, 5, 7, 9, 11, 13, 15, 17, 19],
        <int>[2, 4, 6, 8, 10, 12, 14, 16, 18, 20],
      ], 20);
      expect(all, <int>[for (int i = 1; i <= 20; i++) i]);
    });
  });
}

/// An in-memory "server" for [fetchChunkedPage]: like Firestore, ordered by
/// time then id, `whereIn` on place, `startAfter` the last item.
typedef Item = ({int time, String id, String place});

int compareItems(Item a, Item b) =>
    a.time != b.time ? a.time.compareTo(b.time) : a.id.compareTo(b.id);

void chunkedPagerTests() {
  group('fetchChunkedPage (the repository paging, with a fake server)', () {
    late List<Item> server;
    late int fetches;

    Future<List<Item>> fetch(List<String> ids, Item? after, int limit) async {
      fetches++;
      return (server.where((Item i) => ids.contains(i.place)).toList()
            ..sort(compareItems))
          .where((Item i) => after == null || compareItems(i, after) > 0)
          .take(limit)
          .toList();
    }

    Future<List<Item>> all(List<String> placeIds) async {
      List<ChunkCursor<Item>>? cursors = firstChunkCursors<Item>(
        placeIds,
        chunkSize: 15,
        maxIds: 30,
      );
      final List<Item> out = <Item>[];
      for (int guard = 0; cursors != null && guard < 50; guard++) {
        final ChunkedPage<Item> page = await fetchChunkedPage<Item>(
          cursors,
          20,
          fetch,
          compareItems,
        );
        expect(page.items.length, lessThanOrEqualTo(20));
        out.addAll(page.items);
        cursors = page.next;
      }
      return out;
    }

    setUp(() => fetches = 0);

    test('20 places, ties on time across chunks: every trip once, '
        'in order', () async {
      final List<String> places = <String>[
        for (int p = 0; p < 20; p++) 'p${p.toString().padLeft(2, '0')}',
      ];
      server = <Item>[
        for (int i = 0; i < 70; i++)
          (
            time: i ~/ 3,
            id: 't${i.toString().padLeft(3, '0')}',
            place: places[i % 20],
          ),
      ];
      final List<Item> got = await all(places);
      expect(got, hasLength(70));
      expect(got.map((Item i) => i.id).toSet(), hasLength(70));
      expect(got, orderedEquals(List<Item>.of(server)..sort(compareItems)));
    });

    test('splits ids into chunks of 15 and caps at 30', () {
      final List<ChunkCursor<Item>> c = firstChunkCursors<Item>(
        <String>[for (int i = 0; i < 40; i++) 'p$i'],
        chunkSize: 15,
        maxIds: 30,
      );
      expect(c.map((ChunkCursor<Item> x) => x.ids.length), <int>[15, 15]);
      expect(c.last.ids.last, 'p29');
    });

    test('a finished chunk is not fetched again', () async {
      final List<String> places = <String>[for (int p = 0; p < 16; p++) 'p$p'];
      // Chunk 2 (only p15) has 1 trip; chunk 1 has 45.
      server = <Item>[
        for (int i = 0; i < 45; i++) (time: i, id: 'a$i', place: 'p${i % 15}'),
        (time: 0, id: 'b0', place: 'p15'),
      ];
      final List<Item> got = await all(places);
      expect(got, hasLength(46));
      // Page 1: 2 fetches; pages 2 and 3: chunk 1 only.
      expect(fetches, 4);
    });

    test('no matches: one page, no cursor', () async {
      server = <Item>[];
      final ChunkedPage<Item> page = await fetchChunkedPage<Item>(
        firstChunkCursors<Item>(
          <String>[for (int i = 0; i < 20; i++) 'p$i'],
          chunkSize: 15,
          maxIds: 30,
        ),
        20,
        fetch,
        compareItems,
      );
      expect(page.items, isEmpty);
      expect(page.next, isNull);
    });
  });
}
