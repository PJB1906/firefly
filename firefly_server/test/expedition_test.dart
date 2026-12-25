import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/learning.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:test/test.dart';

void main() {
  Json fixture() => {
    'goal': 'Judge Blackout',
    'tasks': assign(6, 30),
    'keys': <String, dynamic>{'1': 'fake'},
    'teams': 6,
    'solo': false,
    'votes': <String, dynamic>{},
  };
  test('inaccessible teams cannot lend devices to themselves', () {
    final t = assign(6, 30);
    final p = ParallelWorlds(
      t,
      {2, 4},
      [
        {'id': 2, 'owner': 4},
        {'id': 4, 'owner': 3},
      ],
      protected: 3,
    );
    expect(p.reachable.length, 4);
    expect(p.afterSeats, 20);
    expect(p.beforeSeats, 20);
  });
  test(
    'all fifteen pairs compare the same pre-transfer room, without changing any data',
    () {
      for (int a = 1; a < 6; a++) {
        for (int b = a + 1; b <= 6; b++) {
          final d = fixture(), before = d.toString();
          final plan = Coach(d).plan('recover', [a, b], 'auto');
          final p = ParallelWorlds(d['tasks'], {
            a,
            b,
          }, List<Json>.from(plan['moves']));
          expect(p.stranded.length, 2);
          expect(p.reachable.length, 6);
          expect(p.beforeSeats, 20);
          expect(p.afterSeats, 30);
          expect(d.toString(), before);
        }
      }
    },
  );
  test('zero devices gives zero access, retained evidence stays', () {
    final t = assign(2, 10);
    t[0]['status'] = 'accepted';
    final p = ParallelWorlds(t, {1, 2}, []);
    expect(p.reachable, {1});
    expect(p.afterSeats, 0);
  });
  test(
    'priority follows the actual goal and never appoints a protected team',
    () {
      final d = fixture();
      d['support'] = 4;
      final p = Coach(d).plan('recover', [2], 'familiar');
      expect(p['moves'].first['owner'], 6);
      expect(
        Coach(d).plan('recover', [2], 'online')['moves'].first['owner'],
        1,
      );
      expect(
        () => Coach(d).plan('recover', [2], 'unchecked'),
        throwsFormatException,
      );
    },
  );
  test(
    'a change in the student answer changes the diagnosis, then triggers transfer and peer help',
    () {
      final d = fixture()
        ..['teams'] = 2
        ..['tasks'] = assign(2, 10);
      for (final t in d['tasks']) {
        t['status'] = 'accepted';
        t['reading'] = t['id'] == 1 ? 5 : 0;
      }
      Json step() => TeachingLoop(
        d,
        Learning(d).instructions(0),
      ).evaluate()['steps'].first;
      d['votes']['1'] = 0;
      expect(step()['key'], 'timing');
      d['votes']['1'] = 2;
      expect(step()['key'], 'motion');
      d['votes']['1'] = 1;
      expect(step()['key'], 'invite');
      d['votes']['2'] = 1;
      expect(step()['key'], 'transfer');
      d['tries'] = {'1': 1};
      expect(step()['key'], 'scaffold');
      d['tries']['1'] = 2;
      expect(step()['key'], 'mentor');
      d['proof'] = {'2': 1};
      expect(step()['prompt'], contains('Team 2'));
      d['proof']['1'] = 1;
      expect(step()['key'], 'close');
    },
  );
  test(
    'optical preview survives duplicates but rejects changed assignment and wrong room',
    () {
      final t = assign(2, 10);
      final d = {'code': 'AAAAAAA', 'tasks': t};
      final job = t.first;
      job['ticket'] = Packet.assignment('AAAAAAA', job, 5, 5);
      final parsed = Packet.decode(job['ticket']);
      final packet = Packet.report(parsed, 5, [0, 0, 0, 0]);
      expect(previewPackets(d, [packet, packet]).first['status'], 'accepted');
      expect(job['status'], 'waiting');
      expect(
        previewPackets(d, [
          Packet.report(parsed, 8, [0, 0, 0, 0]),
        ]).first['status'],
        'review',
      );
      expect(
        () => previewPackets({...d, 'code': 'BBBBBBB'}, [packet]),
        throwsFormatException,
      );
      job['attempt'] = 2;
      job['ticket'] = Packet.assignment('AAAAAAA', job, 5, 5);
      expect(() => previewPackets(d, [packet]), throwsFormatException);
    },
  );
}
