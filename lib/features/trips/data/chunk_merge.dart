/// Merges pages from several queries that are each already sorted
/// (ADR 0006: place ids split into chunks of 15). Pure, unit tested.
library;

/// Result of [mergeSortedChunks].
class ChunkMerge<T> {
  const ChunkMerge({required this.items, required this.takenPerChunk});

  /// The merged page, in order, at most the limit.
  final List<T> items;

  /// How many items were used from the start of each chunk. The next page
  /// of chunk i starts after its item number `takenPerChunk[i]`.
  final List<int> takenPerChunk;
}

/// Takes the first [limit] items, in [compare] order, from [chunks] (each
/// sorted by [compare]). Items are taken from the front of each chunk only,
/// so every chunk can continue from where it stopped.
ChunkMerge<T> mergeSortedChunks<T>(
  List<List<T>> chunks,
  int limit,
  int Function(T a, T b) compare,
) {
  final List<int> taken = List<int>.filled(chunks.length, 0);
  final List<T> items = <T>[];
  while (items.length < limit) {
    int best = -1;
    for (int i = 0; i < chunks.length; i++) {
      if (taken[i] >= chunks[i].length) continue;
      if (best == -1 ||
          compare(chunks[i][taken[i]], chunks[best][taken[best]]) < 0) {
        best = i;
      }
    }
    if (best == -1) break;
    items.add(chunks[best][taken[best]]);
    taken[best]++;
  }
  return ChunkMerge<T>(items: items, takenPerChunk: taken);
}

/// Whether chunk can have more items after this page: it returned a full
/// fetch, or not all of what it returned was used.
bool chunkHasMore({
  required int fetched,
  required int taken,
  required int fetchLimit,
}) => taken < fetched || fetched >= fetchLimit;

/// One chunk's position: its ids, the last item used, and whether it has
/// no more items.
class ChunkCursor<D> {
  const ChunkCursor(this.ids, {this.after, this.done = false});

  final List<String> ids;
  final D? after;
  final bool done;
}

/// One merged page and the cursors for the next one (null: the end).
class ChunkedPage<D> {
  const ChunkedPage({required this.items, this.next});

  final List<D> items;
  final List<ChunkCursor<D>>? next;
}

/// Splits [ids] into chunks of [chunkSize], at most [maxIds] ids in all.
List<ChunkCursor<D>> firstChunkCursors<D>(
  List<String> ids, {
  required int chunkSize,
  required int maxIds,
}) {
  final List<String> used = ids.take(maxIds).toList();
  return <ChunkCursor<D>>[
    for (int i = 0; i < used.length; i += chunkSize)
      ChunkCursor<D>(used.sublist(i, (i + chunkSize).clamp(0, used.length))),
  ];
}

/// Fetches one page across all chunks: each chunk that is not done is
/// fetched after its own cursor with [fetch], the results are merged in
/// [compare] order, and each chunk's cursor moves to the last item used.
/// [fetch] must return items in [compare] order. Pure apart from [fetch]:
/// unit tested with an in-memory fetch.
Future<ChunkedPage<D>> fetchChunkedPage<D>(
  List<ChunkCursor<D>> cursors,
  int limit,
  Future<List<D>> Function(List<String> ids, D? after, int limit) fetch,
  int Function(D a, D b) compare,
) async {
  final List<List<D>> fetched = await Future.wait(<Future<List<D>>>[
    for (final ChunkCursor<D> c in cursors)
      c.done ? Future<List<D>>.value(<D>[]) : fetch(c.ids, c.after, limit),
  ]);
  final ChunkMerge<D> merged = mergeSortedChunks(fetched, limit, compare);
  final List<ChunkCursor<D>> next = <ChunkCursor<D>>[
    for (int i = 0; i < cursors.length; i++)
      cursors[i].done
          ? cursors[i]
          : ChunkCursor<D>(
              cursors[i].ids,
              after: merged.takenPerChunk[i] > 0
                  ? fetched[i][merged.takenPerChunk[i] - 1]
                  : cursors[i].after,
              done: !chunkHasMore(
                fetched: fetched[i].length,
                taken: merged.takenPerChunk[i],
                fetchLimit: limit,
              ),
            ),
  ];
  return ChunkedPage<D>(
    items: merged.items,
    next: next.every((ChunkCursor<D> c) => c.done)
        ? null
        : List<ChunkCursor<D>>.unmodifiable(next),
  );
}
