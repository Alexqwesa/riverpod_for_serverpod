import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:offline_admin_client/offline_admin_client.dart';
import 'package:riverpod_for_serverpod_hive_storage/riverpod_for_serverpod_hive_storage.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';

/// Demo-only AES key. Production apps must load 32 bytes from platform
/// storage and must not derive the key from the session token.
final _demoEncryptedCacheKey = List<int>.filled(32, 13);

const _offlineUrl = 'http://127.0.0.1:1/';

/// Starts the Flutter app (Hive stores + [GeneratedCacheSession] + [ProviderScope]).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final sharedStorage = await openHiveGeneratedCacheStorage(
    boxName: 'offline_admin_cache',
  );
  final userPrivateKv = await openHiveUserPrivateGeneratedKeyValueStorage(
    boxName: 'offline_admin_user_private',
  );
  final encryptedKv = await openHiveEncryptedGeneratedKeyValueStorage(
    boxName: 'offline_admin_encrypted',
    encryptionKey: _demoEncryptedCacheKey,
  );
  final session = GeneratedCacheSession(
    sharedStorage: sharedStorage,
    userPrivateKeyValue: userPrivateKv,
    encryptedKeyValue: encryptedKv,
  );

  final serverUrl = await getServerUrl();
  runApp(OfflineAdminRoot(session: session, onlineUrl: serverUrl));
}

void main() {
  bootstrap();
}

/// Rebuilds [ProviderScope] after sign-in, logout, or the airplane-mode switch.
class OfflineAdminRoot extends StatefulWidget {
  const OfflineAdminRoot({
    super.key,
    required this.session,
    required this.onlineUrl,
  });

  final GeneratedCacheSession session;
  final String onlineUrl;

  @override
  State<OfflineAdminRoot> createState() => _OfflineAdminRootState();
}

class _OfflineAdminRootState extends State<OfflineAdminRoot> {
  late Client _client;
  bool _offline = false;
  AuthTicket? _ticket;

  @override
  void initState() {
    super.initState();
    _client = _makeClient();
  }

  Client _makeClient() {
    final url = _offline ? _offlineUrl : widget.onlineUrl;
    return Client(url)..connectivityMonitor = FlutterConnectivityMonitor();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey('${widget.session.userId ?? 'signed-out'}-$_offline'),
      overrides: [
        clientProvider.overrideWithValue(_client),
        ...widget.session.overrides,
      ],
      child: OfflineAdminApp(
        session: widget.session,
        ticket: _ticket,
        offline: _offline,
        onOfflineChanged: (value) {
          setState(() {
            _offline = value;
            _client = _makeClient();
          });
        },
        onTicketChanged: (ticket) => setState(() => _ticket = ticket),
        onSessionChanged: () => setState(() {}),
      ),
    );
  }
}

class OfflineAdminApp extends StatelessWidget {
  const OfflineAdminApp({
    super.key,
    this.session,
    this.ticket,
    this.offline = false,
    this.onOfflineChanged,
    this.onTicketChanged,
    this.onSessionChanged,
  });

  final GeneratedCacheSession? session;
  final AuthTicket? ticket;
  final bool offline;
  final ValueChanged<bool>? onOfflineChanged;
  final ValueChanged<AuthTicket?>? onTicketChanged;
  final VoidCallback? onSessionChanged;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline admin walkthrough',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: OfflineAdminHomePage(
        session: session,
        ticket: ticket,
        offline: offline,
        onOfflineChanged: onOfflineChanged,
        onTicketChanged: onTicketChanged,
        onSessionChanged: onSessionChanged,
      ),
    );
  }
}

class OfflineAdminHomePage extends ConsumerStatefulWidget {
  const OfflineAdminHomePage({
    super.key,
    this.session,
    this.ticket,
    this.offline = false,
    this.onOfflineChanged,
    this.onTicketChanged,
    this.onSessionChanged,
  });

  final GeneratedCacheSession? session;
  final AuthTicket? ticket;
  final bool offline;
  final ValueChanged<bool>? onOfflineChanged;
  final ValueChanged<AuthTicket?>? onTicketChanged;
  final VoidCallback? onSessionChanged;

  @override
  ConsumerState<OfflineAdminHomePage> createState() =>
      _OfflineAdminHomePageState();
}

class _OfflineAdminHomePageState extends ConsumerState<OfflineAdminHomePage> {
  @override
  Widget build(BuildContext context) {
    final warning = ref.watch(refreshWarningProvider);
    final stale = ref.watch(staleCacheWarningProvider);
    final role = widget.ticket?.role;
    final userId = widget.session?.userId ?? widget.ticket?.userId;

    return Scaffold(
      key: const Key('offline_admin_scaffold'),
      appBar: AppBar(
        title: const Text('Offline admin walkthrough'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _WalkthroughCard(),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const Key('simulate_offline_switch'),
              title: const Text('Simulate offline'),
              subtitle: const Text('Point the client at an unreachable host'),
              value: widget.offline,
              onChanged: widget.onOfflineChanged,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  key: const Key('sign_in_staff'),
                  onPressed: () => _signIn('staff', 'staff'),
                  child: const Text('Sign in as staff'),
                ),
                FilledButton.tonal(
                  key: const Key('sign_in_admin'),
                  onPressed: () => _signIn('admin', 'admin'),
                  child: const Text('Sign in as admin'),
                ),
                OutlinedButton(
                  key: const Key('sign_out'),
                  onPressed: _signOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              userId == null ? 'Signed out' : 'Signed in as $userId ($role)',
              key: const Key('session_role_label'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Login ticket is held in memory only. AuthEndpoint.login is '
              '@DoNotGenerate — the token is never a @CachedQuery.',
              key: Key('login_uncached_note'),
            ),
            if (warning.hasWarning) ...[
              const SizedBox(height: 12),
              SyncWarningBanner(warning: warning),
            ],
            if (stale.hasWarning) ...[
              const SizedBox(height: 12),
              StaleCacheBanner(state: stale),
            ],
            const SizedBox(height: 16),
            const _SectionTitle(
              key: Key('departments_section'),
              title: 'Departments (shared, survives logout)',
            ),
            const _DepartmentList(),
            if (userId != null) ...[
              const SizedBox(height: 16),
              const _SectionTitle(
                key: Key('tasks_section'),
                title: 'My tasks (user-private, 5s TTL, reportStale)',
              ),
              _TaskList(userId: userId),
            ],
            if (role == 'admin' && userId != null) ...[
              const SizedBox(height: 16),
              const _SectionTitle(
                key: Key('staff_section'),
                title: 'Staff roles (user-private, admin only)',
              ),
              _StaffList(actorUserId: userId),
              const SizedBox(height: 16),
              const _SectionTitle(
                key: Key('payroll_section'),
                title: 'Payroll (encrypted, admin only)',
              ),
              _PayrollList(actorUserId: userId),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _signIn(String userId, String password) async {
    final messenger = ScaffoldMessenger.of(context);
    final session = widget.session;
    try {
      final ticket = await ref
          .read(clientProvider)
          .auth
          .login(userId, password);
      if (session != null) {
        if (session.isSignedIn) {
          await session.switchUser(
            ticket.userId,
            retryQueue: ref.read(mutationRetryQueueProvider),
          );
        } else {
          session.signIn(ticket.userId);
        }
      }
      widget.onTicketChanged?.call(ticket);
      widget.onSessionChanged?.call();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Sign-in failed: $e')));
    }
  }

  Future<void> _signOut() async {
    final session = widget.session;
    if (session != null && session.isSignedIn) {
      await session.signOut(retryQueue: ref.read(mutationRetryQueueProvider));
    }
    widget.onTicketChanged?.call(null);
    widget.onSessionChanged?.call();
  }
}

class _WalkthroughCard extends StatelessWidget {
  const _WalkthroughCard();

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Signed out — shared department catalog still loads',
      'Sign in as staff — user-private tasks (reportStale, 5s TTL)',
      'Simulate offline — complete a task to queue retry; stale banner after TTL',
      'Sign in as admin — staff roles + encrypted payroll',
      'Login ticket is returned and never @CachedQuery',
    ];
    return Card(
      key: const Key('walkthrough_list'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Walkthrough',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${i + 1}. ${steps[i]}'),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _DepartmentList extends ConsumerWidget {
  const _DepartmentList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(RefCatalogEndpoint.listDepartments);
    return async.when(
      data: (rows) => Column(
        children: [
          for (final row in rows)
            ListTile(
              dense: true,
              title: Text(row.name),
              subtitle: Text(row.id),
            ),
        ],
      ),
      loading: () => const LinearProgressIndicator(),
      error: (err, _) => Text(
        'Failed to load departments: $err',
        key: const Key('departments_error'),
      ),
    );
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(RefStaffEndpoint.listMyTasks(userId));
    final mutation = ref.watch(staffMutationControllerProvider);
    return async.when(
      data: (rows) => Column(
        children: [
          if (mutation.isLoading)
            const LinearProgressIndicator(key: Key('task_save_progress')),
          for (final row in rows)
            ListTile(
              dense: true,
              title: Text(row.title),
              subtitle: Text(row.done ? 'done' : 'open'),
              trailing: row.done
                  ? const Icon(Icons.check)
                  : TextButton(
                      key: Key('complete_task_${row.id}'),
                      onPressed: () async {
                        await ref
                            .read(staffMutationControllerProvider.notifier)
                            .completeTask(userId, row.id);
                      },
                      child: const Text('Complete'),
                    ),
            ),
        ],
      ),
      loading: () => const LinearProgressIndicator(),
      error: (err, _) => Text(
        'Failed to load tasks: $err',
        key: const Key('tasks_error'),
      ),
    );
  }
}

class _StaffList extends ConsumerWidget {
  const _StaffList({required this.actorUserId});

  final String actorUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(RefAdminEndpoint.listStaff(actorUserId));
    return async.when(
      data: (rows) => Column(
        children: [
          for (final row in rows)
            ListTile(
              dense: true,
              title: Text(row.name),
              subtitle: Text(row.id),
              trailing: DropdownButton<String>(
                key: Key('role_dropdown_${row.id}'),
                value: row.role,
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text('staff')),
                  DropdownMenuItem(value: 'admin', child: Text('admin')),
                ],
                onChanged: (role) async {
                  if (role == null) return;
                  await ref
                      .read(adminMutationControllerProvider.notifier)
                      .setStaffRole(actorUserId, row.id, role);
                },
              ),
            ),
        ],
      ),
      loading: () => const LinearProgressIndicator(),
      error: (err, _) => Text(
        'Failed to load staff: $err',
        key: const Key('staff_error'),
      ),
    );
  }
}

class _PayrollList extends ConsumerWidget {
  const _PayrollList({required this.actorUserId});

  final String actorUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(RefAdminEndpoint.listPayroll(actorUserId));
    return async.when(
      data: (rows) => Column(
        children: [
          for (final row in rows)
            ListTile(
              dense: true,
              title: Text(row.label),
              trailing: Text('\$${(row.amountCents / 100).toStringAsFixed(2)}'),
            ),
        ],
      ),
      loading: () => const LinearProgressIndicator(),
      error: (err, _) => Text(
        'Failed to load payroll: $err',
        key: const Key('payroll_error'),
      ),
    );
  }
}

class SyncWarningBanner extends ConsumerWidget {
  const SyncWarningBanner({super.key, required this.warning});

  final RefreshWarningState warning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final parts = <String>[];
    if (warning.failedRefreshCount > 0) {
      parts.add('${warning.failedRefreshCount} refresh failure(s)');
    }
    if (warning.queuedMutationCount > 0) {
      parts.add('${warning.queuedMutationCount} queued mutation(s)');
    }

    return Material(
      key: const Key('sync_warning_banner'),
      color: theme.colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                parts.isEmpty ? 'Sync warning' : parts.join(' · '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
            if (warning.queuedMutationCount > 0)
              TextButton(
                key: const Key('retry_mutations_button'),
                onPressed: () async {
                  final n = await ref
                      .read(mutationRetryQueueProvider)
                      .retryAllReady();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Retried $n mutation(s)')),
                  );
                },
                child: const Text('Retry now'),
              ),
          ],
        ),
      ),
    );
  }
}

class StaleCacheBanner extends StatelessWidget {
  const StaleCacheBanner({super.key, required this.state});

  final StaleCacheWarningState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const Key('stale_banner'),
      color: theme.colorScheme.tertiaryContainer,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          state.message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onTertiaryContainer,
          ),
        ),
      ),
    );
  }
}
