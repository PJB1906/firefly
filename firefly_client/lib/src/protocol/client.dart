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
import 'dart:async' as _ida;
import 'package:http/http.dart' as _i85jenna;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// {@category Endpoint}
class EndpointFlight extends _isc.EndpointRef {
  EndpointFlight(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'flight';

  _ida.Future<String> launch(
    int teams,
    int students,
    int target,
    bool solo,
    String goal,
  ) => caller.callServerEndpoint<String>(
    'flight',
    'launch',
    {
      'teams': teams,
      'students': students,
      'target': target,
      'solo': solo,
      'goal': goal,
    },
  );

  _ida.Future<String> join(
    String code,
    int team,
    String key,
  ) => caller.callServerEndpoint<String>(
    'flight',
    'join',
    {
      'code': code,
      'team': team,
      'key': key,
    },
  );

  _ida.Future<String> command(
    String code,
    String key,
    String action,
    String payload,
  ) => caller.callServerEndpoint<String>(
    'flight',
    'command',
    {
      'code': code,
      'key': key,
      'action': action,
      'payload': payload,
    },
  );

  _ida.Stream<String> relay(
    String code,
    String key,
    _ida.Stream<String> frames,
  ) => caller.callStreamingServerEndpoint<_ida.Stream<String>, String>(
    'flight',
    'relay',
    {
      'code': code,
      'key': key,
    },
    {'frames': frames},
  );

  _ida.Stream<String> watch(
    String code,
    String key,
    int revision,
  ) => caller.callStreamingServerEndpoint<_ida.Stream<String>, String>(
    'flight',
    'watch',
    {
      'code': code,
      'key': key,
      'revision': revision,
    },
    {},
  );
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointFlight flight = EndpointFlight(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {'flight': flight};

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
