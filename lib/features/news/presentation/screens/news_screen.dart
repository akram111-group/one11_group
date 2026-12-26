import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_empty_widget.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_shimmer_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/news_catalogue.dart';
import '../blocs/news_cubit.dart';
import '../widgets/news_article_card.dart';
import '../widgets/news_filters.dart';
import '../widgets/news_styles.dart';

@RoutePage()
class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<NewsCubit>()..load(),
    child: const _NewsView(),
  );
}

class _NewsView extends StatefulWidget {
  const _NewsView();
  @override
  State<_NewsView> createState() => _NewsViewState();
}

class _NewsViewState extends State<_NewsView> {
  final _scroll = ScrollController();
  String? _categoryId;
  bool _openingArticle = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(String? categoryId) {
    setState(() => _categoryId = categoryId);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _open(NewsArticle article) async {
    if (_openingArticle) return;
    _openingArticle = true;
    try {
      await context.router.root.push(NewsArticleRoute(articleId: article.id));
    } finally {
      _openingArticle = false;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<NewsCubit, RequestState<NewsCatalogue>>(
    listenWhen: (_, state) =>
        state.status == RequestStatus.failure && state.data != null,
    listener: (context, state) => getIt<NavigationService>().showMessage(
      state.failure!.localizedMessage(context),
    ),
    builder: (context, state) {
      final data = state.data;
      final selected =
          data != null && !data.categories.any((c) => c.id == _categoryId)
          ? null
          : _categoryId;
      final articles = data?.articles
          .where(
            (article) => selected == null || article.categoryId == selected,
          )
          .toList();
      final light = context.theme.brightness == Brightness.light;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(
              statusBarColor: context.colors.blackAlpha0,
              systemNavigationBarColor: context.colors.surface,
              systemNavigationBarIconBrightness: light
                  ? Brightness.dark
                  : Brightness.light,
              systemNavigationBarContrastEnforced: false,
            ),
        child: Scaffold(
          key: const ValueKey('news-screen'),
          backgroundColor: context.colors.surface,
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: RefreshIndicator(
                  onRefresh: context.read<NewsCubit>().load,
                  child: CustomScrollView(
                    key: const ValueKey('news-scroll'),
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: IconButton(
                              key: const ValueKey('news-back'),
                              tooltip: context.l10n.news_back,
                              onPressed: () => context.router.maybePop(),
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
                                  shape: BoxShape.circle,
                                  color: context.colors.accountCardSurface,
                                ),
                                child: NewsStyles.icon(
                                  context,
                                  Assets.icons.svg.news.back,
                                  size: 20,
                                  back: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            20.0.wMin,
                            12.0.hMax,
                            20.0.wMin,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  context.l10n.news_title,
                                  style: NewsStyles.text(
                                    context,
                                    AppTypography.newsTitle,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.0.hMax),
                              Text(
                                context.l10n.news_description,
                                style: NewsStyles.text(
                                  context,
                                  AppTypography.newsDescription,
                                  color: context.colors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (data != null && data.categories.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: 10.0.hMax),
                            child: NewsFilters(
                              selected: selected,
                              categories: data.categories,
                              onSelected: _select,
                            ),
                          ),
                        ),
                      if (data == null && state.status != RequestStatus.failure)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20.0.wMin,
                              vertical: 14.0.hMax,
                            ),
                            child: const ListSkeleton(
                              thumbnail: true,
                              header: Column(
                                children: [
                                  AspectRatio(
                                    aspectRatio: 329.521 / 185.764,
                                    child: SkeletonBlock(
                                      height: double.infinity,
                                      radius: 22,
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                  SkeletonBlock(height: 18),
                                  SizedBox(height: 8),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: FractionallySizedBox(
                                      widthFactor: .7,
                                      child: SkeletonBlock(height: 14),
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (data == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: BaseErrorWidget(
                            failure: state.failure,
                            onRetry: context.read<NewsCubit>().load,
                          ),
                        )
                      else if (articles!.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: BaseEmptyWidget(
                            message: context.l10n.news_empty,
                            action: selected == null
                                ? null
                                : TextButton(
                                    onPressed: () => _select(null),
                                    child: Text(context.l10n.news_all),
                                  ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            20.0.wMin,
                            14.0.hMax,
                            20.0.wMin,
                            48.0.hMax,
                          ),
                          sliver: SliverList.builder(
                            itemCount: articles.length,
                            itemBuilder: (context, index) {
                              final article = articles[index];
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: index == 0 ? 0 : 12.0.hMax,
                                ),
                                child: NewsArticleCard(
                                  article: article,
                                  onSelected: () => _open(article),
                                ),
                              );
                            },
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
