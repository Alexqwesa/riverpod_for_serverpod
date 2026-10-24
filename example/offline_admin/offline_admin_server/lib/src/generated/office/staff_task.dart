/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:serverpod/serverpod.dart' as _i1;

abstract class StaffTask
    implements _i1.SerializableModel, _i1.ProtocolSerialization {
  StaffTask._({
    required this.id,
    required this.userId,
    required this.title,
    required this.done,
  });

  factory StaffTask({
    required String id,
    required String userId,
    required String title,
    required bool done,
  }) = _StaffTaskImpl;

  factory StaffTask.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffTask(
      id: jsonSerialization['id'] as String,
      userId: jsonSerialization['userId'] as String,
      title: jsonSerialization['title'] as String,
      done: _i1.BoolJsonExtension.fromJson(jsonSerialization['done']),
    );
  }

  String id;

  String userId;

  String title;

  bool done;

  /// Returns a shallow copy of this [StaffTask]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  StaffTask copyWith({
    String? id,
    String? userId,
    String? title,
    bool? done,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffTask',
      'id': id,
      'userId': userId,
      'title': title,
      'done': done,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StaffTask',
      'id': id,
      'userId': userId,
      'title': title,
      'done': done,
    };
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _StaffTaskImpl extends StaffTask {
  _StaffTaskImpl({
    required String id,
    required String userId,
    required String title,
    required bool done,
  }) : super._(
         id: id,
         userId: userId,
         title: title,
         done: done,
       );

  /// Returns a shallow copy of this [StaffTask]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  StaffTask copyWith({
    String? id,
    String? userId,
    String? title,
    bool? done,
  }) {
    return StaffTask(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      done: done ?? this.done,
    );
  }
}
