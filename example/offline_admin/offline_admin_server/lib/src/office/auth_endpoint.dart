import '../generated/protocol.dart';
import 'office_repository.dart';
import 'package:riverpod_for_serverpod_annotation/riverpod_for_serverpod_annotation.dart';
import 'package:serverpod/serverpod.dart';

/// Fake login. The ticket (including [AuthTicket.token]) is returned to the
/// caller and must not be stored in a generated cache.
@DoNotGenerate()
class AuthEndpoint extends Endpoint {
  @DoNotGenerate()
  Future<AuthTicket> login(
    Session session,
    String userId,
    String password,
  ) async {
    final r = OfficeRepository.instance..seed();
    return r.login(userId, password);
  }
}
