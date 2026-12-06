import 'package:app_links/app_links.dart';
import 'package:injectable/injectable.dart';

/// Features subscribe and map allowlisted paths to typed AutoRoute routes.
/// Native URL schemes/associated domains must be configured for actual One11 URLs.
@lazySingleton
class AppLinksUtils {
  AppLinksUtils(this._links);
  final AppLinks _links;
  Future<Uri?> initialLink() => _links.getInitialLink();
  Stream<Uri> get links => _links.uriLinkStream;
}
