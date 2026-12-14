import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';
import '../widgets/application_components.dart';
import '../widgets/application_session.dart';
import '../widgets/applications_styles.dart';

@RoutePage()
class ApplicationDetailScreen extends StatelessWidget {
  const ApplicationDetailScreen({
    @PathParam('applicationId') required this.applicationId,
    super.key,
  });
  final String applicationId;
  @override
  Widget build(BuildContext context) => ApplicationSession(
    builder: (authenticated) => BlocProvider(
      create: (_) {
        final cubit = RequestCubit<ApplicationRecord>();
        if (authenticated) {
          cubit.run(
            () => getIt<ApplicationsRepository>().getApplication(applicationId),
          );
        }
        return cubit;
      },
      child: _ApplicationDetail(
        id: applicationId,
        authenticated: authenticated,
      ),
    ),
  );
}

class _ApplicationDetail extends StatefulWidget {
  const _ApplicationDetail({required this.id, required this.authenticated});
  final String id;
  final bool authenticated;
  @override
  State<_ApplicationDetail> createState() => _ApplicationDetailState();
}

class _ApplicationDetailState extends State<_ApplicationDetail> {
  final _scroll = ScrollController();
  bool _signingIn = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _back() async {
    if (context.router.canPop()) {
      await context.router.maybePop();
    } else {
      await context.router.replace(const ApplicationsOverviewRoute());
    }
  }

  Future<void> _refresh() async {
    if (widget.authenticated) {
      await context.read<RequestCubit<ApplicationRecord>>().run(
        () => getIt<ApplicationsRepository>().getApplication(widget.id),
      );
    }
  }

  Future<void> _signIn() async {
    if (_signingIn) return;
    _signingIn = true;
    final router = context.router.root;
    try {
      await router.push(SignInRoute(onAuthenticated: () => router.maybePop()));
    } finally {
      _signingIn = false;
    }
  }

  Future<void> _fees() async {
    await context.router.root.navigate(
      HomeRoute(
        children: [
          AccountRoute(
            children: [
              const AccountOverviewRoute(),
              PaymentsRoute(applicationId: widget.id),
            ],
          ),
        ],
      ),
    );
  }

  void _pending() => getIt<NavigationService>().showMessage(
    context.l10n.page_unavailable_message,
  );
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<
        RequestCubit<ApplicationRecord>,
        RequestState<ApplicationRecord>
      >(
        builder: (context, state) {
          final item = state.data;
          return ColoredBox(
            key: const ValueKey('application-detail-screen'),
            color: context.colors.surface,
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(
                        top: 32.14.hMax,
                        bottom:
                            24.0.hMax + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.0.wMin,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ApplicationBack(onPressed: _back),
                                SizedBox(width: 8.0.wMin),
                                if (item != null)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ApplicationBadge(
                                          item: item,
                                          detail: true,
                                        ),
                                        SizedBox(height: 6.43.hMax),
                                        Text(
                                          item.label(
                                            ApplicationsStyles.rtl(context),
                                          ),
                                          style: ApplicationsStyles.text(
                                            context,
                                            AppTypography
                                                .applicationsDetailTitle,
                                          ),
                                        ),
                                        SizedBox(height: 6.43.hMax),
                                        Text(
                                          item.id,
                                          textDirection: TextDirection.ltr,
                                          style: ApplicationsStyles.text(
                                            context,
                                            AppTypography
                                                .applicationsStageDescription,
                                            color: context
                                                .colors
                                                .accountSupportingText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              24.0.wMin,
                              17.3.hMax,
                              24.0.wMin,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!widget.authenticated)
                                  BaseEmptyWidget(
                                    message: context.l10n.applications_sign_in,
                                    action: TextButton(
                                      onPressed: _signIn,
                                      child: Text(
                                        context
                                            .l10n
                                            .appointments_sign_in_action,
                                      ),
                                    ),
                                  )
                                else if (state.status == RequestStatus.failure)
                                  BaseErrorWidget(
                                    failure: state.failure,
                                    onRetry: _refresh,
                                  )
                                else if (item == null)
                                  const Center(
                                    child: CircularProgressIndicator.adaptive(),
                                  )
                                else ...[
                                  ApplicationPanel(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          context.l10n.applications_details,
                                          style: ApplicationsStyles.text(
                                            context,
                                            AppTypography.applicationsSection,
                                          ),
                                        ),
                                        SizedBox(height: 4.0.hMax),
                                        ApplicationFacts(
                                          item: item,
                                          detail: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 12.0.hMax),
                                  ApplicationPanel(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          context.l10n.applications_progress,
                                          style: ApplicationsStyles.text(
                                            context,
                                            AppTypography.applicationsSection,
                                          ),
                                        ),
                                        SizedBox(height: 12.0.hMax),
                                        if (item.stages.isEmpty)
                                          Text(
                                            ApplicationsStyles.rtl(context)
                                                ? item.arabicNote
                                                : item.note,
                                            style: ApplicationsStyles.text(
                                              context,
                                              AppTypography.applicationsNote,
                                              color: context
                                                  .colors
                                                  .accountSupportingText,
                                            ),
                                          )
                                        else
                                          _ProgressTimeline(
                                            stages: item.stages,
                                          ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 12.0.hMax),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final documents =
                                          ApplicationOutlineButton(
                                            key: const ValueKey(
                                              'application-documents',
                                            ),
                                            label: context
                                                .l10n
                                                .applications_documents,
                                            icon: Assets
                                                .icons
                                                .svg
                                                .applications
                                                .documents,
                                            onPressed: _pending,
                                          );
                                      final fees = ApplicationOutlineButton(
                                        key: const ValueKey('application-fees'),
                                        label: context.l10n.applications_fees,
                                        icon:
                                            Assets.icons.svg.applications.fees,
                                        onPressed: _fees,
                                      );
                                      return constraints.maxWidth < 310 ||
                                              MediaQuery.textScalerOf(
                                                    context,
                                                  ).scale(15) >
                                                  21
                                          ? Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                documents,
                                                SizedBox(height: 8.0.hMax),
                                                fees,
                                              ],
                                            )
                                          : Row(
                                              children: [
                                                Expanded(child: documents),
                                                SizedBox(width: 8.0.wMin),
                                                Expanded(child: fees),
                                              ],
                                            );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _ProgressTimeline extends StatelessWidget {
  const _ProgressTimeline({required this.stages});
  final List<ApplicationStage> stages;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < stages.length; i++)
        _Stage(stage: stages[i], index: i, last: i == stages.length - 1),
    ],
  );
}

class _Stage extends StatelessWidget {
  const _Stage({required this.stage, required this.index, required this.last});
  final ApplicationStage stage;
  final int index;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final complete = stage.state == ApplicationStageState.completed,
        current = stage.state == ApplicationStageState.current,
        rtl = ApplicationsStyles.rtl(context),
        a = Assets.icons.svg.applications;
    final description = rtl
        ? (stage.arabicDescription ?? stage.description)
        : stage.description;
    final text = ApplicationsStyles.text(
      context,
      stage.state == ApplicationStageState.pending
          ? AppTypography.applicationsStagePending
          : AppTypography.applicationsStage,
      color: stage.state == ApplicationStageState.pending
          ? context.colors.accountSupportingText
          : context.colors.onSurface,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28.0.wMin,
            child: Column(
              children: [
                Container(
                  width: 28.0.wMin,
                  height: 28.0.wMin,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: complete ? context.colors.primary : null,
                    border: complete
                        ? null
                        : Border.all(
                            color: current
                                ? context.colors.primary
                                : context.colors.outline,
                            width: 2,
                          ),
                  ),
                  child: complete
                      ? ApplicationsStyles.icon(
                          context,
                          switch (index) {
                            0 => a.checkStarted,
                            1 => a.checkPassport,
                            _ => a.checkIdentity,
                          },
                          size: 16,
                          color: context.colors.onPrimary,
                        )
                      : FittedBox(
                          child: Text(
                            ApplicationsStyles.number(context, index + 1),
                            style: ApplicationsStyles.text(
                              context,
                              AppTypography.applicationsReference,
                              color: current
                                  ? context.colors.onSurface
                                  : context.colors.accountSupportingText,
                            ),
                          ),
                        ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2.0.wMin,
                      color: complete
                          ? context.colors.primary
                          : context.colors.outline,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 14.0.wMin),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 4.0.hMax,
                bottom: last ? 0 : 20.0.hMax,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rtl ? stage.arabicTitle : stage.title,
                    style: current
                        ? text.copyWith(fontWeight: FontWeight.w700)
                        : text,
                  ),
                  if (description != null) ...[
                    SizedBox(height: 2.0.hMax),
                    Text(
                      description,
                      style: ApplicationsStyles.text(
                        context,
                        AppTypography.applicationsStageDescription,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
