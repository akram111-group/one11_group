import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../account/presentation/widgets/account_editor_scaffold.dart';
import '../blocs/community_browse/community_browse_bloc.dart';
import '../widgets/community_sheet.dart';

@RoutePage()
class CommunityBrowserScreen extends StatelessWidget {
  const CommunityBrowserScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<CommunityBrowseBloc>()..add(CommunityBrowseRequested()),
    child: const _CommunityBrowser(),
  );
}

class _CommunityBrowser extends StatefulWidget {
  const _CommunityBrowser();
  @override
  State<_CommunityBrowser> createState() => _CommunityBrowserState();
}

class _CommunityBrowserState extends State<_CommunityBrowser> {
  bool _joining = false;
  Future<void> _join() async {
    if (_joining) return;
    setState(() => _joining = true);
    try {
      if (await CommunitySheet.show(context) && mounted) {
        context.read<CommunityBrowseBloc>().add(CommunityBrowseRequested());
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, auth) =>
        BlocBuilder<CommunityBrowseBloc, CommunityBrowseState>(
          builder: (context, state) => AccountEditorScaffold(
            title: context.l10n.community_browser_title,
            description: context.l10n.community_browser_description,
            backLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onBack: () => context.router.maybePop(),
            body: auth != AuthStatus.authenticated
                ? BaseEmptyWidget(message: context.l10n.sign_in_title)
                : _body(context, state),
          ),
        ),
  );
  Widget _body(BuildContext context, CommunityBrowseState state) {
    if (state is CommunityBrowseLoading && state.data == null) {
      return const ListSkeleton();
    }
    if (state is CommunityBrowseFailure) {
      return BaseErrorWidget(
        failure: state.failure,
        onRetry: () =>
            context.read<CommunityBrowseBloc>().add(CommunityBrowseRequested()),
      );
    }
    final overview = state.data;
    if (overview == null) return const SizedBox.shrink();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (overview.communities.isEmpty)
          BaseEmptyWidget(message: context.l10n.community_browser_empty),
        for (final community in overview.communities)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              key: ValueKey('community-browser-${community.id}'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.accountCardSurface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: context.colors.homeOutline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(community.label(rtl), style: context.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.community_member_count(community.membersCount),
                  ),
                  if (overview.joinedIds.contains(community.id)) ...[
                    const SizedBox(height: 8),
                    Text(
                      overview.activeId == community.id
                          ? context.l10n.community_active
                          : context.l10n.community_joined,
                      style: context.bodyMedium?.copyWith(
                        color: context.colors.homeSelectedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        BaseElevatedButton.primary(
          key: const ValueKey('community-browser-join'),
          label: overview.hasJoined
              ? context.l10n.community_join_another
              : context.l10n.home_join_community,
          loading: _joining,
          onPressed: _join,
        ),
        TextButton(
          onPressed: state is CommunityBrowseLoading
              ? null
              : () => context.read<CommunityBrowseBloc>().add(
                  CommunityBrowseRequested(),
                ),
          child: Text(context.l10n.community_refresh),
        ),
      ],
    );
  }
}
