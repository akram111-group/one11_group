import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'citizenship_styles.dart';

class CitizenshipImage extends StatelessWidget {
  const CitizenshipImage({
    required this.image,
    this.thumbnail = false,
    super.key,
  });
  final Uri image;
  final bool thumbnail;
  @override
  Widget build(BuildContext context) => image.scheme == 'asset'
      ? Image.asset(
          image.path,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          excludeFromSemantics: true,
        )
      : image.toString().isEmpty
      ? const Icon(Icons.flag_outlined)
      : BaseNetworkImage(
          thumbnail: thumbnail,
          url: image.toString(),
          fit: BoxFit.contain,
        );
}

class CitizenshipPage extends StatefulWidget {
  const CitizenshipPage({
    required this.controller,
    required this.body,
    required this.onBack,
    required this.onRefresh,
    this.image,
    this.onSupport,
    this.footer,
    this.country = false,
    super.key,
  });
  final ScrollController controller;
  final Widget body;
  final VoidCallback onBack;
  final Future<void> Function() onRefresh;
  final VoidCallback? onSupport;
  final Uri? image;
  final Widget? footer;
  final bool country;
  @override
  State<CitizenshipPage> createState() => _CitizenshipPageState();
}

class _CitizenshipPageState extends State<CitizenshipPage> {
  final _hero = GlobalKey();
  bool _heroVisible = true;
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateBars);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateBars);
    super.dispose();
  }

  void _updateBars() {
    final box = _hero.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final visible =
        widget.controller.offset <
        box.size.height - MediaQuery.viewPaddingOf(context).top;
    if (visible != _heroVisible) setState(() => _heroVisible = visible);
  }

  @override
  Widget build(BuildContext context) {
    final light = context.theme.brightness == Brightness.light;
    final whiteIcons =
        !light ||
        (widget.image != null &&
            _heroVisible &&
            MediaQuery.sizeOf(context).width <= 480);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (whiteIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: context.colors.blackAlpha0,
                systemNavigationBarColor: context.colors.surface,
                systemNavigationBarIconBrightness: light
                    ? Brightness.dark
                    : Brightness.light,
                systemNavigationBarContrastEnforced: false,
              ),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        bottomNavigationBar: widget.footer,
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              child: widget.body is BaseErrorWidget
                  ? ErrorScrollView(
                      controller: widget.controller,
                      header: _backButton(context),
                      error: widget.body as BaseErrorWidget,
                    )
                  : SingleChildScrollView(
                      controller: widget.controller,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(bottom: 24.0.hMax),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.image != null)
                            Stack(
                              key: _hero,
                              children: [
                                AspectRatio(
                                  aspectRatio:
                                      366.86 /
                                      (widget.country ? 275.378 : 229.638),
                                  child: CitizenshipImage(image: widget.image!),
                                ),
                                Positioned(
                                  top:
                                      MediaQuery.viewPaddingOf(context).top +
                                      4.0.hMax,
                                  left: 16.0.wMin,
                                  right: 16.0.wMin,
                                  child: Row(
                                    children: [
                                      CitizenshipHeroAction(
                                        key: const ValueKey('citizenship-back'),
                                        asset: widget.country
                                            ? Assets
                                                  .icons
                                                  .svg
                                                  .citizenship
                                                  .detailBack
                                            : Assets
                                                  .icons
                                                  .svg
                                                  .citizenship
                                                  .landingBack,
                                        label: MaterialLocalizations.of(
                                          context,
                                        ).backButtonTooltip,
                                        onPressed: widget.onBack,
                                        directional: true,
                                      ),
                                      const Spacer(),
                                      if (widget.onSupport != null)
                                        CitizenshipHeroAction(
                                          key: const ValueKey(
                                            'citizenship-support',
                                          ),
                                          asset: Assets
                                              .icons
                                              .svg
                                              .citizenship
                                              .support,
                                          label:
                                              context.l10n.citizenship_adviser,
                                          onPressed: widget.onSupport!,
                                          size: 21,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else
                            _backButton(context),
                          widget.body,
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _backButton(BuildContext context) => SafeArea(
    bottom: false,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
        child: CitizenshipHeroAction(
          asset: Assets.icons.svg.citizenship.landingBack,
          label: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: widget.onBack,
          directional: true,
        ),
      ),
    ),
  );
}

class CitizenshipHeroAction extends StatelessWidget {
  const CitizenshipHeroAction({
    required this.asset,
    required this.label,
    required this.onPressed,
    this.directional = false,
    this.size = 20,
    super.key,
  });
  final SvgGenImage asset;
  final String label;
  final VoidCallback onPressed;
  final bool directional;
  final double size;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    padding: EdgeInsets.all(4.0.wMin),
    icon: Container(
      width: 40.0.wMin,
      height: 40.0.wMin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.white,
      ),
      child: CitizenshipStyles.icon(
        asset,
        size: size,
        directional: directional,
      ),
    ),
  );
}

class CitizenshipFooter extends StatelessWidget {
  const CitizenshipFooter({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
  });
  final String label;
  final SvgGenImage icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surface,
    child: SafeArea(
      top: false,
      minimum: EdgeInsets.fromLTRB(24.0.wMin, 16.0.hMax, 24.0.wMin, 16.0.hMax),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 432),
          child: SizedBox(
            width: double.infinity,
            child: BaseElevatedButton.primary(
              key: const ValueKey('citizenship-primary-action'),
              label: label,
              onPressed: onPressed,
              iconSpacing: 0,
              trailing: CitizenshipStyles.icon(
                icon,
                size: 18,
                color: context.colors.brown950,
                directional: true,
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: Size(0, 56.0.hMax),
                padding: EdgeInsets.symmetric(
                  horizontal: 24.0.wMin,
                  vertical: 14.0.hMax,
                ),
                backgroundColor: context.colors.gold500,
                foregroundColor: context.colors.brown950,
                textStyle: CitizenshipStyles.text(
                  context,
                  AppTypography.citizenshipCta,
                  color: context.colors.brown950,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
