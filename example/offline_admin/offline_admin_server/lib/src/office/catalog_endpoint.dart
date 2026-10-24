import '../generated/protocol.dart';
import 'office_repository.dart';
import 'package:riverpod_for_serverpod_annotation/riverpod_for_serverpod_annotation.dart';
import 'package:serverpod/serverpod.dart';

class CatalogEndpoint extends Endpoint {
  @CachedQuery(entity: Department, dataKind: CacheDataKind.shared)
  Future<List<Department>> listDepartments(Session session) async {
    final r = OfficeRepository.instance..seed();
    return r.listDepartments();
  }
}
