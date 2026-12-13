class VisaText {
  const VisaText(this.english, this.arabic);
  final String english, arabic;
  String label(bool rtl) => rtl ? arabic : english;
}

enum VisaRequirementIcon {
  visa,
  online,
  exemption,
  document,
  arrival,
  health,
  prevention,
}

class VisaRequirementItem {
  const VisaRequirementItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    this.link,
    this.linkLabel,
  });
  final String id;
  final VisaRequirementIcon icon;
  final VisaText title, description;
  final Uri? link;
  final VisaText? linkLabel;
}

class VisaRequirementSection {
  VisaRequirementSection({
    required this.id,
    required this.title,
    required List<VisaRequirementItem> items,
  }) : items = List.unmodifiable(items);
  final String id;
  final VisaText title;
  final List<VisaRequirementItem> items;
}

sealed class VisaRequirementsOutcome {
  const VisaRequirementsOutcome();
}

class VisaRequirementsUnavailable extends VisaRequirementsOutcome {
  const VisaRequirementsUnavailable();
}

class VisaRequirements extends VisaRequirementsOutcome {
  VisaRequirements({
    required this.title,
    required this.description,
    required this.attribution,
    required List<VisaRequirementSection> sections,
    this.isReference = false,
  }) : sections = List.unmodifiable(sections);
  final VisaText title, description, attribution;
  final List<VisaRequirementSection> sections;
  final bool isReference;
}
