import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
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
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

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
    if (mounted && value != null) {
      setState(() => _owner = value.isEmpty ? null : value);
    }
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
      BlocBuilder<
        RequestCubit<List<ApplicationRecord>>,
        RequestState<List<ApplicationRecord>>
      >(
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
                    child: SingleChildScrollView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(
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
                                  ...ApplicationStatus.values,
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
                                        style: TextButton.styleFrom(
                                          minimumSize: Size(0, 48.0.hMax),
                                          padding: EdgeInsets.symmetric(
                                            vertical: 4.0.hMax,
                                          ),
                                          foregroundColor:
                                              context.colors.onSurface,
                                          shape: const StadiumBorder(),
                                        ),
                                        onPressed: () =>
                                            setState(() => _status = status),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 20.0.wMin,
                                            vertical: 10.0.hMax,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _status == status
                                                ? context.colors.primary
                                                : context
                                                      .colors
                                                      .accountCardSurface,
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
                                          ),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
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
                                SizedBox(height: 12.0.hMax),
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
                                else if (state.data == null)
                                  const Center(
                                    child: CircularProgressIndicator.adaptive(),
                                  )
                                else if (filtered.isEmpty)
                                  BaseEmptyWidget(
                                    message: context.l10n.applications_empty,
                                  )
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
                                  onPressed: () => AutoTabsRouter.of(
                                    context,
                                  ).navigate(const ServicesRoute()),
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
                    item.id,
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
            SizedBox(height: 12.0.hMax),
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
