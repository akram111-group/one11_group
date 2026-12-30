import '../repositories/application_files.dart';

enum FamilyRelationship { spouse, child, parents, sibling }

enum ChildGender { male, female }

/// A reviewed member and their own attachments, kept together when reordering
/// or removing members. Only the wire format uses positional indexes.
class FamilyMemberDraft {
  FamilyMemberDraft({
    required this.relationship,
    this.gender,
    this.first = '',
    this.last = '',
    this.birth,
    List<ApplicationFile> files = const [],
    this.link = '',
  }) : files = List.unmodifiable(files);

  final FamilyRelationship relationship;
  final ChildGender? gender;
  final String first, last, link;
  final DateTime? birth;
  final List<ApplicationFile> files;

  int get bytes => files.fold(0, (total, file) => total + file.bytes.length);

  static bool validLink(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.userInfo.isEmpty &&
        !uri.hasPort &&
        !text.contains(RegExp(r'[\s\\]')) &&
        const {
          'we.tl',
          'wetransfer.com',
          'www.wetransfer.com',
        }.contains(uri.host) &&
        uri.pathSegments.any((s) => s.trim().isNotEmpty);
  }

  bool validFor({required bool visa, required DateTime today}) {
    if ((relationship == FamilyRelationship.child) != (gender != null)) {
      return false;
    }
    if (visa) {
      final date = birth;
      return first.trim().isNotEmpty &&
          last.trim().isNotEmpty &&
          date != null &&
          date.year >= 1900 &&
          !DateTime(
            date.year,
            date.month,
            date.day,
          ).isAfter(DateTime(today.year, today.month, today.day)) &&
          files.isEmpty &&
          link.isEmpty;
    }
    return first.isEmpty &&
        last.isEmpty &&
        birth == null &&
        (files.isNotEmpty
            ? link.isEmpty &&
                  files.every(
                    (file) => file.validFor(ApplicationFile.maxIntakeBytes),
                  )
            : validLink(link));
  }
}
