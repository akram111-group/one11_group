import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/suggestion.dart';
import '../../domain/repositories/suggestion_repository.dart';
import '../datasources/suggestion_remote_datasource.dart';

@LazySingleton(as: SuggestionRepository)
class SuggestionRepositoryImpl extends BaseRepositoryImpl
    implements SuggestionRepository {
  SuggestionRepositoryImpl(this.remote);
  final SuggestionRemoteDataSource remote;
  @override
  Future<Either<Failure, Unit>> send(Suggestion suggestion) =>
      request(() async {
        final name = suggestion.firstName.trim();
        final email = suggestion.email.trim();
        final body = suggestion.message.trim();
        final formattedMobile = suggestion.mobile?.trim() ?? '';
        final mobile = formattedMobile.replaceAll(RegExp(r'[^0-9]'), '');
        if (name.isEmpty ||
            name.runes.length > 255 ||
            email.isEmpty ||
            body.isEmpty ||
            (formattedMobile.isNotEmpty &&
                (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(formattedMobile) ||
                    mobile.length < 7 ||
                    mobile.length > 15))) {
          throw const FormatException('Invalid suggestion input');
        }
        final response = await remote.submit({
          'name': name,
          'email': email,
          'body': body,
          if (mobile.isNotEmpty) 'mobile': mobile,
        });
        final data = response.data;
        if (response.response.statusCode != 201 ||
            data is! Map ||
            data['message'] is! String ||
            (data['message'] as String).trim().isEmpty ||
            data['errors'] != null ||
            data['error'] != null ||
            data['data'] is! Map) {
          throw const FormatException('Invalid suggestion acknowledgement');
        }
        final id = (data['data'] as Map)['id'];
        if (id is! int || id <= 0) {
          throw const FormatException('Invalid suggestion ID');
        }
        return unit;
      });
}
