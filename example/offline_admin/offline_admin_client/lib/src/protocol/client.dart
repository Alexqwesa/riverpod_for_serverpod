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
import 'dart:async' as _i2;
import 'package:offline_admin_client/src/protocol/office/staff_member.dart'
    as _i3;
import 'package:offline_admin_client/src/protocol/office/payroll_row.dart'
    as _i4;
import 'package:offline_admin_client/src/protocol/office/auth_ticket.dart'
    as _i5;
import 'package:offline_admin_client/src/protocol/office/department.dart'
    as _i6;
import 'package:offline_admin_client/src/protocol/office/staff_task.dart'
    as _i7;
import 'protocol.dart' as _i8;

/// {@category Endpoint}
class EndpointAdmin extends _i1.EndpointRef {
  EndpointAdmin(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'admin';

  _i2.Future<List<_i3.StaffMember>> listStaff(String actorUserId) =>
      caller.callServerEndpoint<List<_i3.StaffMember>>(
        'admin',
        'listStaff',
        {'actorUserId': actorUserId},
      );

  _i2.Future<List<_i4.PayrollRow>> listPayroll(String actorUserId) =>
      caller.callServerEndpoint<List<_i4.PayrollRow>>(
        'admin',
        'listPayroll',
        {'actorUserId': actorUserId},
      );

  _i2.Future<void> setStaffRole(
    String actorUserId,
    String staffId,
    String role,
  ) => caller.callServerEndpoint<void>(
    'admin',
    'setStaffRole',
    {
      'actorUserId': actorUserId,
      'staffId': staffId,
      'role': role,
    },
  );
}

/// Fake login. The ticket (including [AuthTicket.token]) is returned to the
/// caller and must not be stored in a generated cache.
/// {@category Endpoint}
class EndpointAuth extends _i1.EndpointRef {
  EndpointAuth(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'auth';

  _i2.Future<_i5.AuthTicket> login(
    String userId,
    String password,
  ) => caller.callServerEndpoint<_i5.AuthTicket>(
    'auth',
    'login',
    {
      'userId': userId,
      'password': password,
    },
  );
}

/// {@category Endpoint}
class EndpointCatalog extends _i1.EndpointRef {
  EndpointCatalog(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'catalog';

  _i2.Future<List<_i6.Department>> listDepartments() =>
      caller.callServerEndpoint<List<_i6.Department>>(
        'catalog',
        'listDepartments',
        {},
      );
}

/// {@category Endpoint}
class EndpointStaff extends _i1.EndpointRef {
  EndpointStaff(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'staff';

  _i2.Future<List<_i7.StaffTask>> listMyTasks(String userId) =>
      caller.callServerEndpoint<List<_i7.StaffTask>>(
        'staff',
        'listMyTasks',
        {'userId': userId},
      );

  _i2.Future<void> completeTask(
    String userId,
    String taskId,
  ) => caller.callServerEndpoint<void>(
    'staff',
    'completeTask',
    {
      'userId': userId,
      'taskId': taskId,
    },
  );
}

class Client extends _i1.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    @Deprecated(
      'Use authKeyProvider instead. This will be removed in future releases.',
    )
    super.authenticationKeyManager,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _i1.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_i1.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
  }) : super(
         host,
         _i8.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
       ) {
    admin = EndpointAdmin(this);
    auth = EndpointAuth(this);
    catalog = EndpointCatalog(this);
    staff = EndpointStaff(this);
  }

  late final EndpointAdmin admin;

  late final EndpointAuth auth;

  late final EndpointCatalog catalog;

  late final EndpointStaff staff;

  @override
  Map<String, _i1.EndpointRef> get endpointRefLookup => {
    'admin': admin,
    'auth': auth,
    'catalog': catalog,
    'staff': staff,
  };

  @override
  Map<String, _i1.ModuleEndpointCaller> get moduleLookup => {};
}
