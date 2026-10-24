import 'package:offline_admin_client/offline_admin_client.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

void main() {
  test('login is not a generated cached query', () {
    final names = generatedEndpointManifest.endpoints.map((e) => e.name);
    expect(names, isNot(contains('AuthEndpoint')));

    final methods = generatedEndpointManifest.endpoints
        .expand((e) => e.methods)
        .map((m) => m.name);
    expect(methods, isNot(contains('login')));
  });

  test('walkthrough queries use the three cache kinds', () {
    CachedQueryInfo query(String endpoint, String method) {
      return generatedEndpointManifest.endpoints
          .firstWhere((e) => e.name == endpoint)
          .methods
          .firstWhere((m) => m.name == method)
          .cachedQuery!;
    }

    expect(
      query('CatalogEndpoint', 'listDepartments').dataKind,
      CacheDataKind.shared,
    );
    expect(
      query('StaffEndpoint', 'listMyTasks').dataKind,
      CacheDataKind.userPrivate,
    );
    expect(query('StaffEndpoint', 'listMyTasks').reportStale, isTrue);
    expect(
      query('AdminEndpoint', 'listStaff').dataKind,
      CacheDataKind.userPrivate,
    );
    expect(
      query('AdminEndpoint', 'listPayroll').dataKind,
      CacheDataKind.encrypted,
    );
  });
}
