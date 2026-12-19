enum HomeServiceType { citizenship, attestation, realEstate, visa }

/// Public Home content. Counts are display information, never user/session data.
class HomeOverview {
  const HomeOverview({
    required this.programmes,
    required this.countries,
    required this.yearsExperience,
    required this.services,
  });
  final int programmes;
  final int countries;
  final int yearsExperience;
  final List<HomeServiceType> services;
}
