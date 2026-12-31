import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../../../features/home/presentation/screens/home_overview_screen.dart';
import '../../../features/services/presentation/screens/services_screen.dart';
import '../../../features/services/presentation/screens/service_detail_screen.dart';
import '../../../features/applications/presentation/screens/applications_screen.dart';
import '../../../features/appointments/presentation/screens/appointments_screen.dart';
import '../../../features/account/presentation/screens/account_screen.dart';
import '../../../features/account/presentation/screens/personal_details_screen.dart';
import '../../../features/account/presentation/screens/safety_box_pin_screen.dart';
import '../../../features/account/presentation/screens/account_security_screen.dart';
import '../../../features/account/domain/entities/pin_reset_token.dart';
import '../../../features/support/presentation/screens/contact_us_screen.dart';
import '../../../features/support/presentation/screens/support_screen.dart';
import '../../../features/calculator/presentation/screens/calculator_screen.dart';
import '../../../features/calculator/domain/entities/calculator_programme.dart';
import '../../../features/calculator/presentation/screens/calculator_applicant_screen.dart';
import '../../../features/calculator/domain/entities/calculator_applicant.dart';
import '../../../features/calculator/presentation/screens/calculator_household_screen.dart';
import '../../../features/calculator/domain/entities/calculator_household.dart';
import '../../../features/calculator/presentation/screens/calculator_result_screen.dart';
import '../../../features/visa/presentation/screens/visa_screen.dart';
import '../../../features/visa/domain/entities/visa_selection.dart';
import '../../../features/visa/domain/entities/visa_requirements.dart';
import '../../../features/visa/presentation/screens/visa_requirements_screen.dart';
import '../../../features/news/presentation/screens/news_screen.dart';
import '../../../features/news/domain/entities/news_catalogue.dart';
import '../../../features/news/presentation/screens/news_article_screen.dart';
import '../../../features/applications/presentation/screens/applications_overview_screen.dart';
import '../../../features/applications/presentation/screens/application_detail_screen.dart';
import '../../../features/account/presentation/screens/account_overview_screen.dart';
import '../../../features/payments/presentation/screens/payments_screen.dart';
import '../../../features/payments/presentation/screens/payment_detail_screen.dart';
import '../../../features/citizenship/presentation/screens/citizenship_screen.dart';
import '../../../features/citizenship/presentation/screens/citizenship_country_screen.dart';
import '../../../features/real_estate/presentation/screens/real_estate_screen.dart';
import '../../../features/real_estate/presentation/screens/property_listing_screen.dart';
import '../../../features/real_estate/presentation/screens/property_detail_screen.dart';
import 'auth_guard.dart';
import 'portal_access_guard.dart';
import '../../../features/community/presentation/screens/community_browser_screen.dart';
import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/settings/presentation/screens/settings_screen.dart';
import '../../../features/welcome/presentation/screens/welcome_screen.dart';
import '../../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../../features/safety_box/presentation/screens/save_box_screen.dart';
import '../../../features/auth/presentation/screens/password_recovery_screen.dart';
import '../../../features/auth/domain/repositories/password_recovery_repository.dart';
import '../../../features/auth/presentation/screens/verification_screen.dart';
import '../../../features/auth/domain/entities/sign_in_result.dart';
import '../../../features/auth/presentation/screens/create_account_screen.dart';
import '../../../features/auth/presentation/screens/uae_pass_sign_up_screen.dart';
import '../../../features/auth/presentation/auth_destination.dart';
import '../../../features/auth/domain/entities/registration_result.dart';

part 'app_router.gr.dart';

@lazySingleton
@AutoRouterConfig(replaceInRouteName: 'Screen,Route')
class AppRouter extends RootStackRouter {
  AppRouter(this._authGuard, this._portalGuard);
  final AuthGuard _authGuard;
  final PortalAccessGuard _portalGuard;

  // Keep the Visa help destination distinct while sharing Support transitions.
  static Widget _supportTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
    child: child,
  );

  static const visaHelp = PageRouteInfo<void>('VisaHelpRoute');

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: WelcomeRoute.page, initial: true),
    AutoRoute(page: SignInRoute.page, path: '/sign-in'),
    AutoRoute(page: SaveBoxRoute.page, path: '/save-box', guards: [_authGuard]),
    AutoRoute(page: PasswordRecoveryRoute.page, path: '/forgot-password'),
    AutoRoute(page: AccountSecurityRoute.page, path: '/account/security'),
    AutoRoute(page: VerificationRoute.page, path: '/sign-in/verification'),
    AutoRoute(page: CreateAccountRoute.page, path: '/create-account'),
    AutoRoute(page: UaePassSignUpRoute.page, path: '/sign-up/uae-pass'),
    AutoRoute(
      page: HomeRoute.page,
      path: '/home',
      children: [
        AutoRoute(page: HomeOverviewRoute.page, path: ''),
        AutoRoute(page: ServicesRoute.page, path: 'services'),
        AutoRoute(
          page: ApplicationsRoute.page,
          path: 'applications',
          children: [
            AutoRoute(
              page: ApplicationsOverviewRoute.page,
              path: '',
              initial: true,
            ),
            AutoRoute(
              page: ApplicationDetailRoute.page,
              path: ':applicationId',
              guards: [_authGuard],
            ),
          ],
        ),
        AutoRoute(
          page: AppointmentsRoute.page,
          path: 'appointments',
          guards: [_portalGuard],
        ),
        AutoRoute(
          page: AccountRoute.page,
          path: 'account',
          children: [
            AutoRoute(page: AccountOverviewRoute.page, path: '', initial: true),
            AutoRoute(
              page: PaymentsRoute.page,
              path: 'payments',
              guards: [_authGuard],
            ),
          ],
        ),
      ],
    ),
    AutoRoute(
      page: PersonalDetailsRoute.page,
      path: '/account/personal-details',
      guards: [_authGuard],
    ),
    AutoRoute(
      page: SafetyBoxPinRoute.page,
      path: '/account/safety-box-pin',
      guards: [_authGuard],
    ),
    AutoRoute(
      page: PaymentDetailRoute.page,
      path: '/payments/:invoiceId',
      guards: [_authGuard],
    ),
    AutoRoute(page: CitizenshipRoute.page, path: '/citizenship'),
    AutoRoute(
      page: CitizenshipCountryRoute.page,
      path: '/citizenship/:countryId',
    ),
    AutoRoute(page: ServiceDetailRoute.page, path: '/services/:slug'),
    AutoRoute(page: NewsRoute.page, path: '/news'),
    AutoRoute(
      page: CommunityBrowserRoute.page,
      path: '/communities',
      guards: [_authGuard],
    ),
    AutoRoute(page: RealEstateRoute.page, path: '/real-estate'),
    AutoRoute(
      page: PropertyListingRoute.page,
      path: '/real-estate/countries/:countryId',
    ),
    AutoRoute(
      page: PropertyDetailRoute.page,
      path: '/real-estate/properties/:propertyId',
    ),
    AutoRoute(page: NewsArticleRoute.page, path: '/news/:articleId'),
    CustomRoute<void>(
      page: ContactUsRoute.page,
      durationInMilliseconds: 200,
      reverseDurationInMilliseconds: 200,
      transitionsBuilder: _supportTransition,
      path: '/contact-us',
    ),
    CustomRoute<void>(
      page: SupportRoute.page,
      durationInMilliseconds: 200,
      reverseDurationInMilliseconds: 200,
      transitionsBuilder: _supportTransition,
      path: '/support',
      guards: [_portalGuard],
    ),
    AutoRoute(page: CalculatorRoute.page, path: '/calculator'),
    AutoRoute(page: VisaRoute.page, path: '/visa'),
    AutoRoute(page: VisaRequirementsRoute.page, path: '/visa/requirements'),
    CustomRoute<void>(
      page: PageInfo(visaHelp.routeName, builder: SupportRoute.page.builder),
      path: '/visa/help',
      guards: [_portalGuard],
      durationInMilliseconds: 200,
      reverseDurationInMilliseconds: 200,
      transitionsBuilder: _supportTransition,
    ),
    AutoRoute(page: CalculatorResultRoute.page, path: '/calculator/estimate'),
    AutoRoute(
      page: CalculatorHouseholdRoute.page,
      path: '/calculator/household',
    ),
    AutoRoute(
      page: CalculatorApplicantRoute.page,
      path: '/calculator/applicant',
    ),
    AutoRoute(page: SettingsRoute.page, path: '/settings'),
  ];
}
