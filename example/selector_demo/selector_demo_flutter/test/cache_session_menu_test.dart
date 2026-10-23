import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:selector_demo_client/selector_demo_client.dart';
import 'package:selector_demo_flutter/main.dart';

void main() {
  testWidgets('shows cache session menu when a session is provided',
      (tester) async {
    final session = GeneratedCacheSession(
      sharedStorage: MemoryGeneratedCacheStorage(),
      userPrivateKeyValue: MemoryGeneratedKeyValueStorage(),
      encryptedKeyValue: MemoryGeneratedKeyValueStorage(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clientProvider.overrideWithValue(
            Client('http://127.0.0.1:1/'),
          ),
          ...session.overrides,
          mutationRetryQueueProvider.overrideWithValue(
            InMemoryMutationRetryQueue(),
          ),
        ],
        child: SelectorDemoApp(
          session: session,
          onSessionChanged: () {},
        ),
      ),
    );

    expect(find.byKey(const Key('cache_session_menu')), findsOneWidget);

    await tester.tap(find.byKey(const Key('cache_session_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in as A'));
    await tester.pump();

    expect(session.userId, 'a');
  });
}
