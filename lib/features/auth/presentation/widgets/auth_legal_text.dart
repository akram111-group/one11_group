import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../../injection.dart';

Future<void> openAuthPrivacyPolicy(BuildContext context) async {
  final uri = Uri.https('app.111group.ae', '/privacy-policy');
  try {
    if (await getIt<LauncherUtils>().openWebsite(uri)) return;
  } on Exception {
    // The device may not have a browser available.
  }
  if (context.mounted) {
    getIt<NavigationService>().showMessage(
      context.l10n.page_unavailable_message,
    );
  }
}

/// Independent link semantics work both in a footer and beside a checkbox.
class AuthLegalText extends StatefulWidget {
  const AuthLegalText({
    required this.prefix,
    required this.style,
    required this.onTerms,
    required this.onPrivacy,
    this.textAlign = TextAlign.start,
    this.emphasizeLinks = false,
    super.key,
  });
  final String prefix;
  final TextStyle style;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final TextAlign textAlign;
  final bool emphasizeLinks;

  @override
  State<AuthLegalText> createState() => _AuthLegalTextState();
}

class _AuthLegalTextState extends State<AuthLegalText> {
  late final _terms = TapGestureRecognizer()..onTap = () => widget.onTerms();
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => widget.onPrivacy();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = TextStyle(
      decoration: TextDecoration.underline,
      fontWeight: widget.emphasizeLinks ? FontWeight.w600 : null,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: widget.prefix),
          TextSpan(
            text: context.l10n.terms_of_service,
            style: link,
            recognizer: _terms,
          ),
          TextSpan(text: context.l10n.sign_in_legal_and),
          TextSpan(
            text: context.l10n.privacy_policy,
            style: link,
            recognizer: _privacy,
          ),
          TextSpan(text: context.l10n.sign_in_legal_end),
        ],
      ),
      textAlign: widget.textAlign,
      style: widget.style,
    );
  }
}
