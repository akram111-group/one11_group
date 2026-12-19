class CommunityChoice {
  const CommunityChoice({
    required this.id,
    required this.name,
    this.arabicName,
  });
  final String id, name;
  final String? arabicName;
  String label(bool arabic) => arabic ? arabicName ?? name : name;
}

/// Profile and valid choices returned by the community setup endpoint.
class CommunitySetup {
  CommunitySetup({
    required this.name,
    required this.mobile,
    required List<CommunityChoice> nationalities,
    required List<CommunityChoice> communities,
    this.avatar,
    this.nationalityId,
    this.communityId,
    this.occupation = '',
  }) : nationalities = List.unmodifiable(nationalities),
       communities = List.unmodifiable(communities);
  final String name, mobile, occupation;
  final Uri? avatar;
  final String? nationalityId, communityId;
  final List<CommunityChoice> nationalities, communities;
}

/// Contact details are deliberately not part of the public join payload.
class CommunityMembershipInput {
  const CommunityMembershipInput({
    required this.nationalityId,
    required this.communityId,
    this.occupation,
  });
  final String nationalityId, communityId;
  final String? occupation;
}
