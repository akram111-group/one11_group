enum ApplicationStatus { inProgress, actionNeeded, submitted, completed }

enum ApplicationStageState { completed, current, pending }

class ApplicationOwner {
  const ApplicationOwner(this.id, this.name, this.arabicName);
  final String id, name, arabicName;
  String label(bool rtl) => rtl ? arabicName : name;
}

class ApplicationStage {
  const ApplicationStage(
    this.title,
    this.arabicTitle,
    this.state, {
    this.description,
    this.arabicDescription,
  });
  final String title, arabicTitle;
  final String? description, arabicDescription;
  final ApplicationStageState state;
}

class ApplicationRecord {
  ApplicationRecord({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.status,
    required this.owner,
    required this.submitted,
    required this.type,
    required this.arabicType,
    required this.note,
    required this.arabicNote,
    this.office,
    this.arabicOffice,
    List<ApplicationStage> stages = const [],
  }) : stages = List.unmodifiable(stages);
  final String id, title, arabicTitle, type, arabicType, note, arabicNote;
  final String? office, arabicOffice;
  final ApplicationStatus status;
  final ApplicationOwner owner;

  /// Date-only submission value; never converted across time zones.
  final DateTime submitted;
  final List<ApplicationStage> stages;
  String label(bool rtl) => rtl ? arabicTitle : title;
}
