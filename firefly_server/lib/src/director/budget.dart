import 'package:serverpod/serverpod.dart';
import '../generated/protocol.dart' show ClaudeSpend;
import 'providers.dart';

/// Reservations count even when an external request fails. No room codes,
/// instructions, credentials or student data are stored in this ledger.
class ClaudeBudget {
  static const exhausted = 'Claude budget reached. Using the built-in planner.';
  static const cooling =
      'Reviews are too close together. Using the built-in planner.';

  static String? check(
    List<ClaudeSpend> all,
    int room,
    ClaudeModel model,
    DateTime at,
  ) {
    final now = at.toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final day = all.where((r) => !r.bookedAt.toUtc().isBefore(today));
    if (all.length >= 30 ||
        day.length >= 6 ||
        all.where((r) => r.missionId == room).length >= 2 ||
        (model == ClaudeModel.sonnet &&
            (all.where((r) => r.sonnet).length >= 5 ||
                day.any((r) => r.sonnet)))) {
      return exhausted;
    }
    if (all.any((r) => now.difference(r.bookedAt).inSeconds < 5)) {
      return cooling;
    }
    return null;
  }

  static Future<String?> reserve(
    Session session,
    int room,
    ClaudeModel model,
  ) => session.db.transaction((tx) async {
    // All workers serialize only this short booking. Commit before HTTP.
    await session.db.unsafeQuery(
      'SELECT 1 FROM pg_advisory_xact_lock(71430, 210)',
      transaction: tx,
      timeoutInSeconds: 3,
    );
    final all = await ClaudeSpend.db.find(session, transaction: tx, limit: 30);
    final clock = await session.db.unsafeQuery(
      'SELECT floor(extract(epoch from clock_timestamp()) * 1000)::bigint',
      transaction: tx,
    );
    final now = DateTime.fromMillisecondsSinceEpoch(
      clock.first.first as int,
      isUtc: true,
    );
    final blocked = check(all, room, model, now);
    if (blocked != null) return blocked;
    await ClaudeSpend.db.insertRow(
      session,
      ClaudeSpend(
        missionId: room,
        bookedAt: now,
        sonnet: model == ClaudeModel.sonnet,
      ),
      transaction: tx,
    );
    return null;
  });
}
