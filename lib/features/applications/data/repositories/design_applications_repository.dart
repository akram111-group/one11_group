import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

/// Public Figma examples used only in design previews and tests.
class DesignApplicationsRepository implements ApplicationsRepository {
  @override
  Future<Either<Failure, List<ApplicationFee>>> getFees(
    String applicationId,
  ) async => const Right([]);

  static const ahmed = ApplicationOwner(
    'design-ahmed',
    'Ahmed Al Mansoori',
    'أحمد المنصوري',
  );
  static const fatima = ApplicationOwner(
    'design-fatima',
    'Fatima Al Mansoori',
    'فاطمة المنصوري',
  );
  List<ApplicationRecord> _records({bool detail = false}) => [
    ApplicationRecord(
      id: 'CBI-2041',
      title: 'Citizenship by Investment',
      arabicTitle: 'الجنسية بالاستثمار',
      status: ApplicationStatus.inProgress,
      owner: ahmed,
      submitted: DateTime.utc(2026, 10, 3),
      type: 'Antigua & Barbuda · Family',
      arabicType: 'أنتيغوا وبربودا · عائلة',
      // The list summarizes the current stage. Details show the timeline.
      note: detail ? '' : 'Current stage: Due diligence by the programme unit',
      arabicNote: detail
          ? ''
          : 'المرحلة الحالية: العناية الواجبة من وحدة البرنامج',
      office: 'Dubai, Business Bay',
      arabicOffice: 'دبي، الخليج التجاري',
      stages: const [
        ApplicationStage(
          'Application started',
          'بدء الطلب',
          ApplicationStageState.completed,
          description: 'Completed',
          arabicDescription: 'مكتمل',
        ),
        ApplicationStage(
          'Passport uploaded',
          'رفع جواز السفر',
          ApplicationStageState.completed,
          description: 'Completed',
          arabicDescription: 'مكتمل',
        ),
        ApplicationStage(
          'Identity verified',
          'التحقق من الهوية',
          ApplicationStageState.completed,
          description: 'Completed',
          arabicDescription: 'مكتمل',
        ),
        ApplicationStage(
          'Due diligence',
          'العناية الواجبة',
          ApplicationStageState.current,
          description: 'Current stage · Estimated 4–8 weeks',
          arabicDescription: 'المرحلة الحالية · المدة المتوقعة ٤–٨ أسابيع',
        ),
        ApplicationStage(
          'Government approval',
          'الموافقة الحكومية',
          ApplicationStageState.pending,
        ),
        ApplicationStage(
          'Passport issued',
          'إصدار جواز السفر',
          ApplicationStageState.pending,
        ),
      ],
    ),
    ApplicationRecord(
      id: 'VIS-2102',
      title: 'Visa application, Schengen',
      arabicTitle: 'طلب تأشيرة شنغن',
      status: ApplicationStatus.actionNeeded,
      owner: ahmed,
      submitted: DateTime.utc(2026, 10, 18),
      type: 'Short stay · Individual',
      arabicType: 'إقامة قصيرة · فرد',
      note: 'We need from you: Bank statement, last 3 months',
      arabicNote: 'المطلوب منك: كشف حساب بنكي لآخر ٣ أشهر',
    ),
    ApplicationRecord(
      id: 'ATT-1987',
      title: 'Document attestation',
      arabicTitle: 'تصديق المستندات',
      status: ApplicationStatus.completed,
      owner: fatima,
      submitted: DateTime.utc(2026, 8, 20),
      type: '3 documents · Standard',
      arabicType: '٣ مستندات · عادي',
      note: 'Collect by: 15 Nov 2026',
      arabicNote: 'الاستلام بحلول: ١٥ نوفمبر ٢٠٢٦',
    ),
    ApplicationRecord(
      id: 'RBI-2088',
      title: 'Residency by Investment',
      arabicTitle: 'الإقامة بالاستثمار',
      status: ApplicationStatus.submitted,
      owner: ahmed,
      submitted: DateTime.utc(2026, 10, 25),
      type: 'Greece · Golden Visa',
      arabicType: 'اليونان · التأشيرة الذهبية',
      note: 'Status: Submitted to the Greek authorities',
      arabicNote: 'الحالة: تم التقديم إلى السلطات اليونانية',
    ),
  ];
  @override
  Future<Either<Failure, List<ApplicationRecord>>> getApplications() async =>
      Right(List.unmodifiable(_records()));
  @override
  Future<Either<Failure, ApplicationRecord>> getApplication(
    String id, {
    String? familyRoot,
  }) async {
    for (final record in _records(detail: true)) {
      if (record.id == id) return Right(record);
    }
    return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
  }
}
