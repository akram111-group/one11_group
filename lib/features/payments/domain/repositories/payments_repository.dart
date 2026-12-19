import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/invoice.dart';

abstract class PaymentsRepository {
  Future<Either<Failure, List<Invoice>>> getInvoices({String? applicationId});
  Future<Either<Failure, Invoice>> getInvoice(String id);
}
