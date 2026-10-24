import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_admin_client/offline_admin_client.dart';
import 'package:offline_admin_flutter/main.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';

GeneratedCacheSession _session() => GeneratedCacheSession(
  sharedStorage: MemoryGeneratedCacheStorage(),
  userPrivateKeyValue: MemoryGeneratedKeyValueStorage(),
  encryptedKeyValue: MemoryGeneratedKeyValueStorage(),
);

class _Harness extends StatefulWidget {
  const _Harness({
    required this.session,
    required this.initialTicket,
  });

  final GeneratedCacheSession session;
  final AuthTicket? initialTicket;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late AuthTicket? ticket = widget.initialTicket;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey(widget.session.userId ?? 'signed-out'),
      overrides: [
        clientProvider.overrideWithValue(Client('http://127.0.0.1:1/')),
        ...widget.session.overrides,
        mutationRetryQueueProvider.overrideWithValue(
          InMemoryMutationRetryQueue(),
        ),
      ],
      child: OfflineAdminApp(
        session: widget.session,
        ticket: ticket,
        onTicketChanged: (value) => setState(() => ticket = value),
        onSessionChanged: () => setState(() {}),
      ),
    );
  }
}

void main() {
  testWidgets('staff session shows tasks and hides payroll', (tester) async {
    final session = _session()..signIn('staff');
    await tester.pumpWidget(
      _Harness(
        session: session,
        initialTicket: AuthTicket(
          userId: 'staff',
          role: 'staff',
          token: 'not-cached',
        ),
      ),
    );

    expect(find.byKey(const Key('session_role_label')), findsOneWidget);
    expect(find.textContaining('Signed in as staff'), findsOneWidget);
    expect(find.byKey(const Key('tasks_section')), findsOneWidget);
    expect(find.byKey(const Key('payroll_section')), findsNothing);
    expect(find.byKey(const Key('staff_section')), findsNothing);
    expect(find.byKey(const Key('departments_section')), findsOneWidget);
  });

  testWidgets('admin session shows payroll and staff roles', (tester) async {
    final session = _session()..signIn('admin');
    await tester.pumpWidget(
      _Harness(
        session: session,
        initialTicket: AuthTicket(
          userId: 'admin',
          role: 'admin',
          token: 'not-cached',
        ),
      ),
    );

    expect(find.textContaining('Signed in as admin'), findsOneWidget);
    expect(find.byKey(const Key('tasks_section')), findsOneWidget);
    expect(find.byKey(const Key('payroll_section')), findsOneWidget);
    expect(find.byKey(const Key('staff_section')), findsOneWidget);
  });

  testWidgets('sign out clears the per-user sections', (tester) async {
    final session = _session()..signIn('staff');
    await tester.pumpWidget(
      _Harness(
        session: session,
        initialTicket: AuthTicket(
          userId: 'staff',
          role: 'staff',
          token: 'not-cached',
        ),
      ),
    );

    expect(find.byKey(const Key('tasks_section')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign_out')));
    await tester.pump();

    expect(session.userId, isNull);
    expect(find.byKey(const Key('tasks_section')), findsNothing);
    expect(find.byKey(const Key('departments_section')), findsOneWidget);
    expect(find.text('Signed out'), findsOneWidget);
  });
}
