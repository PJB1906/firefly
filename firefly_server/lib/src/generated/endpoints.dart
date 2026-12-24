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
import 'package:serverpod/serverpod.dart' as _is;
import '../flight_endpoint.dart' as _ihaey6f9;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'flight': _ihaey6f9.FlightEndpoint()
        ..initialize(
          server,
          'flight',
          null,
        ),
    };
    connectors['flight'] = _is.EndpointConnector(
      name: 'flight',
      endpoint: endpoints['flight']!,
      methodConnectors: {
        'launch': _is.MethodConnector(
          name: 'launch',
          params: {
            'teams': _is.ParameterDescription(
              name: 'teams',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'students': _is.ParameterDescription(
              name: 'students',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'target': _is.ParameterDescription(
              name: 'target',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'solo': _is.ParameterDescription(
              name: 'solo',
              type: _is.getType<bool>(),
              nullable: false,
            ),
            'goal': _is.ParameterDescription(
              name: 'goal',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['flight'] as _ihaey6f9.FlightEndpoint).launch(
                    session,
                    params['teams'],
                    params['students'],
                    params['target'],
                    params['solo'],
                    params['goal'],
                  ),
        ),
        'join': _is.MethodConnector(
          name: 'join',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'team': _is.ParameterDescription(
              name: 'team',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['flight'] as _ihaey6f9.FlightEndpoint).join(
                session,
                params['code'],
                params['team'],
                params['key'],
              ),
        ),
        'command': _is.MethodConnector(
          name: 'command',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'action': _is.ParameterDescription(
              name: 'action',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'payload': _is.ParameterDescription(
              name: 'payload',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['flight'] as _ihaey6f9.FlightEndpoint).command(
                    session,
                    params['code'],
                    params['key'],
                    params['action'],
                    params['payload'],
                  ),
        ),
        'relay': _is.MethodStreamConnector(
          name: 'relay',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          streamParams: {
            'frames': _is.StreamParameterDescription<String>(
              name: 'frames',
              nullable: false,
            ),
          },
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['flight'] as _ihaey6f9.FlightEndpoint).relay(
                session,
                params['code'],
                params['key'],
                streamParams['frames']!.cast<String>(),
              ),
        ),
        'watch': _is.MethodStreamConnector(
          name: 'watch',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'revision': _is.ParameterDescription(
              name: 'revision',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['flight'] as _ihaey6f9.FlightEndpoint).watch(
                session,
                params['code'],
                params['key'],
                params['revision'],
              ),
        ),
      },
    );
  }
}
