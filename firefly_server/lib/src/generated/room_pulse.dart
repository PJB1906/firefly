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

abstract class RoomPulse
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RoomPulse._({required this.revision});

  factory RoomPulse({required int revision}) = _RoomPulseImpl;

  factory RoomPulse.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomPulse(revision: jsonSerialization['revision'] as int);
  }

  int revision;

  /// Returns a shallow copy of this [RoomPulse]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RoomPulse copyWith({int? revision});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomPulse',
      'revision': revision,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _RoomPulseImpl extends RoomPulse {
  _RoomPulseImpl({required int revision}) : super._(revision: revision);

  /// Returns a shallow copy of this [RoomPulse]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RoomPulse copyWith({int? revision}) {
    return RoomPulse(revision: revision ?? this.revision);
  }
}
