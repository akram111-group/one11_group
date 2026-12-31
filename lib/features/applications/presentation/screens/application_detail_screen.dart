import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/application.dart';
import '../blocs/application_details/application_details_bloc.dart';
import '../widgets/application_components.dart';
import '../widgets/application_items_panel.dart';
import '../widgets/application_session.dart';
import '../widgets/applications_styles.dart';

@RoutePage()
class ApplicationDetailScreen extends StatelessWidget {
  const ApplicationDetailScreen({
    @PathParam('applicationId') required this.applicationId,
    this.showTasks = false,
    super.key,
  });
  final String applicationId;
  final bool showTasks;
  @override
  Widget build(BuildContext context) => ApplicationSession(
    builder: (authenticated) => BlocProvider(
      create: (_) {
        final bloc = getIt<ApplicationDetailsBloc>();
        if (authenticated) {
          bloc.add(
            ApplicationDetailsFetchRequested(applicationId: applicationId),
          );
        }
        return bloc;
      },
      child: _ApplicationDetail(
        id: applicationId,
        showTasks: showTasks,
        authenticated: authenticated,
      ),
    ),
  );
}

class _ApplicationDetail extends StatefulWidget {
  const _ApplicationDetail({
    required this.id,
    required this.authenticated,
    required this.showTasks,
  });
  final String id;
  final bool authenticated, showTasks;
  @override
  State<_ApplicationDetail> createState() => _ApplicationDetailState();
}

enum _Section { documents, fees }

class _ApplicationDetailState extends State<_ApplicationDetail> {
  final _scroll = ScrollController();
  final _actions = GlobalKey();
  _Section? _section;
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
      final bloc = context.read<ApplicationDetailsBloc>();
      final completed = bloc.stream
          .where(
            (state) =>
                state is ApplicationDetailsSuccessful ||
                state is ApplicationDetailsFailure,
          )
          .take(1)
          .drain<void>();
      bloc.add(ApplicationDetailsFetchRequested(applicationId: widget.id));
      await completed;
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

  Future<void> _previewFees() async {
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

  void _toggle(_Section section) {
    setState(() => _section = _section == section ? null : section);
    if (_section == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final actions = _actions.currentContext;
      if (actions != null) {
        Scrollable.ensureVisible(
          actions,
          duration: const Duration(milliseconds: 240),
        );
      }
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ApplicationDetailsBloc, ApplicationDetailsState>(
    builder: (context, state) {
      final item = state.data;
      final failed = widget.authenticated && state is ApplicationDetailsFailure;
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
                child: failed
                    ? ErrorScrollView(
                        controller: _scroll,
                        header: Padding(
                          padding: EdgeInsets.fromLTRB(
                            16.0.wMin,
                            32.14.hMax,
                            16.0.wMin,
                            0,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ApplicationBack(onPressed: _back),
                          ),
                        ),
                        error: BaseErrorWidget(
                          failure: state.failure,
                          onRetry: _refresh,
                        ),
                      )
                    : SingleChildScrollView(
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
                                          SizedBox(height: 4.0.hMax),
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
                                            item.reference ?? item.id,
                                            textDirection: TextDirection.ltr,
                                            style: ApplicationsStyles.text(
                                              context,
                                              AppTypography
                                                  .applicationsStageDescription,
                                              color: context
                                                  .colors
                                                  .portalSupportingText,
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
                                      message:
                                          context.l10n.applications_sign_in,
                                      action: TextButton(
                                        onPressed: _signIn,
                                        child: Text(
                                          context
                                              .l10n
                                              .appointments_sign_in_action,
                                        ),
                                      ),
                                    )
                                  else if (item == null)
                                    const Center(
                                      child:
                                          CircularProgressIndicator.adaptive(),
                                    )
                                  else ...[
                                    if (widget.showTasks) ...[
                                      ApplicationDocumentsPanel(
                                        key: const ValueKey(
                                          'application-tasks',
                                        ),
                                        item: item,
                                        refresh: _refresh,
                                        content: ApplicationPanelContent.tasks,
                                      ),
                                      SizedBox(height: 12.0.hMax),
                                    ],
                                    _ApplicationSummary(item: item),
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
                                          if (item.progressUnavailable)
                                            Padding(
                                              padding: EdgeInsets.only(
                                                bottom: 8.0.hMax,
                                              ),
                                              child: Text(
                                                context
                                                    .l10n
                                                    .intake_progress_error,
                                              ),
                                            ),
                                          if (item.note.isNotEmpty ||
                                              (item.stages.isEmpty &&
                                                  !item.progressUnavailable))
                                            Text(
                                              item.note.isEmpty
                                                  ? context
                                                        .l10n
                                                        .applications_no_progress
                                                  : ApplicationsStyles.rtl(
                                                      context,
                                                    )
                                                  ? item.arabicNote
                                                  : item.note,
                                              style: ApplicationsStyles.text(
                                                context,
                                                AppTypography.applicationsNote,
                                                color: context
                                                    .colors
                                                    .portalSupportingText,
                                              ),
                                            ),
                                          if (item.note.isNotEmpty &&
                                              item.stages.isNotEmpty)
                                            SizedBox(height: 12.0.hMax),
                                          for (
                                            var i = 0;
                                            i < item.stages.length;
                                            i++
                                          )
                                            _Stage(
                                              key: ValueKey((
                                                item.id,
                                                item.stages[i].number,
                                                i,
                                              )),
                                              stage: item.stages[i],
                                              index: i,
                                              last: i == item.stages.length - 1,
                                            ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 12.0.hMax),
                                    LayoutBuilder(
                                      key: _actions,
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
                                              onPressed: () =>
                                                  _toggle(_Section.documents),
                                            );
                                        final fees = ApplicationOutlineButton(
                                          key: const ValueKey(
                                            'application-fees',
                                          ),
                                          label: context.l10n.applications_fees,
                                          icon: Assets
                                              .icons
                                              .svg
                                              .applications
                                              .fees,
                                          onPressed: item.reference == null
                                              ? _previewFees
                                              : () => _toggle(_Section.fees),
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
                                    if (_section != null) ...[
                                      SizedBox(height: 12.0.hMax),
                                      if (_section == _Section.documents)
                                        ApplicationDocumentsPanel(
                                          key: ObjectKey(item),
                                          content: widget.showTasks
                                              ? ApplicationPanelContent
                                                    .documents
                                              : ApplicationPanelContent
                                                    .documentsAndUploads,
                                          item: item,
                                          refresh: _refresh,
                                        )
                                      else
                                        ApplicationFeesPanel(
                                          key: ObjectKey(item),
                                          applicationId: item.id,
                                        ),
                                    ],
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

class _ApplicationSummary extends StatelessWidget {
  const _ApplicationSummary({required this.item});
  final ApplicationRecord item;

  @override
  Widget build(BuildContext context) => ApplicationPanel(
    padding: EdgeInsets.fromLTRB(16.0.wMin, 16.0.hMax, 16.0.wMin, 8.0.hMax),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.applications_details,
          style: ApplicationsStyles.text(
            context,
            AppTypography.applicationsSection,
          ),
        ),
        SizedBox(height: 4.0.hMax),
        ApplicationFacts(item: item, detail: true),
      ],
    ),
  );
}

class _Stage extends StatelessWidget {
  const _Stage({
    super.key,
    required this.stage,
    required this.index,
    required this.last,
  });
  final ApplicationStage stage;
  final int index;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final complete = stage.state == ApplicationStageState.completed,
        current = stage.state == ApplicationStageState.current,
        rtl = ApplicationsStyles.rtl(context),
        a = Assets.icons.svg.applications;
    final description =
        (rtl
            ? (stage.arabicDescription ?? stage.description)
            : stage.description) ??
        (complete
            ? context.l10n.applications_completed
            : current && !stage.formUnavailable
            ? context.l10n.applications_current_stage
            : null);
    final text = ApplicationsStyles.text(
      context,
      stage.state == ApplicationStageState.pending
          ? AppTypography.applicationsStagePending
          : AppTypography.applicationsStage,
      color: stage.state == ApplicationStageState.pending
          ? context.colors.portalSupportingText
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
                            ApplicationsStyles.number(
                              context,
                              stage.number ?? index + 1,
                            ),
                            style: ApplicationsStyles.text(
                              context,
                              AppTypography.applicationsReference.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              color: current
                                  ? context.colors.onSurface
                                  : context.colors.portalSupportingText,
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
                    stage.title.isEmpty && stage.arabicTitle.isEmpty
                        ? context.l10n.intake_stage
                        : rtl
                        ? stage.arabicTitle
                        : stage.title,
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
                        color: context.colors.portalSupportingText,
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
