# riverpod_for_serverpod_generator

Generates Riverpod providers for Serverpod endpoint methods.

- **Single-package Serverpod project** (one `*_server`, no Serverpod modules):
  `build_runner` writes `lib/src/generated/ref_endpoints.dart` in the server
  package; copy that file into the `*_client` package as `lib/ref_endpoints.dart`.
- **Root Serverpod project with modules:** from the root `*_server` directory
  run `dart run riverpod_for_serverpod_generator generate` (same style as
  `serverpod generate`, different tool). It writes one file into the root
  client (`lib/ref_endpoints.dart`) covering root and module endpoints.
  Root `build_runner` also scans modules into the server file.

## Compatibility

This generator targets Riverpod `3.x` (`riverpod` `^3.0.0`). The package
version is `4.0.0` because generated cache storage and `@CachedQuery.secure`
changed.

For Riverpod `2.6.x`, use the `2.6.x` package line/branch.

See [Riverpod 2 and 3 compatibility](../riverpod_2_and_3_compatibility.md) for
generated `Ref.cacheFor` behavior and Riverpod 3 automatic retry handling.

Riverpod 2 vs 3 codegen is chosen from sibling pubspecs next to the server
package: `*_flutter` first, then `*_client`, then the server pubspec.

## What it generates

- `Ref...Endpoint` classes for Serverpod endpoint classes
- read providers and cached-query notifiers
- mutation command helpers and mutation controllers
- endpoint-level `updateAll(ref.read)` invalidation hooks
- method-level `invalidateAfter<MethodName>(ref.read, ref.invalidate)` hooks
- typed endpoint manifest metadata

## Supported annotations

- `@CachedQuery(...)`
- `@MutationCommand(...)`
- `@ValidateString(...)`
- `@ValidateNumber(...)`
- `@ValidateList(...)`
- `@KeepAliveFor(...)` (`@CacheTtl` remains as a deprecated alias)
- `@Timeout(...)`
- `@RefInvalidate([...])` (legacy; prefer `MutationCommand.invalidate`)
- `@DoNotGenerate()`

## Workflows

### Single-package Serverpod project

One `*_server` package, no Serverpod modules. From that server package:

```bash
dart run build_runner build --delete-conflicting-outputs
dart run riverpod_for_serverpod_generator:copy_ref_endpoints
```

`copy_ref_endpoints` also fills missing dependencies across server / client /
Flutter by default. Use `--no-ensure-deps` to skip that.

### Project with Serverpod modules

Same style as `serverpod generate`, different tool: this package's
`generate` writes Riverpod wrappers. `serverpod generate` still owns
protocol and endpoints.

Working directory: the **root `*_server` package** — the folder that
contains that package's `pubspec.yaml` and `config/generator.yaml`. Not
the repo root, not a module `*_server`, not `*_client` / `*_flutter`.

```bash
cd mypod_server
dart run riverpod_for_serverpod_generator generate
```

That command:

1. Reads `config/generator.yaml` (`client_package_path` and `modules`)
2. Resolves module roots from `.dart_tool/package_config.json`
   (path, Git, and hosted dependencies all work after `dart pub get`)
3. Scans root + module endpoints
4. Writes one library into the root client, defaulting to
   `lib/ref_endpoints.dart`

CI (compare, do not write), still from that same `*_server` directory:

```bash
cd mypod_server
dart run riverpod_for_serverpod_generator generate --check
```

Other options: `--output <path>` (relative to the root client), `--verbose`,
`--help`.

`build_runner` on the root server now scans modules listed in
`config/generator.yaml` into `lib/src/generated/ref_endpoints.dart`. It does
not write the client file, and a change only inside a module package may not
retrigger it. This `generate` command always rescans and writes
`lib/ref_endpoints.dart` in the root client. A package whose
`generator.yaml` has `type: module` is skipped by `build_runner` so the root
`generate` / root `build_runner` owns that output.

`copy_ref_endpoints` still only copies the server file. If
`config/generator.yaml` lists modules, prefer this `generate` command.

## Generated names and RPC

```text
root UserEndpoint
  RefUserEndpoint
  client.user.list()

identity module UserEndpoint (nickname: identity)
  RefIdentityUserEndpoint
  client.modules.identity.user.list()
```

The nickname comes from `config/generator.yaml`, not from the Dart package
name.

## Invalidation references

A bare name is the same project or module as the annotated method:

```dart
@RefInvalidate(['UserEndpoint'])
```

Inside the identity module that is `RefIdentityUserEndpoint`, not the root
`RefUserEndpoint`.

Cross-package refs must be explicit:

```dart
@RefInvalidate([
  'project:UserEndpoint',
  'module:identity:UserEndpoint',
])
```

Unknown, malformed, or unknown-nickname targets fail generation and name the
source method.

## Serverpod trio setup

### Server (`*_server`)

```yaml
dependencies:
  riverpod_for_serverpod_annotation: ^4.0.0

dev_dependencies:
  build_runner: ^2.5.0
  riverpod_for_serverpod_generator: ^4.0.0
```

Annotate endpoint methods:

```dart
import 'package:riverpod_for_serverpod_annotation/riverpod_for_serverpod_annotation.dart';

class AdminEndpoint extends Endpoint {
  @KeepAliveFor(Duration(minutes: 10))
  Future<List<Role>> listRoles(Session session) async {
    ...
  }

  @MutationCommand(
    affects: User,
    retry: RetryPolicy.none,
    invalidate: [
      Invalidate.self(AdminEndpoint),
      Invalidate.endpoint(UserEndpoint),
    ],
  )
  Future<void> updateUsersRole(
    Session session,
    List<int> userIds,
    String roleName,
  ) async {
    ...
  }
}
```

Then run codegen from this `*_server` directory (single-package vs modules:
see [Workflows](#workflows)).

Committed goldens for the example live at:

- `example/selector_demo/selector_demo_server/lib/src/generated/ref_endpoints.dart`
- `example/selector_demo/selector_demo_client/lib/ref_endpoints.dart`

Regenerate them and assert they match git HEAD:

```bash
cd riverpod_for_serverpod_generator
dart test test/selector_demo_codegen_e2e_test.dart
```

If that test reports drift, commit both regenerated files.

No project-level `build.yaml` is required. The builder auto-applies to packages
that depend on `riverpod_for_serverpod_generator`, then only writes output when
it finds Serverpod endpoint methods with `Session` as the first parameter.

If a package depends on the generator but should not run it, disable it in that
package's `build.yaml`:

```yaml
targets:
  $default:
    builders:
      riverpod_for_serverpod_generator|ref_endpoint:
        enabled: false
```

Or define a Serverpod script:

```yaml
serverpod:
  scripts:
    ref_endpoints:
      windows: >-
        dart run build_runner build --delete-conflicting-outputs
        & dart run riverpod_for_serverpod_generator:copy_ref_endpoints
      posix: |
        dart run build_runner build --delete-conflicting-outputs &&
        dart run riverpod_for_serverpod_generator:copy_ref_endpoints
```

Then run:

```bash
serverpod run ref_endpoints
```

### Client (`*_client`)

```yaml
dependencies:
  riverpod: ^3.0.0
  riverpod_for_serverpod_runtime: ^4.0.0
  serverpod_auth_client: 3.4.4 # match serverpod_client
  serverpod_client: 3.4.4
```

Export the copied generated file from the client library:

```dart
export 'ref_endpoints.dart';
```

### Flutter app (`*_flutter`)

```yaml
dependencies:
  flutter_riverpod: ^3.0.0
  your_project_client:
    path: ../your_project_client
```

Override the generated `clientProvider` in your app:

```dart
final container = ProviderContainer(
  overrides: [
    clientProvider.overrideWithValue(client),
  ],
);
```

Use generated providers:

```dart
final roleAsync = ref.watch(RefAuthEndpoint.getSelfRole);
final banksAsync = ref.watch(RefBankManagerEndpoint.listBanks);
final profilesAsync = ref.watch(RefBankManagerEndpoint.listProfiles(bankId));
```

Use generated hooks after successful mutations:

```dart
await client.bankManager.upsertBankProfile(profile);
RefBankManagerEndpoint.invalidateAfterUpsertBankProfile(
  ref.read,
  ref.invalidate,
);
```

Because `upsertBankProfile` can declare
`invalidate: [Invalidate.self(BankManagerEndpoint), Invalidate.endpoint(BankBalanceEndpoint)]`,
that single call refreshes both `RefBankManagerEndpoint` and
`RefBankBalanceEndpoint`.

Methods annotated with `@MutationCommand` are generated as explicit command
helpers instead of watched `FutureProvider` values:

```dart
await RefAdminEndpointCommands.updateUserRole(
  ref.read,
  ref.invalidate,
  userId,
  roleName,
);
```

For UI loading/error state, the generator also emits one mutation controller per
endpoint with mutation commands:

```dart
await ref
    .read(adminMutationControllerProvider.notifier)
    .updateUserRole(userId, roleName);
```

## Diagnostics

The builder emits warnings for risky annotation combinations. Methods whose
names look mutation-like, such as `updateRole`, `deleteUser`, or `upsertBank`,
produce a warning unless they are annotated with `@MutationCommand`,
`@CachedQuery`, or `@DoNotGenerate()`.

Create-like mutation names, such as `createIssue` or `addDraft`, also warn when
retry is enabled without `idempotencyKeyArg`, because a retry after connection
loss can create duplicates.

Annotation fields that reference method parameters are validated. For example,
`idArg`, `idempotencyKeyArg`, `Invalidate.providerFamily(..., argFrom: ...)`, and
validation annotation `arg` values must match real endpoint method parameters.

`secure: true` fails generation (`secure_argument_removed`). Use `dataKind`.
`idField` that is missing on a known `*.spy.yaml` model fails generation
(`missing_id_field`). A cached query whose entity or method name looks like a
token, password, TOTP, session cookie, or recovery code warns
(`cached_secret`). `reportStale: true` with `backgroundRefresh: false` warns
(`report_stale_requires_background_refresh`). `reportStale` also enables
`readList(..., allowStale: true)`; it is not a report-only flag. The CLI
prints warnings and throws on errors. `build_runner` logs both.

Idempotent mutation replay keys are `project:Endpoint.method` or
`module:<nickname>:Endpoint.method`. Persist args are passed through
`encodeMutationRetryArgs`. Family stale/refresh warnings use the cache
index key (method + arguments).
