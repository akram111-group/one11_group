import 'package:injectable/injectable.dart';
import '../../../domain/entities/home_overview.dart';

/// Bundled Figma content while the real Home API contract is pending.
/// These figures are not live availability or a fetched backend response.
@lazySingleton
class HomeDesignContent {
  HomeOverview read() => const HomeOverview(
    programmes: 12,
    countries: 40,
    yearsExperience: 15,
    services: [
      HomeServiceType.citizenship,
      HomeServiceType.attestation,
      HomeServiceType.realEstate,
      HomeServiceType.visa,
    ],
  );
}
