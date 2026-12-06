import 'package:injectable/injectable.dart';
import 'package:url_launcher/url_launcher.dart';

@lazySingleton
class LauncherUtils {
  Future<bool> openWebsite(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      throw ArgumentError.value(uri, 'uri', 'Expected an HTTP(S) link');
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone));
  Future<bool> email(String email, {String? subject}) => launchUrl(
    Uri(
      scheme: 'mailto',
      path: email,
      query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
    ),
  );
}
