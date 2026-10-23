import 'package:hive/hive.dart';
import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';

class HiveGeneratedKeyValueStorage
    implements GeneratedKeyValueStorage, GeneratedCacheLogoutCloseable {
  HiveGeneratedKeyValueStorage(
    Box<String> box, {
    this.closeOnLogout = false,
    String? path,
    HiveCipher? encryptionCipher,
  })  : _box = box,
        boxName = box.name,
        _path = path,
        _encryptionCipher = encryptionCipher;

  Box<String> _box;
  final String boxName;
  final String? _path;
  final HiveCipher? _encryptionCipher;

  /// Whether [GeneratedCacheSession.signOut] closes this box.
  ///
  /// The user-private and encrypted openers set this. The shared catalog does
  /// not. A closed box opens again on the next read or write.
  @override
  final bool closeOnLogout;

  Box<String> get box => _box;

  Future<Box<String>> _ensureOpen() async {
    if (_box.isOpen) return _box;
    _box = await Hive.openBox<String>(
      boxName,
      path: _path,
      encryptionCipher: _encryptionCipher,
    );
    return _box;
  }

  @override
  Future<String?> read(String key) async => (await _ensureOpen()).get(key);

  @override
  Future<void> write(String key, String value) async {
    await (await _ensureOpen()).put(key, value);
  }

  @override
  Future<void> delete(String key) async {
    await (await _ensureOpen()).delete(key);
  }

  @override
  Future<List<String>> keysWithPrefix(String prefix) async {
    final box = await _ensureOpen();
    return [
      for (final key in box.keys)
        if (key is String && key.startsWith(prefix)) key,
    ];
  }

  /// Closes the underlying Hive box. A later read or write opens it again.
  @override
  Future<void> close() async {
    if (_box.isOpen) await _box.close();
  }
}
