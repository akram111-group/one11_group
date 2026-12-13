import 'package:injectable/injectable.dart';
import '../../../../core/utils/launcher_utils.dart';

enum SupportContact {
  call,
  whatsapp,
  email,
  directions,
  facebook,
  instagram,
  tiktok,
  x,
  telegram,
  youtube,
}

enum SupportLinkResult { opened, notConfigured, failed }

@lazySingleton
class SupportContactConfig {
  SupportContactConfig() : this.configured();
  SupportContactConfig.configured({
    this.phone = '+97143851115',
    this.email = 'info@111group.ae',
    Map<SupportContact, Uri> links = const {},
  }) : links = Map.unmodifiable(links);
  final String phone, email;
  final Map<SupportContact, Uri> links;
  Uri get directions => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': 'No. 1201, SIT Tower, Silicon Oasis, Dubai, UAE',
  });
}

@lazySingleton
class SupportContactActions {
  SupportContactActions(this._config, this._launcher);
  final SupportContactConfig _config;
  final LauncherUtils _launcher;
  Future<SupportLinkResult> open(SupportContact contact) async {
    try {
      final bool opened;
      if (contact == SupportContact.call) {
        opened = await _launcher.call(_config.phone);
      } else if (contact == SupportContact.email) {
        opened = await _launcher.email(_config.email);
      } else {
        final link = contact == SupportContact.directions
            ? _config.directions
            : _config.links[contact];
        if (link == null) return SupportLinkResult.notConfigured;
        if (!['https', 'http'].contains(link.scheme) || link.host.isEmpty) {
          return SupportLinkResult.failed;
        }
        opened = await _launcher.openWebsite(link);
      }
      return opened ? SupportLinkResult.opened : SupportLinkResult.failed;
    } on Exception {
      return SupportLinkResult.failed;
    }
  }
}
