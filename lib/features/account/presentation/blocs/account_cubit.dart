import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/repositories/account_repository.dart';

@injectable
class AccountCubit extends RequestCubit<AccountOverview> {
  AccountCubit(this._repository);
  final AccountRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(_repository.getOverview);
  }

  Future<void> updatePreferences({
    bool? biometricSignIn,
    bool? notifications,
  }) async {
    if (isClosed ||
        state.status == RequestStatus.loading ||
        state.data == null) {
      return;
    }
    await run(
      () => _repository.updatePreferences(
        biometricSignIn: biometricSignIn,
        notifications: notifications,
      ),
    );
  }
}
