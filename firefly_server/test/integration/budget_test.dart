import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/budget.dart';
import 'package:firefly_server/src/director/providers.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:firefly_server/src/generated/protocol.dart' show ClaudeSpend;
import 'package:test/test.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  const h = ClaudeModel.haiku, s = ClaudeModel.sonnet;
  test('Only compound device failures qualify for Sonnet', () {
    for (final text in [
      'Team 2 offline',
      'Quiz me on moons',
      'Team 1 lost power. Protect team 3.',
      'Team two or three is offline',
      'टीम दो का फोन बंद नहीं है',
      'One minute left',
    ]) {
      expect(Brief.parse(text, 6).complexRecovery(text), isFalse, reason: text);
    }
    for (final text in [
      'Teams 2 and 4 offline. Protect team 6. 45 seconds left.',
      'Team 3 lost power. Protect team 2. One minute left.',
      'टीम दो और चार का फोन बंद है।',
    ]) {
      expect(Brief.parse(text, 6).complexRecovery(text), isTrue, reason: text);
    }
  });
  test('Database ledger caps per room, daily calls, Sonnet and lifetime', () {
    final now = DateTime.utc(2026, 12, 1, 12);
    final old = now.subtract(const Duration(days: 1));
    List<ClaudeSpend> rows(int n, DateTime t, {bool heavy = false}) =>
        List.generate(
          n,
          (i) => ClaudeSpend(
            missionId: i,
            bookedAt: t.subtract(const Duration(seconds: 12)),
            sonnet: heavy,
          ),
        );
    expect(
      ClaudeBudget.check(rows(6, now), 88, h, now),
      ClaudeBudget.exhausted,
    );
    expect(ClaudeBudget.check(rows(6, old), 88, h, now), isNull);
    expect(
      ClaudeBudget.check(rows(1, now, heavy: true), 88, s, now),
      ClaudeBudget.exhausted,
    );
    expect(ClaudeBudget.check(rows(1, now, heavy: true), 88, h, now), isNull);
    expect(
      ClaudeBudget.check(rows(5, old, heavy: true), 88, s, now),
      ClaudeBudget.exhausted,
    );
    expect(
      ClaudeBudget.check(rows(30, old), 88, h, now),
      ClaudeBudget.exhausted,
    );
    expect(
      ClaudeBudget.check([...rows(1, old), ...rows(1, now)], 0, h, now),
      ClaudeBudget.exhausted,
    );
  });
  test(
    'No HTTP request when the budget is exhausted or inaccessible',
    () async {
      for (final fail in [false, true]) {
        bool sent = false;
        final service = Providers(
          anthropicKey: 'fixture',
          limit: Allowance(1, 1),
          reserve: (_) async {
            if (fail) throw StateError('unavailable');
            return ClaudeBudget.exhausted;
          },
          create: () {
            sent = true;
            throw StateError('no HTTP');
          },
        );
        final coach = Coach({
          'solo': false,
          'tasks': assign(6, 30),
          'keys': <String, dynamic>{},
          'votes': <String, dynamic>{},
          'goal': 'Judge Blackout',
        });
        final p = await service.consult(
          coach,
          'room',
          'Team 2 offline',
          true,
          model: h,
        );
        expect(sent, isFalse);
        expect(p['engine'], 'Built-in planner');
        expect(p['fallback'], contains('budget'));
      }
    },
  );
  withServerpod('Reservations across independent sessions', (
    builder,
    endpoints,
  ) {
    test(
      'Only one concurrent reservation can take the final Sonnet slot',
      () async {
        final sessions = List.generate(4, (_) => builder.build());
        final results = await Future.wait([
          for (final (i, session) in sessions.indexed)
            ClaudeBudget.reserve(session, i + 1, s),
        ]);
        expect(results.where((r) => r == null), hasLength(1));
        expect(await ClaudeSpend.db.count(builder.build()), 1);
        expect(
          await ClaudeBudget.reserve(builder.build(), 5, s),
          ClaudeBudget.exhausted,
        );
        expect(
          await ClaudeBudget.reserve(builder.build(), 6, h),
          ClaudeBudget.cooling,
        );
      },
    );
  }, rollbackDatabase: RollbackDatabase.disabled);
}
