import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../../injection.dart';
import '../../domain/entities/visa_requirements.dart';
import '../../domain/entities/visa_selection.dart';
import '../widgets/visa_requirement_section.dart';
import '../widgets/visa_result_header.dart';
import '../widgets/visa_styles.dart';

@RoutePage()
class VisaRequirementsScreen extends StatefulWidget {
  const VisaRequirementsScreen({
    required this.request,
    required this.requirements,
    this.onApply,
    super.key,
  });
  final VisaCheckRequest request;
  final VisaRequirements requirements;
  final ValueChanged<VisaCheckRequest>? onApply;
  @override
  State<VisaRequirementsScreen> createState() => _VisaRequirementsScreenState();
}

class _VisaRequirementsScreenState extends State<VisaRequirementsScreen> {
  bool _sharing = false, _openingLink = false;
  bool _openingSupport = false;

  Future<void> _apply() async {
    if (widget.onApply case final callback?) {
      callback(widget.request);
      return;
    }
    if (_openingSupport) return;
    _openingSupport = true;
    try {
      await context.router.root.push(AppRouter.visaHelp);
    } finally {
      _openingSupport = false;
    }
  }

  void _failure() {
    if (mounted) {
      getIt<NavigationService>().showMessage(
        context.l10n.something_went_wrong_message,
      );
    }
  }

  String _shareText(VisaRequirements data) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return [
      if (data.isReference) context.l10n.visa_preview_share,
      context.l10n.visa_route_summary(
        widget.request.passport.label(rtl),
        widget.request.destination.label(rtl),
      ),
      if (widget.request.residencyPermit case final permit?)
        '${context.l10n.visa_residency}: ${permit.label(rtl)}',
      data.title.label(rtl),
      data.description.label(rtl),
      for (final section in data.sections) ...[
        section.title.label(rtl),
        for (final item in section.items) ...[
          if (item.title.label(rtl) != section.title.label(rtl))
            item.title.label(rtl),
          item.description.label(rtl),
          if (item.link != null &&
              !item.description.label(rtl).contains(item.link.toString()))
            item.link.toString(),
        ],
      ],
      data.attribution.label(rtl),
    ].join('\n\n');
  }

  Future<void> _share(BuildContext anchor, VisaRequirements data) async {
    if (_sharing) return;
    final text = _shareText(data);
    setState(() => _sharing = true);
    try {
      await getIt<AppShareUtils>().shareText(anchor, text);
    } on Exception {
      _failure();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _open(Uri link) async {
    if (_openingLink) return;
    if (!['https', 'http'].contains(link.scheme) || link.host.isEmpty) {
      _failure();
      return;
    }
    setState(() => _openingLink = true);
    try {
      if (!await getIt<LauncherUtils>().openWebsite(link)) _failure();
    } on Exception {
      _failure();
    } finally {
      if (mounted) setState(() => _openingLink = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final requirements = widget.requirements;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final light = context.theme.brightness == Brightness.light;
    final background = light ? context.colors.gray100 : context.colors.surface;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: context.colors.blackAlpha0,
            systemNavigationBarColor: background,
            systemNavigationBarIconBrightness: light
                ? Brightness.dark
                : Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: CustomScrollView(
                key: const ValueKey('visa-results-scroll'),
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
                        VisaResultHeader(
                          onBack: () => context.router.maybePop(),
                          onShare: _sharing
                              ? null
                              : (anchor) => _share(anchor, requirements),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            24.0.wMin,
                            20.0.hMax,
                            24.0.wMin,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              VisaRouteSummary(request: widget.request),
                              SizedBox(height: 8.0.hMax),
                              Semantics(
                                header: true,
                                child: Text(
                                  requirements.title.label(rtl),
                                  style: VisaStyles.text(
                                    context,
                                    AppTypography.visaResultTitle,
                                  ),
                                ),
                              ),
                              SizedBox(height: 6.0.hMax),
                              Text(
                                requirements.description.label(rtl),
                                style: VisaStyles.text(
                                  context,
                                  AppTypography.accountDetailsDescription,
                                  color: context.colors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            20.0.wMin,
                            24.0.hMax,
                            20.0.wMin,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final section in requirements.sections) ...[
                                if (section != requirements.sections.first)
                                  SizedBox(height: 12.0.hMax),
                                VisaRequirementSectionCard(
                                  section: section,
                                  onLink: _openingLink ? null : _open,
                                ),
                              ],
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  4.0.wMin,
                                  16.0.hMax,
                                  4.0.wMin,
                                  0,
                                ),
                                child: Text(
                                  requirements.attribution.label(rtl),
                                  style: VisaStyles.text(
                                    context,
                                    AppTypography.calculatorResultDisclaimer,
                                    color: VisaStyles.resultMuted(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            20.0.wMin,
                            24.0.hMax,
                            20.0.wMin,
                            math.max(
                              0,
                              36.0.hMax -
                                  MediaQuery.viewPaddingOf(context).bottom,
                            ),
                          ),
                          child: ElevatedButton(
                            key: const ValueKey('visa-help-apply'),
                            onPressed: _apply,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.gold500,
                              foregroundColor: context.colors.brown950,
                              minimumSize: Size.fromHeight(56.0.hMax),
                              padding: EdgeInsets.symmetric(
                                horizontal: 24.0.wMin,
                                vertical: 15.0.hMax,
                              ),
                              elevation: 0,
                              shape: const StadiumBorder(),
                              textStyle: VisaStyles.text(
                                context,
                                AppTypography.button,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(context.l10n.visa_help_apply),
                                ),
                                SizedBox(width: 8.0.wMin),
                                VisaStyles.icon(
                                  context,
                                  Assets.icons.svg.visa.applyHelp,
                                  size: 22,
                                  color: context.colors.brown950,
                                  directional: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
