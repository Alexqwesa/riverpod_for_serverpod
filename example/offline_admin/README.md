# Offline admin walkthrough (Serverpod Mini)

Long-form sample for `riverpod_for_serverpod_*`: admin roles, offline mutation retry, and the three cache kinds. This is **not** another picker demo — see [`../selector_demo`](../selector_demo) for that.

Serverpod Mini (no PostgreSQL). Fake users, in-memory store, no Serverpod Auth.

## Walkthrough

1. **Signed out** — the shared department catalog still loads.
2. **Sign in as staff** — user-private tasks (`CacheDataKind.userPrivate`, `reportStale`, 5s TTL).
3. **Simulate offline** — complete a task; the idempotent mutation queues retry. After TTL, the stale banner can appear.
4. **Sign in as admin** — staff roles (user-private) and payroll (`CacheDataKind.encrypted`).
5. **Login ticket** — `AuthEndpoint.login` returns a token and is `@DoNotGenerate`. It is never a `@CachedQuery`.

Fake passwords match the user id: `staff` / `staff`, `admin` / `admin`.

The Flutter AES key is a **fixed demo value**. Do not derive encryption from the login token.

## Prerequisites

- Dart SDK **^3.10.1**
- Serverpod CLI for `serverpod generate`

The Mini server listens on **port 8080**, same as `selector_demo`. Stop the other example first.

## Workspace layout

- `offline_admin_server` — Mini server, protocol models, endpoints, `lib/src/generated/ref_endpoints.dart`
- `offline_admin_client` — generated Serverpod client; **`lib/ref_endpoints.dart` is copied from the server** (do not edit by hand)
- `offline_admin_flutter` — numbered walkthrough UI

From this directory (`example/offline_admin`):

```bash
dart pub get
```

## Code generation

After changing endpoints or `*.spy.yaml` models:

```bash
cd offline_admin_server
serverpod generate
dart run build_runner build --delete-conflicting-outputs
dart run riverpod_for_serverpod_generator:copy_ref_endpoints
```

Or:

```bash
serverpod run ref_endpoints
```

## Run the Mini server

```bash
cd offline_admin_server
dart run bin/main.dart
```

Default URL: `http://localhost:8080/`.

## Run the Flutter app

```bash
cd offline_admin_flutter
flutter run --dart-define=SERVER_URL=http://localhost:8080/
```

On a physical device, set `SERVER_URL` to your machine’s LAN IP.

## Tests

Repository (roles, catalog, complete-task):

```bash
cd offline_admin_server
dart test test/office_repository_test.dart
```

Generated manifest (login is uncached; cache kinds):

```bash
cd offline_admin_client
dart test test/login_not_cached_test.dart
```

Walkthrough chrome (session, offline toggle, banners):

```bash
cd offline_admin_flutter
flutter test
```
