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

void main() {
  testWidgets('shows numbered walkthrough, offline switch, and login note', (
    tester,
  ) async {
    var offline = false;
    final session = _session();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clientProvider.overrideWithValue(Client('http://127.0.0.1:1/')),
          ...session.overrides,
          mutationRetryQueueProvider.overrideWithValue(
            InMemoryMutationRetryQueue(),
          ),
        ],
        child: StatefulBuilder(
          builder: (context, setState) {
            return OfflineAdminApp(
              session: session,
              offline: offline,
              onOfflineChanged: (value) => setState(() => offline = value),
            );
          },
        ),
      ),
    );

    expect(find.byKey(const Key('walkthrough_list')), findsOneWidget);
    expect(
      find.textContaining('shared department catalog still loads'),
      findsOneWidget,
    );
    expect(find.textContaining('user-private tasks'), findsOneWidget);
    expect(find.textContaining('Simulate offline'), findsWidgets);
    expect(find.textContaining('encrypted payroll'), findsOneWidget);
    expect(find.textContaining('never @CachedQuery'), findsWidgets);
    expect(find.byKey(const Key('login_uncached_note')), findsOneWidget);
    expect(find.byKey(const Key('sign_in_staff')), findsOneWidget);
    expect(find.byKey(const Key('sign_in_admin')), findsOneWidget);
    expect(find.byKey(const Key('sign_out')), findsOneWidget);
    expect(find.byKey(const Key('departments_section')), findsOneWidget);
    expect(find.byKey(const Key('tasks_section')), findsNothing);
    expect(find.byKey(const Key('payroll_section')), findsNothing);

    await tester.tap(find.byKey(const Key('simulate_offline_switch')));
    await tester.pump();

    final tile = tester.widget<SwitchListTile>(
      find.byKey(const Key('simulate_offline_switch')),
    );
    expect(tile.value, isTrue);
  });
}
