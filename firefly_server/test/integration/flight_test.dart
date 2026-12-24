import 'dart:convert';
import 'package:firefly_core/firefly_core.dart';
import 'package:test/test.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  test(
    'Director changes its first instrument based on the teacher objective',
    () {
      final model = GoalModel.shared;
      final orbit = model.infer('Watch for motion in a satellite orbit');
      final mass = model.infer('Do heavier masses change swing time?');
      expect(orbit, FocusArea.orbit);
      expect(mass, FocusArea.gravity);
      expect(model.infer(''), FocusArea.reasoning);
      final state = Evidence(assign(10, 50));
      expect(Director(state, focus: orbit).plan()['task'], 2);
      expect(Director(state, focus: mass).plan()['task'], 1);
      for (int n = 2; n <= 10; n++) {
        final plan = assign(n, 50);
        expect(plan.fold<int>(0, (sum, t) => sum + (t['members'] as int)), 50);
        expect(plan.where((t) => t['kind'] == 'orbit').length, n ~/ 2);
      }
    },
  );
  withServerpod('Firefly', (s, endpoints) {
    final ep = endpoints.flight;
    Future<Json> launch(int n, int world) async =>
        jsonDecode(await ep.launch(s, n, 50, world, false, 'Compare evidence'));
    Future<Json> cmd(Json r, String action, [String payload = '']) async =>
        jsonDecode(await ep.command(s, r['code'], r['key'], action, payload));
    String answer(Json t, {int? reading}) {
      final a = Packet.decode(t['ticket']);
      return Packet.report(a, reading ?? a['signal'], [1, 0, 0, 0]);
    }

    for (final w in worlds) {
      test('${w.name} requires both clues and supports transfer', () async {
        var r = await launch(2, w.index);
        expect(r.containsKey('planet'), isFalse);
        expect((await cmd(r, 'reveal', '0'))['error'], isNotNull);
        final first = answer(r['tasks'][0]);
        r = await cmd(r, 'report', first);
        expect(Evidence(r['tasks']).possible, hasLength(2));
        expect((await cmd(r, 'report', first))['rev'], r['rev']);
        expect((await cmd(r, 'reveal', '0'))['error'], isNotNull);
        r = await cmd(r, 'report', answer(r['tasks'][1]));
        expect(Evidence(r['tasks']).possible, [w]);
        expect(r['advice']['action'], 'claim');
        await cmd(
          r,
          'record',
          '1.${worlds.firstWhere((p) => p.reading != w.reading && p.hasMoon == w.hasMoon).index}',
        );
        r = await cmd(r, 'record', '2.${w.index}');
        expect(r['advice']['prompt'], contains('clock'));
        r = await cmd(r, 'reveal', '1');
        expect(r['planet'], w.index);
        expect((await cmd(r, 'exit', '3'))['answers']['0'], 3);
      });
    }
    test(
      'Predictions stay private and a stale early reveal cannot skip a team',
      () async {
        var h = await launch(10, 2);
        final t = jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        expect((await cmd(t, 'vote', '0'))['error'], isNotNull);
        expect((await cmd(t, 'close'))['error'], isNotNull);
        final moon = (h['tasks'] as List).firstWhere(
          (t) =>
              t['kind'] == 'orbit' && Packet.decode(t['ticket'])['signal'] == 1,
        );
        await cmd(h, 'report', answer(h['tasks'][0]));
        h = await cmd(h, 'report', answer(moon));
        expect((await cmd(h, 'reveal', '2'))['error'], contains('predictions'));
        final v = await cmd(t, 'vote', '2');
        expect(v['votes']['1'], 2);
        expect(
          (await cmd(h, 'reveal', '2|${h['rev']}'))['error'],
          contains('changed'),
        );
        expect((await cmd(h, 'record', '1.1'))['error'], isNotNull);
        expect((await cmd(t, 'record', '2.0'))['error'], isNotNull);
        for (int i = 2; i <= 10; i++) {
          h = await cmd(h, 'record', '$i.2');
        }
        expect(h['lit'], hasLength(10));
        expect(h['votes'], isEmpty);
        final viewer = await cmd({...h, 'key': h['viewer']}, 'snapshot');
        expect(viewer['votes'], isEmpty);
        expect(viewer['lit'], hasLength(10));
        expect((await cmd(h, 'reveal', '2'))['planet'], 2);
        expect((await cmd(h, 'close'))['closed'], true);
        expect((await cmd(t, 'snapshot'))['error'], isNotNull);
      },
    );
    test('Capabilities, bad reports, and old tickets', () async {
      final h = await launch(6, 0);
      final key = token();
      final student = jsonDecode(await ep.join(s, h['code'], 1, key)) as Json;
      expect(student['viewer'], isNull);
      expect(student['tasks'][1]['ticket'], isNull);
      expect(
        (await cmd(student, 'report', answer(h['tasks'][1])))['error'],
        isNotNull,
      );
      expect((await cmd(student, 'repeat', '1.1'))['error'], isNotNull);
      expect(
        (await cmd({...h, 'key': h['viewer']}, 'vote', '2'))['error'],
        isNotNull,
      );
      expect(
        (await cmd({...h, 'key': token()}, 'snapshot'))['error'],
        isNotNull,
      );
      final bad = answer(student['tasks'][0], reading: 12);
      expect((await cmd(student, 'report', '${bad}a'))['error'], isNotNull);
      final flagged = await cmd(student, 'report', bad);
      expect(flagged['advice']['action'], 'repeat');
      final fixed = await cmd(h, 'repeat', '1.1');
      expect((await cmd(student, 'report', bad))['error'], isNotNull);
      expect(
        (await cmd(
          student,
          'report',
          answer(fixed['tasks'][0]),
        ))['tasks'][0]['status'],
        'accepted',
      );
    });
    test(
      'Partial empty survey cannot prove absence even after handoff',
      () async {
        var r = await launch(10, 0);
        for (int i in [0, 1, 3, 5, 7]) {
          r = await cmd(r, 'report', answer(r['tasks'][i]));
        }
        expect(Evidence(r['tasks']).moon, isNull);
        final old = answer(r['tasks'][9]);
        r = await cmd(r, 'reassign', '10.1');
        expect(r['tasks'][9]['owner'], isNot(10));
        expect((await cmd(r, 'report', old))['error'], isNotNull);
        r = await cmd(r, 'report', answer(r['tasks'][9]));
        expect(Evidence(r['tasks']).moon, false);
        expect((await cmd(r, 'reveal', '0'))['error'], contains('predictions'));
        expect((await cmd(r, 'reveal', '0|${r['rev']}'))['planet'], 0);
      },
    );
  });
}
