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

abstract class AuthTicket
    implements _i1.SerializableModel, _i1.ProtocolSerialization {
  AuthTicket._({
    required this.userId,
    required this.role,
    required this.token,
  });

  factory AuthTicket({
    required String userId,
    required String role,
    required String token,
  }) = _AuthTicketImpl;

  factory AuthTicket.fromJson(Map<String, dynamic> jsonSerialization) {
    return AuthTicket(
      userId: jsonSerialization['userId'] as String,
      role: jsonSerialization['role'] as String,
      token: jsonSerialization['token'] as String,
    );
  }

  String userId;

  String role;

  String token;

  /// Returns a shallow copy of this [AuthTicket]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  AuthTicket copyWith({
    String? userId,
    String? role,
    String? token,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AuthTicket',
      'userId': userId,
      'role': role,
      'token': token,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AuthTicket',
      'userId': userId,
      'role': role,
      'token': token,
    };
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _AuthTicketImpl extends AuthTicket {
  _AuthTicketImpl({
    required String userId,
    required String role,
    required String token,
  }) : super._(
         userId: userId,
         role: role,
         token: token,
       );

  /// Returns a shallow copy of this [AuthTicket]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  AuthTicket copyWith({
    String? userId,
    String? role,
    String? token,
  }) {
    return AuthTicket(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      token: token ?? this.token,
    );
  }
}
