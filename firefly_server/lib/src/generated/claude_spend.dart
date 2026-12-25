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
import 'package:serverpod/serverpod.dart' as _is;

abstract class ClaudeSpend
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ClaudeSpend._({
    this.id,
    required this.missionId,
    required this.bookedAt,
    required this.sonnet,
  });

  factory ClaudeSpend({
    int? id,
    required int missionId,
    required DateTime bookedAt,
    required bool sonnet,
  }) = _ClaudeSpendImpl;

  factory ClaudeSpend.fromJson(Map<String, dynamic> jsonSerialization) {
    return ClaudeSpend(
      id: jsonSerialization['id'] as int?,
      missionId: jsonSerialization['missionId'] as int,
      bookedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['bookedAt'],
      ),
      sonnet: _is.BoolJsonExtension.fromJson(jsonSerialization['sonnet']),
    );
  }

  static final t = ClaudeSpendTable();

  static const db = ClaudeSpendRepository._();

  @override
  int? id;

  int missionId;

  DateTime bookedAt;

  bool sonnet;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ClaudeSpend]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ClaudeSpend copyWith({
    int? id,
    int? missionId,
    DateTime? bookedAt,
    bool? sonnet,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ClaudeSpend',
      if (id != null) 'id': id,
      'missionId': missionId,
      'bookedAt': bookedAt.toJson(),
      'sonnet': sonnet,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ClaudeSpendInclude include() {
    return ClaudeSpendInclude._();
  }

  static ClaudeSpendIncludeList includeList({
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    ClaudeSpendInclude? include,
  }) {
    return ClaudeSpendIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ClaudeSpendImpl extends ClaudeSpend {
  _ClaudeSpendImpl({
    int? id,
    required int missionId,
    required DateTime bookedAt,
    required bool sonnet,
  }) : super._(
         id: id,
         missionId: missionId,
         bookedAt: bookedAt,
         sonnet: sonnet,
       );

  /// Returns a shallow copy of this [ClaudeSpend]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ClaudeSpend copyWith({
    Object? id = _Undefined,
    int? missionId,
    DateTime? bookedAt,
    bool? sonnet,
  }) {
    return ClaudeSpend(
      id: id is int? ? id : this.id,
      missionId: missionId ?? this.missionId,
      bookedAt: bookedAt ?? this.bookedAt,
      sonnet: sonnet ?? this.sonnet,
    );
  }
}

class ClaudeSpendUpdateTable extends _is.UpdateTable<ClaudeSpendTable> {
  ClaudeSpendUpdateTable(super.table);

  _is.ColumnValue<int, int> missionId(int value) => _is.ColumnValue(
    table.missionId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> bookedAt(DateTime value) =>
      _is.ColumnValue(
        table.bookedAt,
        value,
      );

  _is.ColumnValue<bool, bool> sonnet(bool value) => _is.ColumnValue(
    table.sonnet,
    value,
  );
}

class ClaudeSpendTable extends _is.Table<int?> {
  ClaudeSpendTable({super.tableRelation})
    : super(tableName: 'firefly_claude_spend') {
    updateTable = ClaudeSpendUpdateTable(this);
    missionId = _is.ColumnInt(
      'missionId',
      this,
    );
    bookedAt = _is.ColumnDateTime(
      'bookedAt',
      this,
    );
    sonnet = _is.ColumnBool(
      'sonnet',
      this,
    );
  }

  late final ClaudeSpendUpdateTable updateTable;

  late final _is.ColumnInt missionId;

  late final _is.ColumnDateTime bookedAt;

  late final _is.ColumnBool sonnet;

  @override
  List<_is.Column> get columns => [
    id,
    missionId,
    bookedAt,
    sonnet,
  ];
}

class ClaudeSpendInclude extends _is.IncludeObject {
  ClaudeSpendInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ClaudeSpend.t;
}

class ClaudeSpendIncludeList extends _is.IncludeList {
  ClaudeSpendIncludeList._({
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ClaudeSpend.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ClaudeSpend.t;
}

class ClaudeSpendRepository {
  const ClaudeSpendRepository._();

  /// Returns a list of [ClaudeSpend]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<ClaudeSpend>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ClaudeSpend>(
      where: where?.call(ClaudeSpend.t),
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ClaudeSpend]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `ClaudeSpend.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<ClaudeSpend>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ClaudeSpend>(
      where: where?.call(ClaudeSpend.t),
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ClaudeSpend] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<ClaudeSpend?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    int? offset,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ClaudeSpend>(
      where: where?.call(ClaudeSpend.t),
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ClaudeSpend] by its [id] or null if no such row exists.
  Future<ClaudeSpend?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ClaudeSpend>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ClaudeSpend]s in the list and returns the inserted rows.
  ///
  /// The returned [ClaudeSpend]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> insert(
    _is.DatabaseSession session,
    List<ClaudeSpend> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ClaudeSpend>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ClaudeSpend] and returns the inserted row.
  ///
  /// The returned [ClaudeSpend] will have its `id` field set.
  Future<ClaudeSpend> insertRow(
    _is.DatabaseSession session,
    ClaudeSpend row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ClaudeSpend>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ClaudeSpend]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [ClaudeSpend]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> upsert(
    _is.DatabaseSession session,
    List<ClaudeSpend> rows, {
    required _is.ColumnSelections<ClaudeSpendTable> conflictColumns,
    _is.ColumnSelections<ClaudeSpendTable>? updateColumns,
    _is.WhereExpressionBuilder<ClaudeSpendTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ClaudeSpend>(
      rows,
      conflictColumns: conflictColumns(ClaudeSpend.t),
      updateColumns: updateColumns?.call(ClaudeSpend.t),
      updateWhere: updateWhere?.call(ClaudeSpend.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ClaudeSpend] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [ClaudeSpend] will have its `id` field set.
  Future<ClaudeSpend?> upsertRow(
    _is.DatabaseSession session,
    ClaudeSpend row, {
    required _is.ColumnSelections<ClaudeSpendTable> conflictColumns,
    _is.ColumnSelections<ClaudeSpendTable>? updateColumns,
    _is.WhereExpressionBuilder<ClaudeSpendTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ClaudeSpend>(
      row,
      conflictColumns: conflictColumns(ClaudeSpend.t),
      updateColumns: updateColumns?.call(ClaudeSpend.t),
      updateWhere: updateWhere?.call(ClaudeSpend.t),
      transaction: transaction,
    );
  }

  /// Updates all [ClaudeSpend]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> update(
    _is.DatabaseSession session,
    List<ClaudeSpend> rows, {
    _is.ColumnSelections<ClaudeSpendTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ClaudeSpend>(
      rows,
      columns: columns?.call(ClaudeSpend.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ClaudeSpend]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ClaudeSpend> updateRow(
    _is.DatabaseSession session,
    ClaudeSpend row, {
    _is.ColumnSelections<ClaudeSpendTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ClaudeSpend>(
      row,
      columns: columns?.call(ClaudeSpend.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ClaudeSpend] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ClaudeSpend?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ClaudeSpendUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ClaudeSpend>(
      id,
      columnValues: columnValues(ClaudeSpend.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ClaudeSpend]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ClaudeSpendUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ClaudeSpendTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ClaudeSpend>(
      columnValues: columnValues(ClaudeSpend.t.updateTable),
      where: where(ClaudeSpend.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ClaudeSpend]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> delete(
    _is.DatabaseSession session,
    List<ClaudeSpend> rows, {
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ClaudeSpend>(
      rows,
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ClaudeSpend].
  Future<ClaudeSpend> deleteRow(
    _is.DatabaseSession session,
    ClaudeSpend row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ClaudeSpend>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ClaudeSpend>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ClaudeSpendTable> where,
    _is.OrderByBuilder<ClaudeSpendTable>? orderBy,
    _is.OrderByListBuilder<ClaudeSpendTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ClaudeSpend>(
      where: where(ClaudeSpend.t),
      orderBy: orderBy?.call(ClaudeSpend.t),
      orderByList: orderByList?.call(ClaudeSpend.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ClaudeSpendTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ClaudeSpend>(
      where: where?.call(ClaudeSpend.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ClaudeSpend] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ClaudeSpendTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ClaudeSpend>(
      where: where(ClaudeSpend.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
