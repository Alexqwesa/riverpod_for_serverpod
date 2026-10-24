import '../generated/protocol.dart';
import 'office_repository.dart';
import 'package:riverpod_for_serverpod_annotation/riverpod_for_serverpod_annotation.dart';
import 'package:serverpod/serverpod.dart';

class AdminEndpoint extends Endpoint {
  @CachedQuery(
    entity: StaffMember,
    dataKind: CacheDataKind.userPrivate,
  )
  Future<List<StaffMember>> listStaff(
    Session session,
    String actorUserId,
  ) async {
    final r = OfficeRepository.instance..seed();
    return r.listStaff(actorUserId);
  }

  @CachedQuery(
    entity: PayrollRow,
    dataKind: CacheDataKind.encrypted,
  )
  Future<List<PayrollRow>> listPayroll(
    Session session,
    String actorUserId,
  ) async {
    final r = OfficeRepository.instance..seed();
    return r.listPayroll(actorUserId);
  }

  @MutationCommand(
    affects: StaffMember,
    idArg: 'staffId',
    idempotent: true,
    refetch: RefetchPolicy.none,
    invalidate: [
      Invalidate.providerFamily(
        AdminEndpoint,
        'listStaff',
        argFrom: 'actorUserId',
      ),
    ],
  )
  Future<void> setStaffRole(
    Session session,
    String actorUserId,
    String staffId,
    String role,
  ) async {
    final r = OfficeRepository.instance..seed();
    r.setStaffRole(actorUserId, staffId, role);
  }
}
