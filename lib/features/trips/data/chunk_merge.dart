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
