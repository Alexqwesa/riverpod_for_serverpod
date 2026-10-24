import 'package:offline_admin_server/src/office/office_repository.dart';
import 'package:test/test.dart';

void main() {
  late OfficeRepository repo;

  setUp(() {
    repo = OfficeRepository.instance
      ..reset()
      ..seed();
  });

  test('catalog lists seeded departments', () {
    final names = repo.listDepartments().map((d) => d.name).toList();
    expect(names, ['Field Service', 'Operations']);
  });

  test('login staff returns a ticket that is not stored in the repo', () {
    final ticket = repo.login('staff', 'staff');
    expect(ticket.userId, 'staff');
    expect(ticket.role, 'staff');
    expect(ticket.token, isNotEmpty);
  });

  test('login rejects a bad password', () {
    expect(() => repo.login('staff', 'nope'), throwsException);
  });

  test('staff sees only their tasks and can complete one', () {
    final before = repo.listMyTasks('staff');
    expect(before.map((t) => t.id), contains('task-tickets'));
    expect(before.every((t) => t.userId == 'staff'), isTrue);
    expect(before.any((t) => t.done), isFalse);

    repo.completeTask('staff', 'task-tickets');
    final after = repo.listMyTasks('staff');
    expect(after.singleWhere((t) => t.id == 'task-tickets').done, isTrue);
  });

  test('staff cannot read payroll or change roles', () {
    expect(() => repo.listPayroll('staff'), throwsException);
    expect(() => repo.listStaff('staff'), throwsException);
    expect(
      () => repo.setStaffRole('staff', 'alex', 'admin'),
      throwsException,
    );
  });

  test('admin can list payroll and set a role', () {
    final payroll = repo.listPayroll('admin');
    expect(payroll, isNotEmpty);
    expect(payroll.every((row) => row.amountCents > 0), isTrue);

    repo.setStaffRole('admin', 'alex', 'admin');
    final alex = repo.listStaff('admin').singleWhere((s) => s.id == 'alex');
    expect(alex.role, 'admin');
  });
}
