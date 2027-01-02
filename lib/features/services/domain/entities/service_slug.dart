/// Only these two identifiers represent the same service. Labels are not unique.
abstract final class ServiceSlug {
  static const estate = 'real-estate';
  static const estateAlias = 'real-state-2';

  static final _pattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
  static bool valid(String value) =>
      value != 'category' && _pattern.hasMatch(value);

  /// Prefer the actual listing, even if it arrives on a later search page.
  /// If a category or assignment only returns the alias, keep it accessible.
  static List<T> distinct<T>(Iterable<T> items, String Function(T) slug) {
    final hasEstate = items.any((item) => slug(item) == estate);
    return List.unmodifiable(
      items.where((item) => !hasEstate || slug(item) != estateAlias),
    );
  }
}
