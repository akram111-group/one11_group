import 'dart:math' as math;
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/launcher_utils.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../services/domain/entities/service_detail.dart';
import '../../domain/entities/visa_requirements.dart';
import '../../domain/entities/visa_selection.dart';
import '../blocs/visa_requirements_cubit.dart';
import '../widgets/visa_requirement_section.dart';
import '../widgets/visa_result_header.dart';
import '../widgets/visa_styles.dart';

@RoutePage()
class VisaRequirementsScreen extends StatefulWidget {
  const VisaRequirementsScreen({
    required this.request,
    this.onApply,
    super.key,
  });
  final VisaCheckRequest request;
  final ValueChanged<VisaCheckRequest>? onApply;
  @override
  State<VisaRequirementsScreen> createState() => _VisaRequirementsScreenState();
}

class _VisaRequirementsScreenState extends State<VisaRequirementsScreen> {
  bool _sharing = false, _openingLink = false;
  bool _openingApplication = false;

  Future<void> _apply() async {
    if (widget.onApply case final callback?) {
      callback(widget.request);
      return;
    }
    if (_openingApplication) return;
    _openingApplication = true;
    try {
      // The checker's country code is not an application programme ID.
      await context.router.root.push(
        ServiceDetailRoute(slug: PublicService.visaApplication.slug),
      );
    } finally {
      _openingApplication = false;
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
          item.title.label(rtl),
          item.description.label(rtl),
          if (item.link != null) item.link.toString(),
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
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<VisaRequirementsCubit>()..load(widget.request),
    child: BlocConsumer<VisaRequirementsCubit, RequestState<VisaRequirementsOutcome>>(
      listenWhen: (_, state) =>
          state.status == RequestStatus.failure && state.data != null,
      listener: (context, state) => getIt<NavigationService>().showMessage(
        state.failure!.localizedMessage(context),
      ),
      builder: (context, state) {
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final light = context.theme.brightness == Brightness.light;
        final background = light
            ? context.colors.gray100
            : context.colors.surface;
        final data = state.data;
        final requirements = data is VisaRequirements ? data : null;
        final busy = state.status == RequestStatus.loading;
        final failed = data == null && state.status == RequestStatus.failure;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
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
                                35.5.hMax -
                                    MediaQuery.viewPaddingOf(context).top,
                              ),
                            ),
                            VisaResultHeader(
                              onBack: () => context.router.maybePop(),
                              onShare: requirements == null || busy || _sharing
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
                                  Semantics(
                                    excludeSemantics: true,
                                    label: context.l10n.visa_route_summary(
                                      widget.request.passport.label(rtl),
                                      widget.request.destination.label(rtl),
                                    ),
                                    child: Wrap(
                                      spacing: 8.0.wMin,
                                      runSpacing: 4.0.hMax,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '${widget.request.passport.flag} ${widget.request.passport.label(rtl)}',
                                          style: VisaStyles.text(
                                            context,
                                            AppTypography.visaRouteLabel,
                                            color: context
                                                .colors
                                                .accountSupportingText,
                                          ),
                                        ),
                                        VisaStyles.icon(
                                          context,
                                          Assets.icons.svg.visa.flight,
                                          size: 13,
                                          directional: true,
                                        ),
                                        Text(
                                          '${widget.request.destination.flag} ${widget.request.destination.label(rtl)}',
                                          style: VisaStyles.text(
                                            context,
                                            AppTypography.visaRouteLabel,
                                            color: context
                                                .colors
                                                .accountSupportingText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (requirements != null) ...[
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
                                ],
                              ),
                            ),
                            if (!failed) ...[
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  20.0.wMin,
                                  24.0.hMax,
                                  20.0.wMin,
                                  0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (requirements != null) ...[
                                      for (final section
                                          in requirements.sections) ...[
                                        if (section !=
                                            requirements.sections.first)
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
                                            AppTypography
                                                .calculatorResultDisclaimer,
                                            color: context
                                                .colors
                                                .accountSupportingText,
                                          ),
                                        ),
                                      ),
                                    ] else if (data
                                        is VisaRequirementsUnavailable)
                                      Text(
                                        context.l10n.visa_results_unavailable,
                                        key: const ValueKey(
                                          'visa-results-unavailable',
                                        ),
                                        style: VisaStyles.text(
                                          context,
                                          AppTypography
                                              .accountDetailsDescription,
                                        ),
                                      )
                                    else
                                      const Center(
                                        child:
                                            CircularProgressIndicator.adaptive(),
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
                                        MediaQuery.viewPaddingOf(
                                          context,
                                        ).bottom,
                                  ),
                                ),
                                child: ElevatedButton(
                                  key: const ValueKey('visa-help-apply'),
                                  onPressed: busy ? null : _apply,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: context.colors.gold500,
                                    foregroundColor: context.colors.brown950,
                                    minimumSize: Size.fromHeight(56.0.hMax),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 24.0.wMin,
                                      vertical: 16.0.hMax,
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
                                        child: Text(
                                          context.l10n.visa_help_apply,
                                        ),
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
                          ],
                        ),
                      ),
                      if (failed)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: BaseErrorWidget(
                            failure: state.failure,
                            onRetry: () => context
                                .read<VisaRequirementsCubit>()
                                .load(widget.request),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
