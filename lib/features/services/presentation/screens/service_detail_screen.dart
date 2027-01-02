import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show Bidi;

import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../injection.dart';
import '../../../applications/presentation/screens/application_intake_screen.dart';
import '../../domain/entities/service_detail.dart';
import '../../domain/entities/service_slug.dart';
import '../blocs/service_detail/service_detail_bloc.dart';
import '../widgets/services_styles.dart';
import 'country_dictionary_screen.dart';

@RoutePage()
class ServiceDetailScreen extends StatelessWidget {
  const ServiceDetailScreen({
    @PathParam('slug') required this.slug,
    this.arabicName = '',
    super.key,
  });
  final String slug, arabicName;

  @override
  Widget build(BuildContext context) {
    if (slug == 'country-dictionary') return const CountryDictionaryScreen();
    final service = PublicService.fromSlug(slug);
    return Scaffold(
      key: const ValueKey('service-detail'),
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.router.maybePop()),
        title: Text(context.l10n.services_title),
        backgroundColor: context.colors.surface,
        foregroundColor: context.colors.onSurface,
      ),
      backgroundColor: context.colors.surface,
      body: SafeArea(
        top: false,
        child: !ServiceSlug.valid(slug)
            ? Center(child: Text(context.l10n.page_unavailable_message))
            : BlocProvider(
                key: ValueKey(slug),
                create: (_) =>
                    getIt<ServiceDetailBloc>()
                      ..add(ServiceDetailRequested(slug)),
                child: Builder(
                  builder: (context) {
                    final bloc = context.read<ServiceDetailBloc>();
                    return BlocBuilder<ServiceDetailBloc, ServiceDetailState>(
                      bloc: bloc,
                      builder: (context, state) {
                        if (state is ServiceDetailInitial) {
                          return const SizedBox.shrink();
                        }
                        if (state is ServiceDetailLoading) {
                          return const Center(
                            child: CircularProgressIndicator.adaptive(),
                          );
                        }
                        if (state is ServiceDetailFailure) {
                          return BaseErrorWidget(
                            failure: state.failure,
                            onRetry: () =>
                                bloc.add(ServiceDetailRequested(slug)),
                          );
                        }
                        final detail = state.data!;
                        return _ServiceContent(service, detail, arabicName);
                      },
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _ServiceContent extends StatelessWidget {
  const _ServiceContent(this.service, this.detail, this.arabicName);
  final PublicService? service;
  final String arabicName;
  final ServiceDetail detail;

  @override
  Widget build(BuildContext context) {
    final visa = service == PublicService.visaApplication;
    final title = Directionality.of(context) == TextDirection.rtl
        ? switch (service) {
            PublicService.visaApplication => context.l10n.home_visa_application,
            PublicService.attestation => context.l10n.home_attestation,
            null => arabicName.isEmpty ? detail.name : arabicName,
          }
        : detail.name;
    final heading = ServicesStyles.text(context, AppTypography.servicesSection);
    Widget paragraph(String text) => Text(
      text,
      textDirection: Bidi.detectRtlDirectionality(text)
          ? TextDirection.rtl
          : TextDirection.ltr,
      style: ServicesStyles.text(context, AppTypography.bodyLarge).copyWith(
        fontSize: service == null ? 15 : null,
        height: service == null ? 1.5 : 1.6,
        fontWeight: FontWeight.w400,
      ),
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CircleAvatar(
                radius: 26,
                backgroundColor: context.colors.primary,
                foregroundColor: context.colors.onPrimary,
                child: Icon(switch (service) {
                  PublicService.visaApplication => Icons.flight_takeoff_rounded,
                  PublicService.attestation => Icons.fact_check_outlined,
                  null => Icons.description_outlined,
                }, size: 28),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text(
                title,
                style: ServicesStyles.text(
                  context,
                  AppTypography.servicesTitle,
                ),
              ),
            ),
            if (detail.intro.isNotEmpty) ...[
              const SizedBox(height: 12),
              paragraph(detail.intro),
            ],
            const SizedBox(height: 24),
            for (final section in [
              (context.l10n.citizenship_overview, detail.description),
              (context.l10n.citizenship_steps, detail.steps),
            ])
              if (section.$2.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 16),
                  title: Text(section.$1, style: heading),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [paragraph(section.$2)],
                ),
            const SizedBox(height: 24),
            if (service case final supported?) ...[
              BaseElevatedButton.primary(
                key: const ValueKey('service-start-application'),
                label: context.l10n.intake_new,
                onPressed: () =>
                    ApplicationIntakeScreen.open(context, supported),
              ),
              const SizedBox(height: 12),
            ],
            if (visa) ...[
              BaseElevatedButton.outline(
                key: const ValueKey('service-check-visa'),
                label: context.l10n.visa_check,
                onPressed: () => context.router.root.push(VisaRoute()),
              ),
              const SizedBox(height: 12),
            ],
            BaseElevatedButton(
              key: const ValueKey('service-adviser'),
              outlined: service != null,
              label: context.l10n.citizenship_adviser,
              onPressed: () => context.router.root.push(
                SupportRoute(
                  initialMessage: context.l10n.news_advisor_draft(title),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
