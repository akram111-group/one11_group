import 'package:injectable/injectable.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../cms/domain/public_cms_repository.dart';

enum SupportContact {
  call,
  whatsapp,
  whatsappChannel,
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
  factory SupportContactConfig.fromFooter(FooterContacts contacts) =>
      SupportContactConfig.configured(
        email: contacts.email ?? '',
        links: {
          if (contacts.whatsapp case final phone?)
            SupportContact.whatsapp: Uri.https('wa.me', '/$phone'),
          for (final contact in SupportContact.values)
            contact:
                ?contacts.socials[contact == SupportContact.whatsappChannel
                    ? 'whatsapp_channel'
                    : contact.name],
        },
      );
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
  Future<SupportLinkResult> open(
    SupportContact contact, {
    SupportContactConfig? config,
  }) async {
    final current = config ?? _config;
    try {
      final bool opened;
      if (contact == SupportContact.call) {
        opened = await _launcher.call(current.phone);
      } else if (contact == SupportContact.email) {
        if (current.email.isEmpty) return SupportLinkResult.notConfigured;
        opened = await _launcher.email(current.email);
      } else {
        final link = contact == SupportContact.directions
            ? current.directions
            : current.links[contact];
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
