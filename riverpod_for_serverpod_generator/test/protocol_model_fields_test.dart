import 'dart:io';

import 'package:riverpod_for_serverpod_generator/src/analyzer/protocol_model_fields.dart';
import 'package:test/test.dart';

void main() {
  group('readProtocolModelFields', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('protocol_fields_');
      await Directory('${root.path}/lib/src/protocol').create(recursive: true);
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('reads class fields, inheritance, and skips doc comments', () async {
      await File('${root.path}/lib/src/protocol/row.spy.yaml').writeAsString('''
class: Row

fields:
  ### The row id.
  id: String
  title: String
''');
      await File('${root.path}/lib/src/protocol/child.spy.yaml')
          .writeAsString('''
class: ChildRow
extends: Row

fields:
  parentId: String
''');
      await File('${root.path}/lib/src/protocol/broken.spy.yaml')
          .writeAsString('class: [');

      final fields = await readProtocolModelFields(root);

      expect(fields['Row'], {'id', 'title'});
      expect(fields['ChildRow'], {'id', 'title', 'parentId'});
      expect(fields.containsKey('broken'), isFalse);
    });

    test('unions the same class name from two packages', () {
      final merged = mergeProtocolModelFields([
        {
          'Note': {'id'},
        },
        {
          'Note': {'title'},
          'Other': {'id'},
        },
      ]);

      expect(merged['Note'], {'id', 'title'});
      expect(merged['Other'], {'id'});
    });
  });
}
