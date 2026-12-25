class BrowsableCommunity {
  const BrowsableCommunity({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.membersCount,
  });
  final int id, membersCount;
  final String name, arabicName;
  String label(bool rtl) => rtl && arabicName.isNotEmpty ? arabicName : name;
}

class CommunityOverview {
  CommunityOverview({
    required this.communities,
    required Set<int> joinedIds,
    this.activeId,
    this.message,
  }) : joinedIds = Set.unmodifiable(joinedIds);
  final List<BrowsableCommunity> communities;
  final Set<int> joinedIds;
  final int? activeId;
  final String? message;
  bool get hasJoined => joinedIds.isNotEmpty;
}
