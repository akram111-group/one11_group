/// Optional in-memory preview of a public card while its detail request runs.
/// A preview never authorizes a detail action or replaces a failed request.
abstract interface class CataloguePreview<T> {
  T? previewFor(String id);
}
