import 'dart:convert';
import 'dart:typed_data';
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:firefly_server/src/director/providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  test('Spoken numbers attach to teams, never to observations', () {
    expect(TeamSpeech.numbers('टीम दो का फ़ोन 5 सेकंड से बंद है।'), [2]);
    expect(TeamSpeech.numbers('टीम नंबर २ का मोबाइल खराब है'), [2]);
    expect(TeamSpeech.numbers('Team three and five lost 2 phones'), [3, 5]);
    expect(TeamSpeech.numbers('टीम दस और ७'), [10, 7]);
    for (final raw in [
      '32 का फ़ोन बंद है',
      'टीम तीन दो का फोन बंद है',
      'टीम 32 ऑफलाइन है',
      'बत्तीस का फ़ोन बंद है',
    ]) {
      expect(TeamSpeech.needsTeam(raw, 2), isTrue);
      final confirmed = TeamSpeech.specify(raw, 2);
      expect(TeamSpeech.numbers(confirmed), [2]);
      expect(TeamSpeech.needsTeam(confirmed, 2), isFalse);
    }
    expect(TeamSpeech.needsTeam('Explain the second reading', 2), isFalse);
  });

  test(
    'A delayed protected orbit lab cannot block a valid report after rescue',
    () {
      final tasks = assign(6, 30);
      final data = <String, dynamic>{
        'tasks': tasks,
        'votes': <String, dynamic>{},
        'solo': false,
        'goal': 'Judge Blackout',
        'keys': <String, dynamic>{},
        'support': 6,
        'away': [2, 4],
      };
      for (final t in tasks) {
        t['since'] = 1000;
      }
      tasks[1].addAll({'owner': 1, 'since': 65000});
      tasks[3].addAll({'owner': 3, 'since': 66000});
      tasks.first.addAll({'status': 'accepted', 'reading': 5});
      expect(Coach(data).intervention(data, 70000), isNull);
      expect(Coach(data).intervention(data, 130000)?['team'], 1);
      expect(tasks.last['owner'], 6);
    },
  );

  test(
    'Delayed work prompts a reversible suggestion and rechecks new evidence',
    () {
      final tasks = assign(2, 10);
      final data = <String, dynamic>{
        'tasks': tasks,
        'votes': <String, dynamic>{},
        'solo': false,
        'goal': 'Learn',
        'keys': <String, dynamic>{'1': 'test'},
        'history': <String>[],
      };
      for (final t in tasks) {
        t['since'] = 1000;
      }
      expect(Coach(data).intervention(data, 65000), isNull);
      tasks.first.addAll({'status': 'accepted', 'reading': 5});
      expect(Coach(data).intervention(data, 60000), isNull);
      final plan = Coach(data).intervention(data, 61000)!;
      expect(plan['team'], 2);
      expect(tasks.last['owner'], 2);
      data['quietUntil'] = 150000;
      expect(Coach(data).intervention(data, 62000), isNull);
      Coach(data).apply(data, plan);
      expect(tasks.last['owner'], 1);
      expect(tasks.first['status'], 'accepted');
      tasks.last.addAll({'status': 'accepted', 'reading': 0});
      expect(Coach(data).intervention(data, 200000), isNull);
      expect(Coach(data).log(data).first['status'], contains('Verified'));
    },
  );

  test('Hindi and English team ordinals require a team noun', () {
    expect(
      Coach.numbers('A second phone died during the first trial'),
      isEmpty,
    );
    expect(Coach.numbers('दूसरी बार फोन बंद हुआ'), isEmpty);
    expect(Coach.numbers('second group and FOURTH team'), [2, 4]);
    expect(Coach.numbers('पहली टीम और तीसरे समूह के फोन बंद हैं'), [1, 3]);
    expect(Coach.numbers('टीम दो।'), [2]);
    expect(Coach.numbers('टीम टू और टीम ४'), [2, 4]);
    expect(
      Coach.normalizeTeams('दूसरे टीम का फोन बंद है'),
      'Team 2 का फोन बंद है',
    );
    expect(Coach.numbers('The tenth team needs a second reading'), [10]);
  });

  test('Both planners agree on the team after a spoken device failure', () {
    final coach = Coach({
      'tasks': assign(2, 10),
      'solo': false,
      'keys': <String, dynamic>{},
      'votes': <String, dynamic>{},
      'goal': 'Identify the planet',
    });
    for (final phrase in [
      'दूसरे टीम का उपकरण खराब है',
      'दूसरी टीम ऑफलाइन है',
      'The second group lost its phone',
    ]) {
      expect(coach.interpret(phrase)['teams'], [2]);
      final plan = coach.planProposal(phrase, 'recover', [2], 'auto');
      expect(plan['moves'].single['owner'], 1);
      expect(
        () => coach.planProposal(phrase, 'recover', [1], 'auto'),
        throwsFormatException,
      );
    }
  });

  test(
    'Explicit teacher subjects and all lost phones survive model routing',
    () {
      final coach = Coach({
        'tasks': assign(6, 30),
        'solo': false,
        'keys': <String, dynamic>{},
        'votes': <String, dynamic>{},
        'goal': 'Combine evidence to predict a planet',
      });
      final q = coach.planProposal(
        'Quiz me on moons',
        'checkpoint',
        [],
        'auto',
      );
      expect(q['area'], 'orbit');
      expect(q['topic'], 'orbit');
      expect(q['steps'].single, contains('moon'));
      final g = coach.planProposal(
        'Quiz me on gravity',
        'checkpoint',
        [],
        'orbit',
      );
      expect(g['area'], 'gravity');
      expect(
        () => coach.planProposal('Quiz me on moons', 'priority', [], 'auto'),
        throwsFormatException,
      );
      expect(
        () => coach.planProposal('Teams two and four lost power', 'recover', [
          2,
        ], 'auto'),
        throwsFormatException,
      );
    },
  );
  test(
    'Free model sees only the selected observation and proposes a legal action',
    () async {
      final cap = token();
      final coach = Coach({
        'tasks': assign(6, 30),
        'solo': false,
        'keys': <String, dynamic>{'3': cap},
        'votes': <String, dynamic>{},
        'goal': 'gravity',
      });
      var calls = 0;
      final service = Providers(
        routerKey: 'fixture',
        create: () => MockClient((req) async {
          final body = jsonDecode(utf8.decode(req.bodyBytes));
          expect(body['models'].first, 'scaledown/toolcall:free');
          expect(body['provider']['max_price']['prompt'], 0);
          expect(
            (body['models'] as List).every(
              (id) => id.endsWith(':free') || id == 'openrouter/free',
            ),
            isTrue,
          );
          expect(req.body, isNot(contains(cap)));
          expect(req.body, isNot(contains('nonce')));
          calls++;
          if (calls == 2) {
            expect(body['messages'].first['role'], 'system');
            expect(body['messages'].first['content'], contains('unfinished'));
            expect(req.body, isNot(contains('discard-this-field')));
          }
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'tool_calls': [
                      {
                        'id': 't$calls',
                        'function': {
                          'name': calls == 1 ? 'inspect_load' : 'propose',
                          'arguments': calls == 1
                              ? '{"team":2,"extra":"discard-this-field"}'
                              : jsonEncode({
                                  'intent': 'recover',
                                  'teams': [2, 4],
                                  'topic': 'auto',
                                }),
                        },
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }),
      );
      final result = await service.consult(
        coach,
        'test',
        'Teams 2 and 4 lost power',
        true,
      );
      expect(result['inspection'], 'inspect_load');
      expect(calls, 2);
      expect(result['moves'], hasLength(2));
    },
  );
  test('Gnani transport uses mono WAV and validates clip length', () async {
    final audio = Uint8List(10000);
    final header = Providers.wav(audio);
    expect(ascii.decode(header.take(4).toList()), 'RIFF');
    expect(ByteData.sublistView(header).getUint32(24, Endian.little), 16000);
    expect(() => Providers.wav(Uint8List(300000)), throwsFormatException);
    final svc = Providers(
      voiceKey: 'fixture',
      create: () => MockClient((req) async {
        expect(req.url.host, 'api.vachana.ai');
        expect(req.headers['X-API-Key-ID'], 'fixture');
        final blob = latin1.decode(req.bodyBytes);
        expect(blob, contains('prisma-v3.0'));
        expect(blob, contains('teacher.wav'));
        expect(blob, contains('verbatim'));
        expect(blob, contains('hi-IN,en-IN'));
        expect(blob, contains('keyterms'));
        expect(
          utf8.decode(req.bodyBytes, allowMalformed: true),
          contains('टीम दो'),
        );
        return http.Response(
          '{"success":true,"transcript":"Team 2 lost power"}',
          200,
        );
      }),
    );
    expect(
      await svc.transcribe('trial', base64Encode(audio)),
      'Team 2 lost power',
    );
  });
  withServerpod('Flight Director', (s, endpoints) {
    final ep = endpoints.flight;
    Future<Json> launch() async =>
        jsonDecode(await ep.launch(s, 6, 30, 1, false, 'Observe the moon'));
    Future<Json> cmd(Json r, String action, String payload) async =>
        jsonDecode(await ep.command(s, r['code'], r['key'], action, payload));
    String approval(Json p) =>
        [p['rev'], p['intent'], p['topic'], p['teams'].join(',')].join('|');
    String report(Json t, {bool fail = false}) {
      final job = Packet.decode(t['ticket']);
      return Packet.report(job, fail ? -1 : job['signal'], [0, 0, 0, 0]);
    }

    test(
      'A compound instruction protects a recipient and simulates shocks without mutating the room',
      () async {
        final h = await launch();
        final p = await cmd(
          h,
          'consult',
          'local:Team two has lost its phone. Team six is already struggling, and we have less than a minute left. Make sure everyone still gets to answer.',
        );
        expect(p['teams'], [2]);
        expect(p['constraint'], '6~59');
        expect(p['scenarios'], hasLength(4));
        expect(p['trace'], isNotEmpty);
        expect(p['moves'].single['owner'], isNot(6));
        expect((await cmd(h, 'snapshot', ''))['support'], 0);
        final result = await cmd(
          h,
          'approve',
          '${approval(p)}|${approvalStamp(p)}',
        );
        expect(result['support'], 6);
        expect(result['deadline'], greaterThan(0));
        expect(result['away'], [2]);
        expect(result['alternatives'].last['scenarios'], hasLength(4));
        expect(result['impact']['recovered'], 0);
        final t = result['tasks'][1];
        final next = await cmd(h, 'report', report(t));
        expect(next['impact']['recovered'], 1);
      },
    );
    test('Ambiguous instructions never issue a transfer', () async {
      final h = await launch();
      for (final q in [
        'Team two or three offline',
        'टीम दो का फोन बंद नहीं है',
        'Team 3 offline. Protect team 3.',
      ]) {
        expect((await cmd(h, 'consult', 'local:$q'))['error'], isNotNull);
      }
      expect((await cmd(h, 'snapshot', ''))['away'], isEmpty);
    });

    test(
      'Ten distinct field investigations require all reports and the right team',
      () async {
        final h =
            jsonDecode(await ep.launch(s, 10, 50, 1, false, 'Observations'))
                as Json;
        final member =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        expect((await cmd(member, 'field', '1.1.1000'))['error'], isNotNull);
        for (final t in h['tasks']) {
          await cmd(h, 'report', report(t));
        }
        final t = h['tasks'][0];
        expect(
          (await cmd(member, 'field', "2.${t['attempt']}.5"))['error'],
          isNotNull,
        );
        expect(
          (await cmd(member, 'field', "1.${t['attempt']}.5"))['error'],
          isNotNull,
        );
        const values = [1000, 5, 5, 0, 15, 5, 6, 15, 2, 0];
        for (int i = 0; i < 10; i++) {
          final result = await cmd(
            i == 0 ? member : h,
            'field',
            "${i + 1}.${h['tasks'][i]['attempt']}.${values[i]}",
          );
          expect(result['field'], hasLength(i + 1));
        }
        final reset = await cmd(h, 'repeat', "1.${t['attempt']}");
        expect(reset['field'], isEmpty);
      },
    );
    test(
      'Shared desk retains both stars and checks transfer learning',
      () async {
        final h =
            jsonDecode(await ep.launch(s, 2, 10, 1, false, 'Timing')) as Json;
        final a = jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        final b = jsonDecode(await ep.join(s, h['code'], 2, token())) as Json;
        await cmd(h, 'report', report(h['tasks'][0]));
        final p = await cmd(h, 'consult', 'local:Team 2 offline');
        final r = await cmd(h, 'approve', approval(p));
        expect(r['desks']['2'], 1);
        expect(r['alternatives'].first['options'], hasLength(3));
        await cmd(h, 'report', report(r['tasks'][1]));
        final v = await cmd(a, 'vote', '1');
        expect(Participation(v).ready, isFalse);
        expect((await cmd(h, 'reveal', '1'))['error'], isNotNull);
        expect((await cmd(b, 'share', "${v['rev']}.2.1"))['error'], isNotNull);
        expect((await cmd(a, 'share', '0.2.1'))['error'], isNotNull);
        final both = await cmd(a, 'share', "${v['rev']}.2.1");
        expect(Participation(both).ready, isTrue);
        expect(both['votes']['2'], isNull);
        final wrong = await cmd(a, 'explain', "2.${both['rev']}.0");
        expect(wrong['missions'].last['state'], 'hint');
        final peer = await cmd(a, 'explain', "2.${wrong['rev']}.3");
        expect(peer['missions'].last['state'], 'peer');
        final ok = await cmd(a, 'explain', "2.${peer['rev']}.2");
        expect(ok['missions'].last['state'], 'verified');
        final done = await cmd(a, 'explain', "1.${ok['rev']}.0");
        expect(done['objective'], contains('Objective met'));
        final changed = await cmd(b, 'vote', '3');
        expect(changed['objective'], isNot(contains('Objective met')));
        expect(
          (await cmd(a, 'share', "${changed['rev']}.2.1"))['error'],
          isNotNull,
        );
        expect(
          (await cmd(a, 'desk', "${changed['rev']}.2.0"))['error'],
          isNotNull,
        );
        final restore = await cmd(h, 'consult', 'local:Restore team 2');
        final back = await cmd(h, 'approve', approval(restore));
        expect(back['desks'], isEmpty);
        expect((await cmd(a, 'role', '2.0.0'))['error'], isNotNull);
      },
    );
    test(
      'Host only, stale proposal, multi-device loss and verification',
      () async {
        final h = await launch();
        final team =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        for (final op in ['consult', 'transcribe', 'approve']) {
          expect(
            (await cmd(team, op, 'local:Team 2 offline'))['error'],
            isNotNull,
          );
          expect(
            (await cmd(
              {...h, 'key': h['viewer']},
              op,
              'local:Team 2 offline',
            ))['error'],
            isNotNull,
          );
        }
        expect(team['providers'], isNull);
        expect(h['providers']['claude'], false);
        for (final prefix in ['haiku', 'sonnet', 'opus', 'other']) {
          expect(
            (await cmd(h, 'consult', '$prefix:Team 2 offline'))['error'],
            isNotNull,
          );
          expect(
            (await cmd(team, 'consult', '$prefix:Team 2 offline'))['error'],
            isNotNull,
          );
        }
        final old = await cmd(h, 'consult', 'local:Teams 2 and 4 offline');
        final initial = await cmd(h, 'report', report(h['tasks'][0]));
        expect((await cmd(h, 'approve', approval(old)))['error'], isNotNull);
        final fresh = await cmd(h, 'consult', 'local:Teams 2 and 4 offline');
        expect(fresh['moves'], hasLength(2));
        var r = await cmd(h, 'approve', approval(fresh));
        expect(r['away'], [2, 4]);
        expect(r['tasks'][0]['reading'], initial['tasks'][0]['reading']);
        expect(
          (await cmd(h, 'report', report(h['tasks'][1])))['error'],
          isNotNull,
        );
        for (final i in [1, 3]) {
          expect([2, 4], isNot(contains(r['tasks'][i]['owner'])));
          r = await cmd(h, 'report', report(r['tasks'][i]));
        }
        expect(r['tracking'][0]['status'], contains('Verified'));
        expect(r['tracking'][0]['preserved'], 1);
        expect(r['tracking'][0]['transfers'], 2);
        expect(r['tracking'][0]['outstanding'], 0);
        expect(r['tracking'][0]['elapsedMs'], greaterThanOrEqualTo(0));
        final restore = await cmd(h, 'consult', 'local:Restore team 4');
        expect((await cmd(h, 'approve', approval(restore)))['away'], [2]);
      },
    );
    test(
      'Adaptive checkpoint tracks a real correction and resists replay',
      () async {
        final h = await launch();
        final team =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        final p = await cmd(h, 'consult', 'local:Quiz me on moons');
        final r = await cmd(h, 'approve', approval(p));
        final id = r['check']['id'];
        final wrong = await cmd(team, 'respond', '$id.1');
        expect(wrong['check']['own'], false);
        expect(wrong['check']['hint'], isNotNull);
        final correct = await cmd(team, 'respond', '$id.0');
        expect(correct['check']['recovered'], 1);
        expect(correct['check']['correct'], 1);
        expect((await cmd(team, 'respond', '$id.1'))['rev'], correct['rev']);
        final p2 = await cmd(h, 'consult', 'local:Quiz me on gravity');
        await cmd(h, 'approve', approval(p2));
        expect((await cmd(team, 'respond', '$id.1'))['error'], isNotNull);
      },
    );
    test(
      'A conflicting vote automatically starts a check and a changed vote resolves it',
      () async {
        final h = await launch();
        final team =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        for (final i in [0, 1, 3, 5]) {
          await cmd(h, 'report', report(h['tasks'][i]));
        }
        final first = await cmd(team, 'vote', '0');
        expect(first['check']['auto'], true);
        expect(first['check']['question'], contains('8-second'));
        final fixed = await cmd(team, 'vote', '1');
        expect(fixed['check']['resolved'], true);
        expect(fixed['planet'], isNull);
        final after = await cmd(h, 'snapshot', '');
        expect(after['tracking'][0]['status'], startsWith('Resolved'));
      },
    );
    test(
      'A partial correction changes the check to the remaining clue',
      () async {
        final h = await launch(); // Venus, 5 seconds and no moving point.
        final team =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        for (final i in [0, 1, 3, 5]) {
          await cmd(h, 'report', report(h['tasks'][i]));
        }
        final both = await cmd(team, 'vote', '3'); // Mars
        final firstId = both['check']['id'];
        expect(both['check']['question'], contains('8-second'));
        final sky = await cmd(team, 'vote', '2'); // Earth
        final secondId = sky['check']['id'];
        expect(secondId, isNot(firstId));
        expect(sky['check']['question'], contains('same place'));
        expect(sky['check']['resolved'], false);
        expect((await cmd(team, 'respond', '$firstId.1'))['error'], isNotNull);
        final wrong = await cmd(team, 'respond', '$secondId.0');
        expect(wrong['check']['hint'], contains('fixed stars'));
        final right = await cmd(team, 'respond', '$secondId.1');
        expect(right['check']['recovered'], 1);
        expect(right['check']['resolved'], false);
        final fixed = await cmd(team, 'vote', '1');
        expect(fixed['check']['resolved'], true);
        expect(fixed['planet'], isNull);
      },
    );
    test(
      'A detected moon triggers a different check and respects teacher choice',
      () async {
        final h =
            jsonDecode(await ep.launch(s, 2, 10, 2, false, 'Detect a moon'))
                as Json;
        final team =
            jsonDecode(await ep.join(s, h['code'], 1, token())) as Json;
        for (final t in h['tasks']) {
          await cmd(h, 'report', report(t));
        }
        final first = await cmd(team, 'vote', '1');
        expect(first['check']['question'], contains('moving moon'));
        expect(first['check']['options'], contains('No, one trace is enough'));
        final p = await cmd(h, 'consult', 'local:Quiz me on gravity');
        final teacher = await cmd(h, 'approve', approval(p));
        final changed = await cmd(team, 'vote', '0');
        expect(changed['check']['id'], teacher['check']['id']);
        expect(changed['check']['auto'], false);
      },
    );
    test(
      'Spoken team numbers in English and Hindi preserve the team set',
      () async {
        final h = await launch();
        expect(
          (await cmd(h, 'consult', 'local:Team two lost its phone'))['teams'],
          [2],
        );
        expect(
          (await cmd(
            h,
            'consult',
            'local:टीम दो और चार के फोन बंद हैं',
          ))['teams'],
          [2, 4],
        );
      },
    );
    test(
      'Failed capture triggers a scoped repair and automatic follow-up',
      () async {
        final h = await launch();
        final a = await cmd(h, 'report', report(h['tasks'][1], fail: true));
        final p = await cmd(h, 'consult', 'local:What should we do next?');
        expect(p['intent'], 'retry');
        final r = await cmd(h, 'approve', approval(p));
        expect(r['tasks'][1]['attempt'], 2);
        expect(r['tasks'][0]['ticket'], a['tasks'][0]['ticket']);
        final back = await cmd(h, 'report', report(r['tasks'][1]));
        expect(back['tracking'][0]['status'], contains('Verified'));
        expect(back['planet'], isNull);
      },
    );
  });
}
