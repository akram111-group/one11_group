import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../blocs/citizenship_overview/citizenship_overview_bloc.dart';
import '../widgets/citizenship_actions.dart';
import '../widgets/citizenship_country_picker.dart';
import '../widgets/citizenship_page.dart';
import '../widgets/citizenship_styles.dart';
import '../widgets/programme_sections.dart';

@RoutePage()
class CitizenshipScreen extends StatelessWidget {
  const CitizenshipScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        getIt<CitizenshipOverviewBloc>()
          ..add(const CitizenshipOverviewFetchRequested()),
    child: const _CitizenshipView(),
  );
}

class _CitizenshipView extends StatefulWidget {
  const _CitizenshipView();
  @override
  State<_CitizenshipView> createState() => _CitizenshipViewState();
}

class _CitizenshipViewState extends State<_CitizenshipView> {
  final _scroll = ScrollController();
  bool _opening = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final bloc = context.read<CitizenshipOverviewBloc>();
    final completed = bloc.stream
        .where(
          (state) =>
              state is CitizenshipOverviewSuccessful ||
              state is CitizenshipOverviewFailure,
        )
        .take(1)
        .drain<void>();
    bloc.add(const CitizenshipOverviewFetchRequested());
    await completed;
  }

  Future<void> _back() async {
    final router = context.router.root;
    if (router.canPop()) {
      await router.maybePop();
    } else {
      await router.replace(const HomeRoute());
    }
  }

  Future<void> _choose() async {
    if (_opening) return;
    _opening = true;
    try {
      final result = await CitizenshipCountryPicker.show(context);
      if (!mounted || result == null) return;
      if (result.qualification) {
        await CitizenshipActions.qualify(context);
      } else if (result.country != null) {
        await context.router.root.push(
          CitizenshipCountryRoute(countryId: result.country!.id),
        );
      }
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<CitizenshipOverviewBloc, CitizenshipOverviewState>(
        listenWhen: (_, state) =>
            state is CitizenshipOverviewFailure && state.data != null,
        listener: (context, state) => getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        ),
        builder: (context, state) {
          final overview = state.data;
          return CitizenshipPage(
            key: const ValueKey('citizenship-screen'),
            controller: _scroll,
            onBack: _back,
            onRefresh: _load,
            image: overview?.image,
            footer: overview == null
                ? null
                : CitizenshipFooter(
                    label: context.l10n.citizenship_choose_country,
                    icon: Assets.icons.svg.citizenship.chooseArrow,
                    onPressed: _choose,
                  ),
            body: overview == null
                ? state is CitizenshipOverviewFailure
                      ? BaseErrorWidget(failure: state.failure, onRetry: _load)
                      : Padding(
                          padding: EdgeInsets.all(24.0.wMin),
                          child: const Center(
                            child: CircularProgressIndicator.adaptive(),
                          ),
                        )
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      24.0.wMin,
                      20.0.hMax,
                      24.0.wMin,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          CitizenshipStyles.label(context, overview.title),
                          style: CitizenshipStyles.text(
                            context,
                            AppTypography.citizenshipTitle,
                          ),
                        ),
                        SizedBox(height: 8.0.hMax),
                        Text(
                          CitizenshipStyles.label(
                            context,
                            overview.description,
                          ),
                          style: CitizenshipStyles.text(
                            context,
                            AppTypography.citizenshipDescription,
                            color: context.colors.secondaryText,
                          ),
                        ),
                        SizedBox(height: 12.0.hMax),
                        ProgrammeHighlights(highlights: overview.highlights),
                        SizedBox(height: 24.0.hMax),
                        for (var i = 0; i < overview.sections.length; i++) ...[
                          if (i > 0) SizedBox(height: 12.0.hMax),
                          ProgrammeSectionCard(section: overview.sections[i]),
                        ],
                      ],
                    ),
                  ),
          );
        },
      );
}
