import 'dart:convert';
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:firefly_server/src/director/providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

Coach classroom() => Coach({
  'tasks': assign(6, 30),
  'solo': false,
  'support': 6,
  'keys': <String, dynamic>{'3': 'private-capability'},
  'votes': <String, dynamic>{},
  'goal': 'Judge Blackout',
});

http.Response reply(ClaudeModel model, String name, Json input) =>
    http.Response(
      jsonEncode({
        'model': model.id,
        'stop_reason': 'tool_use',
        'content': [
          {'type': 'tool_use', 'name': name, 'input': input},
        ],
      }),
      200,
    );

void main() {
  for (final model in ClaudeModel.values) {
    test(
      '${model.label} performs just one paid call for an eligible review',
      () async {
        final requests = <Json>[];
        final service = Providers(
          anthropicKey: 'private',
          limit: Allowance(1, 1),
          create: () => MockClient((req) async {
            requests.add(jsonDecode(utf8.decode(req.bodyBytes)));
            return reply(model, 'propose', {
              'intent': 'recover',
              'teams': [2],
              'topic': 'auto',
            });
          }),
        );
        await expectLater(
          service.consult(
            classroom(),
            'a',
            'Team 6 offline',
            true,
            model: model,
          ),
          throwsFormatException,
        );
        expect(requests, isEmpty);
        final p = await service.consult(
          classroom(),
          'a',
          'Team 2 offline',
          true,
          model: model,
        );
        expect(requests, hasLength(1));
        expect(requests.single['tools'].single['name'], 'propose');
        expect(p['localInspection'], isTrue);
        expect(p['engine'], 'Claude ${model.label}');
        expect(p['inspection'], 'inspect_load');
        expect(p['teams'], [2]);
      },
    );
  }
  test('Only explicitly named routes are allowed', () {
    expect(ClaudeModel.values.map((m) => m.name), ['haiku', 'sonnet']);
    for (final id in [
      'opus',
      'anthropic',
      'haiku:other',
      'claude-opus-4',
      '',
    ]) {
      expect(() => ClaudeModel.select(id), throwsFormatException);
    }
  });
  for (final model in ClaudeModel.values) {
    test(
      '${model.label} inspects then proposes without credentials or tickets in the prompt',
      () async {
        final bodies = <Json>[];
        final headers = <Map<String, String>>[];
        final urls = <Uri>[];
        final service = Providers(
          benchmarkTwoCalls: true,
          anthropicKey: 'private-key',
          routerKey: 'private-router',
          limit: Allowance(2, 2),
          create: () => MockClient((r) async {
            bodies.add(jsonDecode(utf8.decode(r.bodyBytes)));
            headers.add(r.headers);
            urls.add(r.url);
            return bodies.length == 1
                ? reply(model, 'inspect_load', {})
                : reply(model, 'propose', {
                    'intent': 'recover',
                    'teams': [2, 4],
                    'topic': 'auto',
                  });
          }),
        );
        final coach = classroom();
        final p = await service.consult(
          coach,
          'case',
          'Teams 2 and 4 offline. Protect team 6.',
          true,
          model: model,
        );
        expect(p['engine'], 'Claude ${model.label}');
        expect(p['inspection'], 'inspect_load');
        expect(bodies, hasLength(2));
        expect(bodies.last['system'], contains('unfinished'));
        for (final i in [0, 1]) {
          expect(urls[i].toString(), 'https://api.anthropic.com/v1/messages');
          expect(headers[i]['x-api-key'], 'private-key');
          expect(headers[i]['authorization'], isNull);
          expect(bodies[i]['model'], model.id);
          expect(bodies[i]['tools'].length, i == 0 ? 3 : 1);
          expect(bodies[i]['tool_choice']['disable_parallel_tool_use'], true);
          expect(
            jsonEncode(bodies[i]),
            isNot(matches('private-|nonce|ticket')),
          );
        }
        expect(
          p['moves'].every((m) => ![2, 4, 6].contains(m['owner'])),
          isTrue,
        );
        expect(coach.away, isEmpty);
      },
    );
  }
  test(
    'A bad model decision cannot move an unrelated team or trigger free routing',
    () async {
      var calls = 0;
      final s = Providers(
        benchmarkTwoCalls: true,
        anthropicKey: 'fixture',
        routerKey: 'fixture',
        limit: Allowance(1, 1),
        create: () => MockClient((r) async {
          calls++;
          return calls == 1
              ? reply(ClaudeModel.haiku, 'inspect_load', {})
              : reply(ClaudeModel.haiku, 'propose', {
                  'intent': 'recover',
                  'teams': [3],
                  'topic': 'auto',
                });
        }),
      );
      final p = await s.consult(
        classroom(),
        'case',
        'Team 2 offline',
        true,
        model: ClaudeModel.haiku,
      );
      expect(p['engine'], 'Built-in planner');
      expect(p['teams'], [2]);
      expect(p['fallback'], contains('team mismatch'));
      expect(calls, 2);
    },
  );
  test('Quota, ambiguity and local mode do not spend credits', () async {
    var opened = false;
    final s = Providers(
      benchmarkTwoCalls: true,
      anthropicKey: 'fixture',
      limit: Allowance(0, 0),
      create: () {
        opened = true;
        throw StateError('unexpected');
      },
    );
    final p = await s.consult(
      classroom(),
      'case',
      'Team 2 offline',
      true,
      model: ClaudeModel.sonnet,
    );
    expect(p['fallback'], contains('limit reached'));
    await expectLater(
      s.consult(
        classroom(),
        'case',
        'Team 2 or 4 offline',
        true,
        model: ClaudeModel.sonnet,
      ),
      throwsFormatException,
    );
    await expectLater(
      s.consult(
        classroom(),
        'case',
        'Team 2 offline',
        false,
        model: ClaudeModel.haiku,
      ),
      throwsFormatException,
    );
    expect(opened, false);
  });
  test(
    'HTTP errors, conflicting tool calls and model substitution fail closed',
    () async {
      for (final response in [
        http.Response('private-provider-detail', 429),
        reply(ClaudeModel.sonnet, 'inspect_load', {}),
        http.Response(
          jsonEncode({
            'model': ClaudeModel.haiku.id,
            'stop_reason': 'tool_use',
            'content': List.filled(2, {
              'type': 'tool_use',
              'name': 'inspect_load',
              'input': {},
            }),
          }),
          200,
        ),
      ]) {
        var count = 0;
        final s = Providers(
          benchmarkTwoCalls: true,
          anthropicKey: 'fixture',
          limit: Allowance(1, 1),
          create: () => MockClient((r) async {
            count++;
            return response;
          }),
        );
        final p = await s.consult(
          classroom(),
          'case',
          'Team 2 offline',
          true,
          model: ClaudeModel.haiku,
        );
        expect(count, 1);
        expect(p['engine'], 'Built-in planner');
        expect(jsonEncode(p), isNot(contains('private-provider-detail')));
      }
    },
  );
}
