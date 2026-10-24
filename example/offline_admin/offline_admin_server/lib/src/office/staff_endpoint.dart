import '../generated/protocol.dart';
import 'office_repository.dart';
import 'package:riverpod_for_serverpod_annotation/riverpod_for_serverpod_annotation.dart';
import 'package:serverpod/serverpod.dart';

class StaffEndpoint extends Endpoint {
  @CachedQuery(
    entity: StaffTask,
    dataKind: CacheDataKind.userPrivate,
    ttl: Duration(seconds: 5),
    reportStale: true,
  )
  Future<List<StaffTask>> listMyTasks(Session session, String userId) async {
    final r = OfficeRepository.instance..seed();
    return r.listMyTasks(userId);
  }

  @MutationCommand(
    affects: StaffTask,
    idArg: 'taskId',
    idempotent: true,
    refetch: RefetchPolicy.none,
    invalidate: [
      Invalidate.providerFamily(
        StaffEndpoint,
        'listMyTasks',
        argFrom: 'userId',
      ),
    ],
  )
  Future<void> completeTask(
    Session session,
    String userId,
    String taskId,
  ) async {
    final r = OfficeRepository.instance..seed();
    r.completeTask(userId, taskId);
  }
}
