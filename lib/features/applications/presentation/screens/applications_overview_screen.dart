import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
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
class ApplicationsOverviewScreen extends StatelessWidget {
  const ApplicationsOverviewScreen({super.key});
  @override
  Widget build(BuildContext context) => ApplicationSession(
    builder: (authenticated) => BlocProvider(
      create: (_) {
        final cubit = RequestCubit<List<ApplicationRecord>>();
        if (authenticated) {
          cubit.run(getIt<ApplicationsRepository>().getApplications);
        }
        return cubit;
      },
      child: _ApplicationsOverview(authenticated: authenticated),
    ),
  );
}

class _ApplicationsOverview extends StatefulWidget {
  const _ApplicationsOverview({required this.authenticated});
  final bool authenticated;
  @override
  State<_ApplicationsOverview> createState() => _ApplicationsOverviewState();
}

class _ApplicationsOverviewState extends State<_ApplicationsOverview> {
  final _scroll = ScrollController();
  ApplicationStatus? _status;
  String? _owner;
  bool _opening = false;
  @override
  void initState() {
    super.initState();
    ApplicationSession.applicationCreated.addListener(_refresh);
  }

  @override
  void dispose() {
    ApplicationSession.applicationCreated.removeListener(_refresh);
    _scroll.dispose();
    super.dispose();
  }

  void _start() => AutoTabsRouter.of(context).navigate(const ServicesRoute());

  Future<void> _open(ApplicationRecord item) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.router.push(ApplicationDetailRoute(applicationId: item.id));
    } finally {
      _opening = false;
    }
  }

  Future<void> _signIn() async {
    if (_opening) return;
    _opening = true;
    final router = context.router.root;
    try {
      await router.push(SignInRoute(onAuthenticated: () => router.maybePop()));
    } finally {
      _opening = false;
    }
  }

  Future<void> _chooseOwner(List<ApplicationRecord> records) async {
    final owners = {for (final r in records) r.owner.id: r.owner};
    final value = await BaseSheet.show<String>(
      context,
      useRootNavigator: true,
      scrollable: false,
      builder: (sheet) => SearchableOptionList<String?>(
        items: <String?>[null, ...owners.keys],
        searchEnabled: owners.length >= 8,
        searchTerms: (id) => id == null
            ? [context.l10n.applications_all]
            : [owners[id]!.label(false), owners[id]!.label(true), id],
        header: Text(
          context.l10n.applications_owner,
          style: ApplicationsStyles.text(
            context,
            AppTypography.applicationsSection,
          ),
        ),
        itemBuilder: (sheet, id) => ListTile(
          key: ValueKey('applications-owner-${id ?? 'all'}'),
          title: Text(
            id == null
                ? context.l10n.applications_all
                : owners[id]!.label(ApplicationsStyles.rtl(context)),
          ),
          selected: _owner == id,
          trailing: _owner == id ? const Icon(Icons.check) : null,
          onTap: () => Navigator.of(sheet).pop(id ?? ''),
        ),
      ),
    );
    if (!mounted || value == null) return;
    // A refresh can finish while the picker still shows the old owners.
    final current = context
        .read<RequestCubit<List<ApplicationRecord>>>()
        .state
        .data;
    final valid = current?.any((r) => r.owner.id == value) ?? false;
    setState(() => _owner = valid ? value : null);
  }

  Future<void> _refresh() async {
    if (widget.authenticated) {
      await context.read<RequestCubit<List<ApplicationRecord>>>().run(
        getIt<ApplicationsRepository>().getApplications,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<
        RequestCubit<List<ApplicationRecord>>,
        RequestState<List<ApplicationRecord>>
      >(
        listenWhen: (_, state) =>
            state.status == RequestStatus.success &&
            _owner != null &&
            !state.data!.any((r) => r.owner.id == _owner),
        listener: (context, state) => setState(() => _owner = null),
        builder: (context, state) {
          final records = state.data ?? const <ApplicationRecord>[];
          final filtered = records
              .where(
                (r) =>
                    (_status == null || r.status == _status) &&
                    (_owner == null || r.owner.id == _owner),
              )
              .toList();
          final selectedOwner = records
              .where((r) => r.owner.id == _owner)
              .firstOrNull
              ?.owner;
          final empty =
              widget.authenticated &&
              state.data != null &&
              state.status != RequestStatus.failure &&
              filtered.isEmpty;
          return ColoredBox(
            key: const ValueKey('applications-screen'),
            color: context.colors.surface,
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: _ApplicationsScrollView(
                      controller: _scroll,
                      emptyState: empty
                          ? _EmptyApplications(
                              filtered: records.isNotEmpty,
                              onStart: _start,
                            )
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.0.wMin,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ApplicationBack(
                                onPressed: () => AutoTabsRouter.of(
                                  context,
                                ).navigate(const HomeOverviewRoute()),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              24.0.wMin,
                              20.0.hMax,
                              24.0.wMin,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.home_nav_applications,
                                  style: ApplicationsStyles.text(
                                    context,
                                    AppTypography.newsTitle,
                                  ),
                                ),
                                SizedBox(height: 4.0.hMax),
                                Text(
                                  context.l10n.applications_description,
                                  style: ApplicationsStyles.text(
                                    context,
                                    AppTypography.newsDescription,
                                    color: context.colors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (records.isNotEmpty) ...[
                            SizedBox(height: 16.0.hMax),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(
                                horizontal: 24.0.wMin,
                              ),
                              child: Row(
                                children: [
                                  for (final status in <ApplicationStatus?>[
                                    null,
                                    ...ApplicationStatus.values.where(
                                      (v) =>
                                          const {
                                            ApplicationStatus.inProgress,
                                            ApplicationStatus.actionNeeded,
                                            ApplicationStatus.submitted,
                                            ApplicationStatus.completed,
                                          }.contains(v) ||
                                          v == _status ||
                                          records.any((r) => r.status == v),
                                    ),
                                  ])
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        end: 10.0.wMin,
                                      ),
                                      child: Semantics(
                                        selected: _status == status,
                                        button: true,
                                        child: TextButton(
                                          key: ValueKey(
                                            'applications-filter-${status?.name ?? 'all'}',
                                          ),
                                          style:
                                              TextButton.styleFrom(
                                                backgroundColor:
                                                    _status == status
                                                    ? context.colors.primary
                                                    : context
                                                          .colors
                                                          .accountCardSurface,
                                                foregroundColor:
                                                    _status == status
                                                    ? context.colors.onPrimary
                                                    : context.colors.onSurface,
                                                minimumSize: Size.zero,
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .padded,
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 20.0.wMin,
                                                  vertical: 10.0.hMax,
                                                ),
                                                shape: const StadiumBorder(),
                                                animationDuration:
                                                    Duration.zero,
                                                splashFactory:
                                                    NoSplash.splashFactory,
                                                overlayColor:
                                                    Colors.transparent,
                                              ).copyWith(
                                                side:
                                                    WidgetStateProperty.resolveWith(
                                                      (states) =>
                                                          states.contains(
                                                            WidgetState.focused,
                                                          )
                                                          ? BorderSide(
                                                              color: context
                                                                  .colors
                                                                  .onSurface,
                                                            )
                                                          : BorderSide.none,
                                                    ),
                                              ),
                                          onPressed: () =>
                                              setState(() => _status = status),
                                          child: Text(
                                            status == null
                                                ? context.l10n.applications_all
                                                : ApplicationsStyles.status(
                                                    context,
                                                    status,
                                                  ),
                                            style: ApplicationsStyles.text(
                                              context,
                                              AppTypography.newsFilter,
                                              color: _status == status
                                                  ? context.colors.onPrimary
                                                  : context.colors.onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                24.0.wMin,
                                12.0.hMax,
                                24.0.wMin,
                                0,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8.0.wMin,
                                runSpacing: 4.0.hMax,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ApplicationsStyles.icon(
                                        context,
                                        Assets.icons.svg.applications.count,
                                        size: 14,
                                      ),
                                      SizedBox(width: 8.0.wMin),
                                      Text(
                                        context.l10n.applications_count(
                                          filtered.length,
                                        ),
                                        key: const ValueKey(
                                          'applications-count',
                                        ),
                                        style: ApplicationsStyles.text(
                                          context,
                                          AppTypography.applicationsCount,
                                          color: context
                                              .colors
                                              .accountSupportingText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    key: const ValueKey('applications-owner'),
                                    onPressed: () => _chooseOwner(records),
                                    style: TextButton.styleFrom(
                                      backgroundColor:
                                          context.colors.accountCardSurface,
                                      minimumSize: Size(0, 48.0.hMax),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16.0.wMin,
                                        vertical: 8.0.hMax,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          context.l10n.applications_owner,
                                          style: ApplicationsStyles.text(
                                            context,
                                            AppTypography.applicationsCount,
                                            color: context
                                                .colors
                                                .accountSupportingText,
                                          ),
                                        ),
                                        SizedBox(width: 10.0.wMin),
                                        Flexible(
                                          child: Text(
                                            selectedOwner?.label(
                                                  ApplicationsStyles.rtl(
                                                    context,
                                                  ),
                                                ) ??
                                                context.l10n.applications_all,
                                            style: ApplicationsStyles.text(
                                              context,
                                              AppTypography.applicationsCount,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 10.0.wMin),
                                        ApplicationsStyles.icon(
                                          context,
                                          Assets
                                              .icons
                                              .svg
                                              .applications
                                              .ownerChevron,
                                          size: 12,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (!empty)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                24.0.wMin,
                                12.0.hMax,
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
                                  else if (state.status ==
                                      RequestStatus.failure)
                                    BaseErrorWidget(
                                      failure: state.failure,
                                      onRetry: _refresh,
                                    )
                                  else if (state.data == null)
                                    const ListSkeleton()
                                  else
                                    for (final item in filtered) ...[
                                      _ApplicationCard(
                                        item: item,
                                        onTap: () => _open(item),
                                      ),
                                      SizedBox(height: 12.0.hMax),
                                    ],
                                  ApplicationOutlineButton(
                                    key: const ValueKey('applications-start'),
                                    label: context.l10n.applications_start,
                                    icon: Assets.icons.svg.applications.start,
                                    trailing: true,
                                    onPressed: _start,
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
            ),
          );
        },
      );
}

/// Center the empty state in the space below the filters. Short screens and
/// large text can still scroll the whole page, including the header.
class _ApplicationsScrollView extends StatelessWidget {
  const _ApplicationsScrollView({
    required this.controller,
    required this.child,
    required this.emptyState,
  });

  final ScrollController controller;
  final Widget child;
  final Widget? emptyState;

  @override
  Widget build(BuildContext context) {
    final bottom = 24.0.hMax + MediaQuery.paddingOf(context).bottom;
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: child),
        if (emptyState != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, bottom),
              child: Center(child: emptyState),
            ),
          )
        else
          SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );
  }
}

class _EmptyApplications extends StatelessWidget {
  const _EmptyApplications({required this.filtered, required this.onStart});

  final bool filtered;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Stack(
            children: [
              Assets.icons.svg.applications.emptyFolder.svg(width: 144),
              Positioned(
                bottom: 6,
                right: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.onSurface,
                    border: Border.all(color: colors.surface, width: 3),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Icon(
                      filtered ? Icons.search_rounded : Icons.add_rounded,
                      size: 24,
                      color: colors.surface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          filtered ? l.applications_empty : l.applications_none_yet,
          textAlign: TextAlign.center,
          style: ApplicationsStyles.text(
            context,
            AppTypography.applicationsDetailTitle,
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 292),
          child: Text(
            filtered ? l.applications_empty_hint : l.applications_none_hint,
            textAlign: TextAlign.center,
            style: ApplicationsStyles.text(
              context,
              AppTypography.applicationsFactLabel,
              color: colors.secondaryText,
            ),
          ),
        ),
        const SizedBox(height: 18),
        BaseElevatedButton.primary(
          key: const ValueKey('applications-start'),
          label: l.applications_start,
          onPressed: onStart,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            textStyle: ApplicationsStyles.text(
              context,
              AppTypography.applicationsFactValue,
            ),
          ),
          leading: const Icon(Icons.add_rounded, size: 18),
          iconSpacing: 6,
        ),
      ],
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.item, required this.onTap});
  final ApplicationRecord item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(22.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('application-${item.id}'),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(16.0.wMin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8.0.wMin,
                runSpacing: 4.0.hMax,
                children: [
                  Text(
                    item.label(ApplicationsStyles.rtl(context)),
                    style: ApplicationsStyles.text(
                      context,
                      AppTypography.applicationsCardTitle,
                    ),
                  ),
                  Text(
                    item.reference ?? item.id,
                    textDirection: TextDirection.ltr,
                    style: ApplicationsStyles.text(
                      context,
                      AppTypography.applicationsReference,
                      color: context.colors.accountSupportingText,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 10.0.hMax),
            ApplicationBadge(item: item),
            SizedBox(height: 12.0.hMax),
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: context.colors.outline),
                  bottom: BorderSide(color: context.colors.outline),
                ),
              ),
              padding: EdgeInsets.only(top: 4.0.hMax),
              child: ApplicationFacts(item: item),
            ),
            if (item.note.isNotEmpty) SizedBox(height: 12.0.hMax),
            if (item.note.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 2.0.hMax),
                    child: ApplicationsStyles.icon(
                      context,
                      ApplicationsStyles.icons(item)[4],
                      size: 14,
                    ),
                  ),
                  SizedBox(width: 6.0.wMin),
                  Expanded(
                    child: Text(
                      ApplicationsStyles.rtl(context)
                          ? item.arabicNote
                          : item.note,
                      style: ApplicationsStyles.text(
                        context,
                        AppTypography.applicationsNote,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
