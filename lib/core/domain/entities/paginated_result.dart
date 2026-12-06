/// Repository output independent of the backend's pagination envelope.
class PaginatedResult<T> {
  PaginatedResult({required List<T> items, required this.nextPage})
    : items = List.unmodifiable(items);
  final List<T> items;

  /// Null means there are no further pages.
  final int? nextPage;
}
