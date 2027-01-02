import 'package:dartz/dartz.dart';
import '../../../core/domain/entities/failures.dart';

typedef HomeStatistic = ({String label, String value});
typedef FooterContacts = ({
  String? email,
  String? whatsapp,
  Map<String, Uri> socials,
});

abstract interface class PublicCmsRepository {
  Future<Either<Failure, FooterContacts>> contacts();
  Future<Either<Failure, List<HomeStatistic>>> statistics();
}
