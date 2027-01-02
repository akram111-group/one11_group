import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'account_styles.dart';
import 'personal_details_styles.dart';

class AccountEditorScaffold extends StatelessWidget {
  const AccountEditorScaffold({
    required this.body,
    required this.onBack,
    this.footer,
    this.title,
    this.description,
    this.headerGap = 24,
    this.descriptionGap = 8,
    this.bodyGap = 28,
    this.footerGap = 24,
    this.bottomGap = 36,
    this.backLabel,
    this.backButtonKey,
    this.backIcon,
    this.backInset = 20,
    super.key,
  });
  final String? title, description, backLabel;
  final Key? backButtonKey;
  final Widget? backIcon;
  final double backInset;
  final double headerGap, descriptionGap, bodyGap, footerGap, bottomGap;
  final Widget body;
  final Widget? footer;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) {
    final subtitle =
        description ??
        (title == null ? context.l10n.details_description : null);
    final overlay = context.theme.brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: context.colors.blackAlpha0,
        systemNavigationBarColor: context.colors.surface,
        systemNavigationBarIconBrightness:
            context.theme.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: CustomScrollView(
                key: const ValueKey('account-editor-scroll'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: math.max(
                            0,
                            35.5.hMax - MediaQuery.viewPaddingOf(context).top,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: backInset.wMin,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: IconButton(
                              key:
                                  backButtonKey ??
                                  const ValueKey('details-back'),
                              tooltip: backLabel ?? context.l10n.details_back,
                              onPressed: onBack,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              padding: EdgeInsets.all(4.0.wMin),
                              icon: Container(
                                width: 40.0.wMin,
                                height: 40.0.wMin,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: context.colors.accountCardSurface,
                                  shape: BoxShape.circle,
                                ),
                                child:
                                    backIcon ??
                                    PersonalDetailsStyles.icon(
                                      context,
                                      Assets.icons.svg.accountDetails.back,
                                      directional: true,
                                      color: context.colors.onSurface,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            24.0.wMin,
                            headerGap.hMax,
                            24.0.wMin,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title ??
                                      context.l10n.account_personal_details,
                                  style: AccountStyles.text(
                                    context,
                                    AppTypography.accountDetailsTitle,
                                  ),
                                ),
                              ),
                              if (subtitle != null) ...[
                                SizedBox(height: descriptionGap.hMax),
                                Text(
                                  subtitle,
                                  style: AccountStyles.text(
                                    context,
                                    AppTypography.accountDetailsDescription,
                                    color: context.colors.secondaryText,
                                  ),
                                ),
                              ],
                              if (body is! BaseErrorWidget) ...[
                                SizedBox(height: bodyGap.hMax),
                                body,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (body is BaseErrorWidget)
                    SliverFillRemaining(hasScrollBody: false, child: body)
                  else
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            24.0.wMin,
                            footerGap.hMax,
                            24.0.wMin,
                            math.max(
                              0,
                              bottomGap.hMax -
                                  MediaQuery.viewPaddingOf(context).bottom,
                            ),
                          ),
                          child: footer ?? const SizedBox.shrink(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
