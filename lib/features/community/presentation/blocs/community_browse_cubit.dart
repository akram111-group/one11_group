import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/community_overview.dart';
import '../../domain/repositories/community_browse_repository.dart';

@injectable
class CommunityBrowseCubit extends RequestCubit<CommunityOverview> {
  CommunityBrowseCubit(this.repository);
  final CommunityBrowseRepository repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(repository.getOverview);
  }
}
