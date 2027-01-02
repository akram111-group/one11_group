import 'package:dartz/dartz.dart';
import 'package:one11_group/features/cms/domain/public_cms_repository.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/injection.dart';

class CmsFixture implements PublicCmsRepository {
  List<HomeStatistic> items = const [
    (label: 'Programmes', value: '12'),
    (label: 'Countries', value: '40+'),
    (label: 'Experience', value: '15 yrs'),
  ];
  FooterContacts footer = (
    email: 'info@111group.ae',
    whatsapp: '97143851115',
    socials: {
      'youtube': Uri.parse('https://youtube.com/@example'),
      'whatsapp_channel': Uri.parse('https://whatsapp.com/channel/example'),
    },
  );
  @override
  Future<Either<Failure, FooterContacts>> contacts() async => Right(footer);
  @override
  Future<Either<Failure, List<HomeStatistic>>> statistics() async =>
      Right(items);
  Future<void> install() async {
    await getIt.unregister<PublicCmsRepository>();
    getIt.registerSingleton<PublicCmsRepository>(this);
  }
}
