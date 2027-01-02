import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/service_detail.dart';

abstract interface class ServiceDetailRepository {
  Future<Either<Failure, ServiceDetail>> getDetail(String slug);
  Future<Either<Failure, List<DictionaryCountry>>> getDictionary();
}
