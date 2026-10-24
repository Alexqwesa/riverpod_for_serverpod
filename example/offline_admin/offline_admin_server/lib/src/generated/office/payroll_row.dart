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

abstract class PayrollRow
    implements _i1.SerializableModel, _i1.ProtocolSerialization {
  PayrollRow._({
    required this.id,
    required this.staffId,
    required this.label,
    required this.amountCents,
  });

  factory PayrollRow({
    required String id,
    required String staffId,
    required String label,
    required int amountCents,
  }) = _PayrollRowImpl;

  factory PayrollRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return PayrollRow(
      id: jsonSerialization['id'] as String,
      staffId: jsonSerialization['staffId'] as String,
      label: jsonSerialization['label'] as String,
      amountCents: jsonSerialization['amountCents'] as int,
    );
  }

  String id;

  String staffId;

  String label;

  int amountCents;

  /// Returns a shallow copy of this [PayrollRow]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  PayrollRow copyWith({
    String? id,
    String? staffId,
    String? label,
    int? amountCents,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PayrollRow',
      'id': id,
      'staffId': staffId,
      'label': label,
      'amountCents': amountCents,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PayrollRow',
      'id': id,
      'staffId': staffId,
      'label': label,
      'amountCents': amountCents,
    };
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _PayrollRowImpl extends PayrollRow {
  _PayrollRowImpl({
    required String id,
    required String staffId,
    required String label,
    required int amountCents,
  }) : super._(
         id: id,
         staffId: staffId,
         label: label,
         amountCents: amountCents,
       );

  /// Returns a shallow copy of this [PayrollRow]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  PayrollRow copyWith({
    String? id,
    String? staffId,
    String? label,
    int? amountCents,
  }) {
    return PayrollRow(
      id: id ?? this.id,
      staffId: staffId ?? this.staffId,
      label: label ?? this.label,
      amountCents: amountCents ?? this.amountCents,
    );
  }
}
