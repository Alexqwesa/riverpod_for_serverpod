import '../generated/protocol.dart';

/// In-memory demo store (no database, no Serverpod Auth).
class OfficeRepository {
  OfficeRepository._();

  static final OfficeRepository instance = OfficeRepository._();

  static const staffUserId = 'staff';
  static const adminUserId = 'admin';

  final Map<String, _Account> _accounts = {};
  final Map<String, Department> _departments = {};
  final Map<String, StaffTask> _tasks = {};
  final Map<String, StaffMember> _staff = {};
  final Map<String, PayrollRow> _payroll = {};

  void reset() {
    _accounts.clear();
    _departments.clear();
    _tasks.clear();
    _staff.clear();
    _payroll.clear();
  }

  void seed() {
    if (_accounts.isNotEmpty) return;

    _accounts[staffUserId] = const _Account(
      userId: staffUserId,
      password: staffUserId,
      role: 'staff',
    );
    _accounts[adminUserId] = const _Account(
      userId: adminUserId,
      password: adminUserId,
      role: 'admin',
    );

    _departments['dept-ops'] = Department(id: 'dept-ops', name: 'Operations');
    _departments['dept-field'] = Department(
      id: 'dept-field',
      name: 'Field Service',
    );

    _tasks['task-tickets'] = StaffTask(
      id: 'task-tickets',
      userId: staffUserId,
      title: "Close yesterday's tickets",
      done: false,
    );
    _tasks['task-hours'] = StaffTask(
      id: 'task-hours',
      userId: staffUserId,
      title: 'Submit hours',
      done: false,
    );
    _tasks['task-review'] = StaffTask(
      id: 'task-review',
      userId: adminUserId,
      title: 'Review payroll',
      done: false,
    );

    _staff[staffUserId] = StaffMember(
      id: staffUserId,
      name: 'Sam Staff',
      role: 'staff',
    );
    _staff[adminUserId] = StaffMember(
      id: adminUserId,
      name: 'Avery Admin',
      role: 'admin',
    );
    _staff['alex'] = StaffMember(
      id: 'alex',
      name: 'Alex Rivera',
      role: 'staff',
    );

    _payroll['pay-staff'] = PayrollRow(
      id: 'pay-staff',
      staffId: staffUserId,
      label: 'Sam Staff · monthly',
      amountCents: 420000,
    );
    _payroll['pay-alex'] = PayrollRow(
      id: 'pay-alex',
      staffId: 'alex',
      label: 'Alex Rivera · monthly',
      amountCents: 380000,
    );
  }

  AuthTicket login(String userId, String password) {
    final account = _accounts[userId];
    if (account == null || account.password != password) {
      throw Exception('invalid credentials');
    }
    return AuthTicket(
      userId: account.userId,
      role: account.role,
      token: 'ticket-${account.userId}-not-for-cache',
    );
  }

  List<Department> listDepartments() =>
      _departments.values.toList()..sort((a, b) => a.name.compareTo(b.name));

  List<StaffTask> listMyTasks(String userId) {
    _requireAccount(userId);
    return _tasks.values.where((t) => t.userId == userId).toList()
      ..sort((a, b) => a.title.compareTo(b.title));
  }

  void completeTask(String userId, String taskId) {
    _requireAccount(userId);
    final task = _tasks[taskId];
    if (task == null || task.userId != userId) {
      throw Exception('unknown task');
    }
    _tasks[taskId] = StaffTask(
      id: task.id,
      userId: task.userId,
      title: task.title,
      done: true,
    );
  }

  List<StaffMember> listStaff(String actorUserId) {
    _requireAdmin(actorUserId);
    return _staff.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  List<PayrollRow> listPayroll(String actorUserId) {
    _requireAdmin(actorUserId);
    return _payroll.values.toList()..sort((a, b) => a.label.compareTo(b.label));
  }

  void setStaffRole(String actorUserId, String staffId, String role) {
    _requireAdmin(actorUserId);
    if (role != 'staff' && role != 'admin') {
      throw Exception('unknown role');
    }
    final member = _staff[staffId];
    if (member == null) {
      throw Exception('unknown staff');
    }
    _staff[staffId] = StaffMember(
      id: member.id,
      name: member.name,
      role: role,
    );
  }

  void _requireAccount(String userId) {
    if (!_accounts.containsKey(userId)) {
      throw Exception('unknown user');
    }
  }

  void _requireAdmin(String userId) {
    _requireAccount(userId);
    if (_accounts[userId]!.role != 'admin') {
      throw Exception('admin role required');
    }
  }
}

class _Account {
  const _Account({
    required this.userId,
    required this.password,
    required this.role,
  });

  final String userId;
  final String password;
  final String role;
}
