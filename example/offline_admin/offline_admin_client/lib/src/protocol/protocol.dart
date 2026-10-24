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

import 'package:serverpod_client/serverpod_client.dart' as _i1;
import 'office/auth_ticket.dart' as _i2;
import 'office/department.dart' as _i3;
import 'office/payroll_row.dart' as _i4;
import 'office/staff_member.dart' as _i5;
import 'office/staff_task.dart' as _i6;
import 'package:offline_admin_client/src/protocol/office/staff_member.dart'
    as _i7;
import 'package:offline_admin_client/src/protocol/office/payroll_row.dart'
    as _i8;
import 'package:offline_admin_client/src/protocol/office/department.dart'
    as _i9;
import 'package:offline_admin_client/src/protocol/office/staff_task.dart'
    as _i10;
export 'office/auth_ticket.dart';
export 'office/department.dart';
export 'office/payroll_row.dart';
export 'office/staff_member.dart';
export 'office/staff_task.dart';
export 'client.dart';

class Protocol extends _i1.SerializationManager {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  static String? getClassNameFromObjectJson(dynamic data) {
    if (data is! Map) return null;
    final className = data['__className__'] as String?;
    return className;
  }

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;

    final dataClassName = getClassNameFromObjectJson(data);
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on FormatException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _i2.AuthTicket) {
      return _i2.AuthTicket.fromJson(data) as T;
    }
    if (t == _i3.Department) {
      return _i3.Department.fromJson(data) as T;
    }
    if (t == _i4.PayrollRow) {
      return _i4.PayrollRow.fromJson(data) as T;
    }
    if (t == _i5.StaffMember) {
      return _i5.StaffMember.fromJson(data) as T;
    }
    if (t == _i6.StaffTask) {
      return _i6.StaffTask.fromJson(data) as T;
    }
    if (t == _i1.getType<_i2.AuthTicket?>()) {
      return (data != null ? _i2.AuthTicket.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i3.Department?>()) {
      return (data != null ? _i3.Department.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i4.PayrollRow?>()) {
      return (data != null ? _i4.PayrollRow.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i5.StaffMember?>()) {
      return (data != null ? _i5.StaffMember.fromJson(data) : null) as T;
    }
    if (t == _i1.getType<_i6.StaffTask?>()) {
      return (data != null ? _i6.StaffTask.fromJson(data) : null) as T;
    }
    if (t == List<_i7.StaffMember>) {
      return (data as List).map((e) => deserialize<_i7.StaffMember>(e)).toList()
          as T;
    }
    if (t == List<_i8.PayrollRow>) {
      return (data as List).map((e) => deserialize<_i8.PayrollRow>(e)).toList()
          as T;
    }
    if (t == List<_i9.Department>) {
      return (data as List).map((e) => deserialize<_i9.Department>(e)).toList()
          as T;
    }
    if (t == List<_i10.StaffTask>) {
      return (data as List).map((e) => deserialize<_i10.StaffTask>(e)).toList()
          as T;
    }
    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _i2.AuthTicket => 'AuthTicket',
      _i3.Department => 'Department',
      _i4.PayrollRow => 'PayrollRow',
      _i5.StaffMember => 'StaffMember',
      _i6.StaffTask => 'StaffTask',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'offline_admin.',
        '',
      );
    }

    switch (data) {
      case _i2.AuthTicket():
        return 'AuthTicket';
      case _i3.Department():
        return 'Department';
      case _i4.PayrollRow():
        return 'PayrollRow';
      case _i5.StaffMember():
        return 'StaffMember';
      case _i6.StaffTask():
        return 'StaffTask';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'AuthTicket') {
      return deserialize<_i2.AuthTicket>(data['data']);
    }
    if (dataClassName == 'Department') {
      return deserialize<_i3.Department>(data['data']);
    }
    if (dataClassName == 'PayrollRow') {
      return deserialize<_i4.PayrollRow>(data['data']);
    }
    if (dataClassName == 'StaffMember') {
      return deserialize<_i5.StaffMember>(data['data']);
    }
    if (dataClassName == 'StaffTask') {
      return deserialize<_i6.StaffTask>(data['data']);
    }
    return super.deserializeByClassName(data);
  }

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
