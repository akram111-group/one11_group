enum ApplicationStatus {
  inProgress,
  actionNeeded,
  submitted,
  completed,
  rejected,
  unknown,
}

enum ApplicationStageState { completed, released, current, pending }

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
    this.number,
    this.tasks = const [],
    this.programme,
    this.formUnavailable = false,
  });
  final String title, arabicTitle;
  final String? description, arabicDescription;
  final ApplicationStageState state;
  final int? number;
  final List<ApplicationTask> tasks;
  final ({int stageId, int formId})? programme;
  final bool formUnavailable;
}

typedef ApplicationMember = ({String id, String name, String reference});
typedef ApplicationVisit = ({int id, DateTime start, String status});

class ApplicationRecord {
  ApplicationRecord({
    required this.id,
    this.reference,
    required this.title,
    required this.arabicTitle,
    required this.status,
    required this.owner,
    this.applicantName,
    required this.submitted,
    required this.type,
    required this.arabicType,
    required this.note,
    required this.arabicNote,
    this.office,
    this.arabicOffice,
    this.deletionPending = false,
    this.familyRoot,
    this.members = const [],
    this.visits = const [],
    this.progressUnavailable = false,
    List<ApplicationStage> stages = const [],
    List<ApplicationDocument> documents = const [],
  }) : stages = List.unmodifiable(stages),
       documents = List.unmodifiable(documents);
  final String id, title, arabicTitle, type, arabicType, note, arabicNote;
  final String? reference;
  final String? office, arabicOffice;
  final ApplicationStatus status;
  final ApplicationOwner owner;
  final String? applicantName;
  String applicantLabel(bool rtl) => applicantName ?? owner.label(rtl);

  /// Date-only submission value; never converted across time zones.
  final DateTime submitted;
  final bool deletionPending;
  final String? familyRoot;
  final List<ApplicationMember> members;
  final List<ApplicationVisit> visits;
  final bool progressUnavailable;
  final List<ApplicationStage> stages;
  final List<ApplicationDocument> documents;
  String label(bool rtl) => rtl ? arabicTitle : title;
}

enum DocumentReview { pending, approved, rejected, originalRequired, unknown }

class ApplicationDocument {
  const ApplicationDocument(
    this.filename,
    this.review,
    this.comment, {
    this.id,
    this.storagePath,
    this.familyRoot,
    this.transfer = false,
    this.shipment = '',
    this.tracking = '',
  });
  final int? id;
  final String? storagePath, familyRoot;
  final bool transfer;
  final String shipment, tracking;
  bool get canReplace =>
      id != null &&
      (review == DocumentReview.rejected || review == DocumentReview.pending);
  final String filename, comment;
  final DocumentReview review;
}

enum FeeStatus {
  paid,
  partial,
  failed,
  pending,
  review,
  rejected,
  originalRequired,
  unknown,
}

/// Amounts are decimal strings from the server. Never infer a balance or currency.
class ApplicationFee {
  const ApplicationFee({
    required this.title,
    required this.arabicTitle,
    required this.status,
    this.currency,
    this.price,
    this.paid,
    this.remaining,
    this.dueDate,
  });

  final String title, arabicTitle;
  final FeeStatus status;
  final String? currency, price, paid, remaining;
  final DateTime? dueDate;
}

enum TaskReview { pending, submitted, approved, rejected, original, unknown }

enum TaskResponseType { input, appointment, select }

enum TaskMeeting { virtual, physical }

class ApplicationTask {
  const ApplicationTask({
    required this.stageId,
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.review,
    required this.upload,
    this.familyRoot,
    this.choices = const [],
    this.formId,
    this.answerId,
    this.webOnly = false,
    this.attachment,
    this.comment = '',
    this.shipment = '',
    this.tracking = '',
    this.responseType,
    this.meeting,
    this.location = '',
    this.slots = const [],
  });
  final int stageId, id;
  final int? formId, answerId;
  final bool webOnly;
  bool matches(ApplicationTask other) =>
      stageId == other.stageId &&
      id == other.id &&
      formId == other.formId &&
      answerId == other.answerId;
  final String title, arabicTitle;
  final TaskReview review;
  final bool upload;
  final String? familyRoot, attachment;
  final List<({String en, String ar})> choices;
  final String comment, shipment, tracking;
  final TaskResponseType? responseType;
  final TaskMeeting? meeting;
  final String location;
  // UAE wall times, represented like Appointment.displayStart.
  final List<DateTime> slots;
  bool get canRespond =>
      responseType != null &&
      (title.isNotEmpty || arabicTitle.isNotEmpty) &&
      (review == TaskReview.pending || review == TaskReview.rejected);

  String label(bool rtl) => rtl ? arabicTitle : title;
  bool get acceptsFile =>
      upload && (review == TaskReview.pending || review == TaskReview.rejected);
}
