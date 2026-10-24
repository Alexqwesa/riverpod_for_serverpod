import 'package:riverpod_for_serverpod_runtime/riverpod_for_serverpod_runtime.dart';
import 'package:test/test.dart';

class _PayrollRow {
  const _PayrollRow({required this.id, required this.name, this.note});

  final int id;
  final String name;
  final String? note;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'note': note,
      };

  static _PayrollRow fromJson(Map<String, Object?> json) {
    return _PayrollRow(
      id: json['id']! as int,
      name: json['name']! as String,
      note: json['note'] as String?,
    );
  }
}

void main() {
  group('encodeMutationRetryArg', () {
    test('persist → JSON → replay reconstructs typed collections and models',
        () {
      final dueAt = DateTime.utc(2026, 3, 4, 5, 6, 7);
      final payload = MutationRetryPersistedPayload(
        opKey: 'project:StaffEndpoint.saveTask',
        args: encodeMutationRetryArgs({
          'taskId': 't1',
          'tags': <String>['a', 'b'],
          'dueAt': dueAt,
          'note': null,
          'row': const _PayrollRow(id: 9, name: 'Ada', note: null),
        }),
      );

      final encoded = MutationRetryPersistedEntry.encodeList([
        MutationRetryPersistedEntry(
          id: 'project:StaffEndpoint.saveTask.t1',
          idempotent: true,
          label: 'saveTask',
          nextRetryAt: DateTime.utc(2026, 3, 4, 6),
          attemptCount: 2,
          payload: payload,
        ),
      ]);

      final restored = MutationRetryPersistedEntry.decodeList(encoded).single;
      final args = restored.payload.args;

      expect(restored.payload.opKey, 'project:StaffEndpoint.saveTask');
      expect(args['taskId'], 't1');
      expect(List<String>.from(args['tags']! as List), ['a', 'b']);
      expect(DateTime.parse(args['dueAt']! as String), dueAt);
      expect(args['note'], isNull);
      expect(
        _PayrollRow.fromJson(Map<String, Object?>.from(args['row']! as Map))
            .name,
        'Ada',
      );
    });

    test('toJson encodes a raw DateTime so jsonEncode does not throw', () {
      final dueAt = DateTime.utc(2026, 1, 2);
      final encoded = MutationRetryPersistedEntry.encodeList([
        MutationRetryPersistedEntry(
          id: 'm1',
          idempotent: true,
          label: null,
          nextRetryAt: null,
          attemptCount: 0,
          payload: MutationRetryPersistedPayload(
            opKey: 'project:E.m',
            args: {'dueAt': dueAt},
          ),
        ),
      ]);

      final restored = MutationRetryPersistedEntry.decodeList(encoded).single;
      expect(
        DateTime.parse(restored.payload.args['dueAt']! as String),
        dueAt,
      );
    });
  });
}
