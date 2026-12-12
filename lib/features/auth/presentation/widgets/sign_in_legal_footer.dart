import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'auth_legal_text.dart';
import 'auth_styles.dart';

class SignInLegalFooter extends StatelessWidget {
  const SignInLegalFooter({
    required this.onTerms,
    required this.onPrivacy,
    super.key,
  });
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(32.0.w, 40.0.hMax, 32.0.w, 36.0.hMax),
    child: AuthLegalText(
      prefix: context.l10n.sign_in_legal_prefix,
      onTerms: onTerms,
      onPrivacy: onPrivacy,
      textAlign: TextAlign.center,
      style: AuthStyles.text(
        context,
        AppTypography.legal,
        color: context.colors.muted,
      ),
    ),
  );
}
