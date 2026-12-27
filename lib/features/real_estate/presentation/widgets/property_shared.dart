import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_styles.dart';

class PropertyImage extends StatelessWidget {
  const PropertyImage({required this.image, this.thumbnail = false, super.key});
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
      ? const Center(child: Icon(Icons.image_outlined))
      : BaseNetworkImage(thumbnail: thumbnail, url: image.toString());
}

class PropertyScaffold extends StatelessWidget {
  const PropertyScaffold({required this.child, this.footer, super.key});
  final Widget child;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.forSurface(context.colors.surface),
    child: Scaffold(
      backgroundColor: context.colors.surface,
      bottomNavigationBar: footer,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class PropertyLoadError extends StatelessWidget {
  const PropertyLoadError({
    required this.controller,
    required this.error,
    required this.onRetry,
    this.header,
    super.key,
  });
  final ScrollController controller;
  final Failure? error;
  final Future<void> Function() onRetry;
  final PropertyHeader? header;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRetry,
    child: ErrorScrollView(
      controller: controller,
      header:
          header ??
          PropertyHeader(onBack: () => PropertyNavigation.back(context)),
      error: BaseErrorWidget(failure: error, onRetry: onRetry),
    ),
  );
}

class PropertyAction extends StatelessWidget {
  const PropertyAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.white = false,
    this.selected = false,
    this.size = 20,
    this.visualSize = 40,
    super.key,
  });
  final String icon, label;
  final VoidCallback? onPressed;
  final bool white, selected;
  final double size, visualSize;
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: icon.endsWith('save') ? selected : null,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      padding: EdgeInsets.all(4.0.wMin),
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      icon: Container(
        width: visualSize.wMin,
        height: visualSize.wMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: white
              ? context.colors.white
              : context.colors.accountCardSurface,
          border: selected
              ? Border.all(color: context.colors.gold500, width: 2)
              : null,
        ),
        child: PropertyStyles.icon(
          context,
          icon,
          size: size,
          directional: icon.endsWith('back'),
          color: selected
              ? context.colors.gold500
              : white
              ? context.colors.ink900
              : context.colors.onSurface,
        ),
      ),
    ),
  );
}

class PropertyHeader extends StatelessWidget {
  const PropertyHeader({required this.onBack, this.trailing, super.key});
  final VoidCallback onBack;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
    child: Row(
      children: [
        PropertyAction(
          key: const ValueKey('property-back'),
          icon: 'back',
          label: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: onBack,
        ),
        const Spacer(),
        // Keep syntax compatible with the project's generator analyzer.
        // ignore: use_null_aware_elements
        if (trailing != null) trailing!,
      ],
    ),
  );
}

abstract final class PropertyNavigation {
  static Future<void> back(BuildContext context) async {
    final router = context.router.root;
    if (router.canPop()) {
      await router.maybePop();
    } else {
      await router.replace(const RealEstateRoute());
    }
  }

  static Future<void> adviser(BuildContext context, {Property? property}) =>
      context.router.root.push(
        SupportRoute(
          initialMessage: property == null
              ? context.l10n.property_adviser_draft
              : context.l10n.property_enquiry_draft(
                  PropertyStyles.label(context, property.title),
                  property.reference ?? property.id,
                ),
        ),
      );
}

class PropertyAdvisorCard extends StatelessWidget {
  const PropertyAdvisorCard({required this.onPressed, super.key});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      padding: EdgeInsets.symmetric(horizontal: 18.0.wMin, vertical: 8.0.hMax),
      side: BorderSide(color: context.colors.outline),
    ),
    child: Row(
      children: [
        Container(
          width: 40.0.wMin,
          height: 40.0.wMin,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.gold100,
          ),
          child: PropertyStyles.icon(
            context,
            'advisor',
            size: 22,
            color: context.colors.onSurface,
          ),
        ),
        SizedBox(width: 12.0.wMin),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.property_adviser_title,
                style: PropertyStyles.text(
                  context,
                  AppTypography.propertyCountry,
                ),
              ),
              Text(
                context.l10n.property_adviser_subtitle,
                style: PropertyStyles.text(
                  context,
                  AppTypography.propertyDisclaimer,
                  color: context.colors.accountSupportingText,
                ),
              ),
            ],
          ),
        ),
        PropertyStyles.icon(
          context,
          'advisor_chevron',
          size: 16,
          directional: true,
          color: context.colors.accountSupportingText,
        ),
      ],
    ),
  );
}
