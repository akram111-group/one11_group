import 'package:dartz/dartz.dart';

import '../../../core/data/repositories/base_repository_impl.dart';
import '../../../core/domain/entities/failures.dart';
import 'notification_api.dart';

/// The inbox uses the same authenticated client as device registration.
class NotificationsRepository extends BaseRepositoryImpl {
  NotificationsRepository({required this.api});
  final NotificationApi api;

  Future<Either<Failure, InboxPage>> fetchNotifications({
    required int revision,
    required InboxFeed feed,
    required int page,
    required int? communityId,
    required bool arabic,
  }) => request(
    () => api.page(
      revision,
      feed,
      page: page,
      communityId: communityId,
      arabic: arabic,
    ),
  );

  Future<Either<Failure, void>> markGeneralRead(int revision, String id) =>
      request(() => api.markGeneralRead(revision, id));

  Future<Either<Failure, InboxItem>> markAsRead({
    required int revision,
    required InboxFeed feed,
    required InboxItem item,
    required bool arabic,
  }) => request(() => api.markRead(revision, feed, item, arabic: arabic));

  Future<Either<Failure, InboxItem>> toggleLike({
    required int revision,
    required InboxItem item,
    required bool arabic,
  }) => request(() => api.toggleLike(revision, item, arabic: arabic));
}
