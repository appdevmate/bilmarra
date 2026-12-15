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
