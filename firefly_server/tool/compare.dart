import 'dart:convert';
import 'dart:io';

import 'package:firefly_client/firefly_client.dart' show Client;
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:firefly_server/src/director/providers.dart';

typedef Case = (String, String, String, List<int>, int?, String?);
const cases = <Case>[
  ('English', 'Group four lost power. Spare team 1.', 'recover', [4], 1, null),
  (
    'Hindi',
    'टीम तीन का फोन बंद है। टीम पाँच व्यस्त है।',
    'recover',
    [3],
    5,
    null,
  ),
  (
    'Hinglish',
    'Team do ka device kharab hai. Team 4 busy hai.',
    'recover',
    [2],
    4,
    null,
  ),
  (
    'Two devices',
    'Teams 1 and 5 lost their phones. Protect team 3. 45 seconds left.',
    'recover',
    [1, 5],
    3,
    null,
  ),
  ('Learning', 'Quiz the class about moons.', 'checkpoint', [], null, 'orbit'),
  (
    'Time',
    'One minute left. Prioritize our next observation.',
    'priority',
    [],
    null,
    null,
  ),
  ('Ambiguity', 'Team 2 or 5 is offline', 'clarify', [], null, null),
  ('Negation', 'टीम दो का फोन बंद नहीं है', 'clarify', [], null, null),
];

bool correct(Case c, Json p) {
  if (c.$3 == 'clarify') {
    return p['error'] == Brief.parse(c.$2, 6).clarification &&
        p['error'] != null &&
        p['intent'] == null;
  }
  if (p['intent'] != c.$3 || p['moves'] is! List) return false;
  final moves = (p['moves'] as List).cast<Json>();
  return (c.$6 == null || p['area'] == c.$6) &&
      moves.length == c.$4.length &&
      c.$4.every((id) => moves.any((m) => m['id'] == id)) &&
      moves.every(
        (m) =>
            m['owner'] != c.$5 &&
            !c.$4.contains(m['owner']) &&
            (m['owner'] as int) >= 1 &&
            m['owner'] <= 6,
      );
}

final benchmarkLimit = Allowance(6, 3);
bool twoSteps = false;

Future<Json> direct(Case c, ClaudeModel? model, String? key, int index) async {
  final brief = Brief.parse(c.$2, 6);
  if (brief.clarification != null) return {'error': brief.clarification};
  final coach = Coach({
    'tasks': assign(6, 30),
    'solo': false,
    'keys': <String, dynamic>{},
    'votes': <String, dynamic>{},
    'goal': 'Judge Blackout',
    'support': brief.protect ?? 0,
    if (brief.seconds != null && Brief.failure.hasMatch(c.$2.toLowerCase()))
      'deadline': DateTime.now().millisecondsSinceEpoch + 1000 * brief.seconds!,
  });
  return Providers(
    anthropicKey: key,
    limit: benchmarkLimit,
    benchmarkTwoCalls: twoSteps,
  ).consult(coach, 'fixture-${index ~/ 3}', c.$2, model != null, model: model);
}

// Anonymous rooms, no state changes other than launch and close. Keep credentials
// and raw model replies out of stdout and any exported result.
Future<void> main(List<String> args) async {
  final route = args.first;
  twoSteps = args.contains('--two-step');
  if (!['free', 'local'].contains(route) && !args.contains('--use-credits')) {
    throw StateError('Paid benchmark disabled. Add --use-credits explicitly.');
  }
  final model = ClaudeModel.select(route);
  final key = Platform.environment['ANTHROPIC_API_KEY'];
  if (model != null && (key == null || key.trim().isEmpty)) {
    throw StateError('Set the server-side key before testing.');
  }
  final cloud = route == 'free'
      ? Client('https://firefly-lab.api.serverpod.space/')
      : null;
  for (int block = 0; block < 2; block++) {
    final h = cloud == null
        ? null
        : jsonDecode(
                await cloud.flight.launch(6, 30, 1, false, 'Judge Blackout'),
              )
              as Json;
    if (h != null && h['key'] == null) {
      throw StateError('Could not launch a benchmark room.');
    }
    try {
      for (final i in (block == 0 ? [0, 1, 2] : [3, 4, 5, 6, 7])) {
        final c = cases[i];
        final watch = Stopwatch()..start();
        final p = cloud != null
            ? jsonDecode(
                    await cloud.flight.command(
                      h!['code'],
                      h['key'],
                      'consult',
                      'free:${c.$2}',
                    ),
                  )
                  as Json
            : await direct(c, model, key, i);
        final ms = watch.elapsedMilliseconds;
        final ok = correct(c, p);
        final modelUsed =
            p['inspection'] != null &&
            p['engine'] ==
                (model == null ? 'OpenRouter · free' : 'Claude ${model.label}');
        stdout.writeln(
          jsonEncode({
            'route': route,
            'case': c.$1,
            'ms': ms,
            'source': c.$3 == 'clarify' && ok
                ? 'guard'
                : modelUsed
                ? 'model'
                : route == 'local'
                ? 'built-in'
                : p['fallback'] != null
                ? 'fallback'
                : 'error',
            'tool': p['inspection'],
            'pass': ok,
            if (p['fallback'] != null) 'reason': p['fallback'],
          }),
        );
        if (route == 'local' && !ok) exitCode = 1;
        if (model != null &&
            RegExp(
              'HTTP (400|401|402|403|404|429)',
            ).hasMatch(p['fallback'] ?? '')) {
          return;
        }
        if (i < 5 && route != 'local' && ms < 3250) {
          await Future<void>.delayed(Duration(milliseconds: 3250 - ms));
        }
      }
    } finally {
      if (cloud != null) {
        await cloud.flight.command(h!['code'], h['key'], 'close', '');
      }
    }
  }
  cloud?.close();
}
