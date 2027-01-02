import '../../../services/domain/entities/service_slug.dart';

enum HomeServiceType { citizenship, attestation, realEstate, visa }

/// Public Home content. Counts are display information, never user/session data.
class HomeOverview {
  // Placeholder for Quick Access. Unverified counts stay hidden on live cards.
  static const marketing = HomeOverview(
    programmes: 12,
    countries: 40,
    yearsExperience: 15,
    services: [],
    statisticsVerified: false,
  );

  const HomeOverview({
    required this.programmes,
    required this.countries,
    required this.yearsExperience,
    required this.services,
    this.statisticsVerified = true,
  });
  final int programmes;
  final int countries;
  final int yearsExperience;
  final List<HomeService> services;
  final bool statisticsVerified;

  HomeOverview withServices(
    List<HomeService> value, {
    bool statisticsVerified = false,
  }) => HomeOverview(
    programmes: programmes,
    countries: countries,
    yearsExperience: yearsExperience,
    services: List.unmodifiable(value),
    statisticsVerified: statisticsVerified,
  );
}

class HomeService {
  const HomeService({
    required this.id,
    required this.slug,
    this.englishName = '',
    this.arabicName = '',
    this.image,
  });
  final int id;
  final String slug, englishName, arabicName;
  final Uri? image;
  HomeServiceType? get type => switch (slug) {
    'citizenship-by-investment' => HomeServiceType.citizenship,
    'document-attestation' => HomeServiceType.attestation,
    ServiceSlug.estate || ServiceSlug.estateAlias => HomeServiceType.realEstate,
    'visa-application' => HomeServiceType.visa,
    _ => null,
  };
  String get key => type?.name ?? 'api-$id';
}

class HomeServicePage {
  const HomeServicePage({
    required this.services,
    required this.page,
    required this.hasMore,
  });
  final List<HomeService> services;
  final int page;
  final bool hasMore;
}
