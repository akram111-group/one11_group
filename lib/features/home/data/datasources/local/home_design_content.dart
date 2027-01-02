import 'package:injectable/injectable.dart';
import '../../../domain/entities/home_overview.dart';

/// Approved static marketing numbers and an explicit design-fixture catalogue.
/// Production replaces the cards with API results; these figures stay static
/// until their separate backend contract is confirmed.
@lazySingleton
class HomeDesignContent {
  HomeOverview read() => HomeOverview.marketing.withServices(const [
    HomeService(id: 3, slug: 'citizenship-by-investment'),
    HomeService(id: 6, slug: 'document-attestation'),
    HomeService(id: 13, slug: 'real-estate'),
    HomeService(id: 42, slug: 'visa-application'),
  ], statisticsVerified: true);
}
