import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/personal_details.dart';
import '../../domain/entities/profile_photo_upload.dart';
import '../../domain/repositories/account_repository.dart';

@injectable
class PersonalDetailsCubit extends RequestCubit<PersonalDetails> {
  PersonalDetailsCubit(this._repository);
  final AccountRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(_repository.getPersonalDetails);
  }

  Future<void> save(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  }) async {
    if (isClosed ||
        state.status == RequestStatus.loading ||
        state.data == null) {
      return;
    }
    await run(() => _repository.savePersonalDetails(details, photo: photo));
  }
}
