import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/payments_repository.dart';

/// Public Figma examples, never customer invoices or a working checkout.
@LazySingleton(as: PaymentsRepository)
class DesignPaymentsRepository implements PaymentsRepository {
  List<Invoice> get _invoices => [
    Invoice(
      id: 'INV-2041-02',
      title: 'Government processing fee',
      arabicTitle: 'رسوم المعالجة الحكومية',
      applicationId: 'CBI-2041',
      application: 'Antigua & Barbuda · Citizenship',
      arabicApplication: 'أنتيغوا وبربودا · الجنسية',
      status: InvoiceStatus.due,
      amount: const InvoiceAmount(2750000),
      dueDate: DateTime.utc(2026, 11, 5),
      lines: const [
        InvoiceLine(
          'Government processing fee',
          'رسوم المعالجة الحكومية',
          InvoiceAmount(2619000),
        ),
        InvoiceLine('VAT 5%', 'ضريبة القيمة المضافة ٥٪', InvoiceAmount(131000)),
      ],
    ),
    Invoice(
      id: 'INV-2041-03',
      title: 'Due diligence fee',
      arabicTitle: 'رسوم العناية الواجبة',
      applicationId: 'CBI-2041',
      application: 'Antigua & Barbuda · Citizenship',
      arabicApplication: 'أنتيغوا وبربودا · الجنسية',
      status: InvoiceStatus.overdue,
      amount: const InvoiceAmount(920000),
      dueDate: DateTime.utc(2026, 10, 28),
    ),
    Invoice(
      id: 'INV-2041-01',
      title: 'Service fee, first instalment',
      arabicTitle: 'رسوم الخدمة، الدفعة الأولى',
      applicationId: 'CBI-2041',
      application: 'Antigua & Barbuda · Citizenship',
      arabicApplication: 'أنتيغوا وبربودا · الجنسية',
      status: InvoiceStatus.paid,
      amount: const InvoiceAmount(1837500),
      dueDate: DateTime.utc(2026, 10, 12),
      paidDate: DateTime.utc(2026, 10, 12),
    ),
    Invoice(
      id: 'INV-1987-01',
      title: 'Attestation, 3 documents',
      arabicTitle: 'تصديق ٣ مستندات',
      applicationId: 'ATT-1987',
      application: 'Document attestation',
      arabicApplication: 'تصديق المستندات',
      status: InvoiceStatus.paid,
      amount: const InvoiceAmount(126000),
      dueDate: DateTime.utc(2026, 9, 2),
      paidDate: DateTime.utc(2026, 9, 2),
    ),
  ];
  @override
  Future<Either<Failure, List<Invoice>>> getInvoices({
    String? applicationId,
  }) async => Right(
    List.unmodifiable(
      _invoices.where(
        (invoice) =>
            applicationId == null || invoice.applicationId == applicationId,
      ),
    ),
  );
  @override
  Future<Either<Failure, Invoice>> getInvoice(String id) async {
    for (final invoice in _invoices) {
      if (invoice.id == id) return Right(invoice);
    }
    return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
  }
}
