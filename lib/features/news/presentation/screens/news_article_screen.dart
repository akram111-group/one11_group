import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/utils/app_share_utils.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/news_article_detail.dart';
import '../../domain/entities/news_catalogue.dart';
import '../blocs/news_details/news_details_bloc.dart';
import '../blocs/news_bookmark/news_bookmark_bloc.dart';
import '../widgets/news_article_body.dart';
import '../widgets/news_article_hero.dart';
import '../widgets/news_styles.dart';

@RoutePage()
class NewsArticleScreen extends StatelessWidget {
  const NewsArticleScreen({
    @PathParam('articleId') required this.articleId,
    this.previewNews,
    super.key,
  });
  final String articleId;
  final NewsArticle? previewNews;
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => getIt<NewsDetailsBloc>()
          ..add(
            NewsDetailsFetchRequested(
              articleId: articleId,
              previewNews: previewNews,
            ),
          ),
      ),
      BlocProvider(
        create: (_) =>
            getIt<NewsBookmarkBloc>()..add(NewsBookmarkRequested(articleId)),
      ),
    ],
    child: _NewsArticleView(articleId: articleId),
  );
}

class _NewsArticleView extends StatefulWidget {
  const _NewsArticleView({required this.articleId});
  final String articleId;
  @override
  State<_NewsArticleView> createState() => _NewsArticleViewState();
}

class _NewsArticleViewState extends State<_NewsArticleView> {
  final _scroll = ScrollController();
  final _heroKey = GlobalKey();
  bool _heroVisible = true, _sharing = false, _openingAdvisor = false;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateBars);
  }

  void _updateBars() {
    final box = _heroKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final visible =
        _scroll.offset <
        box.size.height - MediaQuery.viewPaddingOf(context).top;
    if (visible != _heroVisible) setState(() => _heroVisible = visible);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _share(BuildContext anchor, NewsArticleDetail detail) async {
    if (_sharing) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final article = detail.article;
    final text = <String?>[
      article.localizedTitle(rtl),
      NewsStyles.metadata(context, article),
      article.localizedSummary(rtl),
      detail.canonicalUrl?.toString(),
    ].whereType<String>().join('\n\n');
    setState(() => _sharing = true);
    try {
      await getIt<AppShareUtils>().shareText(anchor, text);
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          context.l10n.something_went_wrong_message,
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _advisor(NewsArticleDetail detail) async {
    if (_openingAdvisor) return;
    final message = context.l10n.news_advisor_draft(
      detail.article.localizedTitle(
        Directionality.of(context) == TextDirection.rtl,
      ),
    );
    setState(() => _openingAdvisor = true);
    try {
      await context.router.root.push(SupportRoute(initialMessage: message));
    } finally {
      if (mounted) setState(() => _openingAdvisor = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<NewsBookmarkBloc, NewsBookmarkState>(
    listenWhen: (_, state) => state is NewsBookmarkFailure,
    listener: (context, state) => getIt<NavigationService>().showMessage(
      (state as NewsBookmarkFailure).failure.localizedMessage(context),
    ),
    child: BlocBuilder<NewsDetailsBloc, NewsDetailsState>(
      builder: (context, state) {
        final detail = state is NewsDetailsSuccessful ? state.news : null;
        final preview = state.visibleNews;
        final heroArticle =
            detail?.article ??
            (state is NewsDetailsLoading && preview?.id == widget.articleId
                ? preview
                : null);
        final light = context.theme.brightness == Brightness.light;
        final heroBehindStatusBar =
            heroArticle != null &&
            _heroVisible &&
            MediaQuery.sizeOf(context).width <= 480;
        final lightIcons = heroBehindStatusBar || !light;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (lightIcons
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                    statusBarColor: context.colors.blackAlpha0,
                    systemNavigationBarColor: context.colors.surface,
                    systemNavigationBarIconBrightness: light
                        ? Brightness.dark
                        : Brightness.light,
                    systemNavigationBarContrastEnforced: false,
                  ),
          child: Scaffold(
            key: const ValueKey('news-article-screen'),
            backgroundColor: context.colors.surface,
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: heroArticle == null
                    ? SafeArea(
                        child: Column(
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: NewsArticleAction(
                                key: const ValueKey('news-article-back'),
                                asset: Assets.icons.svg.news.articleBack,
                                label: context.l10n.news_back,
                                directional: true,
                                onPressed: () => context.router.maybePop(),
                              ),
                            ),
                            if (preview != null)
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  preview.localizedTitle(
                                    Directionality.of(context) ==
                                        TextDirection.rtl,
                                  ),
                                  style: context.theme.textTheme.titleLarge,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            Expanded(
                              child:
                                  state is NewsDetailsFailure ||
                                      state is NewsDetailsEmpty
                                  ? ErrorScrollView(
                                      error: BaseErrorWidget(
                                        failure: state is NewsDetailsFailure
                                            ? state.failure
                                            : null,
                                        onRetry: () =>
                                            context.read<NewsDetailsBloc>().add(
                                              NewsDetailsFetchRequested(
                                                articleId: widget.articleId,
                                                previewNews: preview,
                                              ),
                                            ),
                                      ),
                                    )
                                  : const Center(
                                      child:
                                          CircularProgressIndicator.adaptive(),
                                    ),
                            ),
                          ],
                        ),
                      )
                    : SafeArea(
                        top: false,
                        child: NotificationListener<ScrollMetricsNotification>(
                          onNotification: (_) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) _updateBars();
                            });
                            return false;
                          },
                          child: CustomScrollView(
                            key: const ValueKey('news-article-scroll'),
                            controller: _scroll,
                            slivers: [
                              SliverToBoxAdapter(
                                child:
                                    BlocBuilder<
                                      NewsBookmarkBloc,
                                      NewsBookmarkState
                                    >(
                                      builder: (context, bookmark) =>
                                          NewsArticleHero(
                                            key: _heroKey,
                                            article: heroArticle,
                                            onBack: () =>
                                                context.router.maybePop(),
                                            saved: bookmark.saved ?? false,
                                            onSave:
                                                detail == null ||
                                                    bookmark
                                                        is NewsBookmarkLoading
                                                ? null
                                                : () => context
                                                      .read<NewsBookmarkBloc>()
                                                      .add(
                                                        NewsBookmarkToggleRequested(
                                                          widget.articleId,
                                                        ),
                                                      ),
                                            onShare: detail == null || _sharing
                                                ? null
                                                : (anchor) =>
                                                      _share(anchor, detail),
                                          ),
                                    ),
                              ),
                              if (detail == null)
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      children: [
                                        Text(
                                          heroArticle.localizedTitle(
                                            Directionality.of(context) ==
                                                TextDirection.rtl,
                                          ),
                                          style: context
                                              .theme
                                              .textTheme
                                              .titleLarge,
                                        ),
                                        const SizedBox(height: 24),
                                        const CircularProgressIndicator.adaptive(),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                SliverToBoxAdapter(
                                  child: NewsArticleBody(
                                    detail: detail,
                                    onAdvisor: _openingAdvisor
                                        ? null
                                        : () => _advisor(detail),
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
    ),
  );
}
