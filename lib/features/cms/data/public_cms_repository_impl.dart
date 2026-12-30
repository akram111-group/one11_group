import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../core/data/repositories/base_repository_impl.dart';
import '../../../core/data/utils/api_fields.dart';
import '../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../core/domain/entities/failures.dart';
import '../domain/public_cms_repository.dart';

@LazySingleton(as: PublicCmsRepository)
class PublicCmsRepositoryImpl extends BaseRepositoryImpl
    implements PublicCmsRepository {
  PublicCmsRepositoryImpl(this._dio);
  final Dio _dio;

  Future<ApiRow> _public(String endpoint) async {
    final response = await _dio.get<dynamic>(
      'cms/public/$endpoint',
      options: Options(extra: {AuthInterceptor.skipAuth: true}),
    );
    if (response.statusCode != 200) {
      throw const FormatException('Unexpected CMS status');
    }
    return row(row(response.data)['data']);
  }

  @override
  Future<Either<Failure, FooterContacts>> contacts() => request(() async {
    final data = await _public('footer');
    final email = stringField(data['email']);
    final phone = stringField(data['whatsapp_phone']);
    final links = <String, Uri>{};
    for (final key in const [
      'facebook',
      'instagram',
      'tiktok',
      'x',
      'whatsapp_channel',
      'telegram',
      'youtube',
    ]) {
      final url = stringField(data['${key}_url']);
      final uri = Uri.tryParse(url);
      if (url.length <= 2048 &&
          uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty) {
        links[key] = uri;
      }
    }
    return (
      email:
          email.length <= 254 &&
              RegExp(r'^[^\s@?#]+@[^\s@?#]+\.[^\s@?#]+$').hasMatch(email)
          ? email
          : null,
      whatsapp: RegExp(r'^[1-9][0-9]{6,14}$').hasMatch(phone) ? phone : null,
      socials: Map<String, Uri>.unmodifiable(links),
    );
  });

  @override
  Future<Either<Failure, List<HomeStatistic>>> statistics() => request(
    () async {
      final data = await _public('homepage-statistics');
      final list = rows(data['statistics']);
      if (list.length > 50) throw const FormatException('Too many statistics');
      return List<HomeStatistic>.unmodifiable(
        list.map((item) {
          final label = requiredText(item['label']);
          final value = requiredText(item['value']);
          if (label.runes.length > 100 || value.runes.length > 30) {
            throw const FormatException('Invalid statistic');
          }
          return (label: label, value: value);
        }),
      );
    },
  );
}
