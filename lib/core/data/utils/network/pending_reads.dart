/// Shares overlapping public reads within a repository. Completed responses
/// (including failures) are never reused by a later refresh.
class PendingReads<K, T> {
  final _pending = <K, Future<T>>{};

  Future<T> run(K key, Future<T> Function() read) => _pending.putIfAbsent(
    key,
    () => read().whenComplete(() {
      _pending.remove(key);
    }),
  );
}
