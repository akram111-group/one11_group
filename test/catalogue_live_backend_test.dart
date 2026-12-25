import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/citizenship/domain/repositories/citizenship_repository.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_estimate.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';

class _LiveHttp extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'dev public catalogues and synthetic estimate only',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        SharedPreferences.setMockInitialValues({});
        FlutterSecureStorage.setMockInitialValues({});
        await configureInjection('dev');
        addTearDown(resetInjection);
        expect(getIt<Configuration>().baseUrl, 'https://app111.mutant.ae/api/');
        final dio = getIt<Dio>();
        dio.options.followRedirects = false;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.headers['Authorization'] != null ||
                  options.uri.host != 'app111.mutant.ae' ||
                  (options.method != 'GET' &&
                      !(options.method == 'POST' &&
                          options.uri.path == '/api/program-calculator'))) {
                return handler.reject(DioException(requestOptions: options));
              }
              handler.next(options);
            },
          ),
        );
        final options = (await getIt<VisaRepository>().getOptions()).getOrElse(
          () => fail('Country list'),
        );
        expect(options.destinations.any((e) => e.id == 'AE'), isTrue);
        final calculator = getIt<CalculatorRepository>();
        final programmes = (await calculator.getCatalogue())
            .getOrElse(() => fail('Programmes'))
            .programmes;
        final programme = programmes.first;
        final nationalities = (await calculator.getApplicantOptions(
          programme.id,
        )).getOrElse(() => fail('Nationalities')).nationalities;
        final estimate = await calculator.getEstimate(
          CalculatorEstimateRequest(
            applicant: CalculatorApplicantDetails(
              programme: programme,
              nationality: nationalities.firstWhere((n) => n.id == '222'),
              age: 35,
            ),
            household: CalculatorHouseholdDraft(const {}),
          ),
        );
        expect(estimate.getOrElse(() => fail('Quote')), isA<ProgrammeQuote>());
        final citizenship = getIt<CitizenshipRepository>();
        expect((await citizenship.getOverview()).isRight(), isTrue);
        final countries = (await citizenship.getCountries()).getOrElse(
          () => fail('Citizenship'),
        );
        expect(
          (await citizenship.getCountry(countries.first.id)).isRight(),
          isTrue,
        );
        final properties = getIt<RealEstateRepository>();
        final locations = (await properties.getCountries()).getOrElse(
          () => fail('Locations'),
        );
        final listings = (await properties.getProperties(
          locations.first.id,
        )).getOrElse(() => fail('Listings'));
        final property = listings.properties.first;
        final detail = (await properties.getProperty(
          property.id,
        )).getOrElse(() => fail('Property detail'));
        expect(detail.property.id, property.id);
        expect(detail.property.countryId, locations.first.id);
      }, _LiveHttp());
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: !const bool.fromEnvironment('RUN_CATALOGUE_LIVE_READS'),
  );
}
