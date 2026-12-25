import 'dart:convert';
import 'dart:io';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';
import 'classroom.dart' show parse, check;

/// The free provider is opt-in. Synthetic classroom instructions only.
Future<void> main(List<String> args) async {
  final c = Client(
    args.contains('--cloud')
        ? 'https://firefly-lab.api.serverpod.space/'
        : 'http://localhost:8080/',
  );
  final ep = c.flight;
  final h = parse(await ep.launch(6, 30, 1, false, 'Judge Blackout'));
  Future<Json> call(String action, String arg) async =>
      jsonDecode(await ep.command(h['code'], h['key'], action, arg));
  final cases = [
    (
      'Team two has lost its phone. Team six is already struggling, and we have less than a minute left. Make sure everyone still gets to answer.',
      [2],
      6,
    ),
    ('टीम दो का फोन बंद है। टीम छह व्यस्त है।', [2], 6),
    ('Team teen ka phone band hai. Protect team 1.', [3], 1),
    (
      'Teams 2 and 4 lost their devices. Protect team 6. 45 seconds left.',
      [2, 4],
      6,
    ),
  ];
  try {
    for (final (i, example) in cases.indexed) {
      for (final engine in ['local', if (args.contains('--model')) 'free']) {
        final w = Stopwatch()..start();
        final p = await call('consult', '$engine:${example.$1}');
        final ok =
            p['intent'] == 'recover' &&
            jsonEncode(p['teams']) == jsonEncode(example.$2) &&
            p['moves'].length == example.$2.length &&
            p['moves'].every((m) => m['owner'] != example.$3) &&
            p['scenarios'].length == 4;
        stdout.writeln(
          'case ${i + 1} · $engine · ${p["engine"]} · ${p["inspection"] ?? "planner"} · ${w.elapsedMilliseconds} ms · ${ok ? "PASS" : "FAIL"}',
        );
        check(ok, 'Correct targets, protected team and four scenarios');
      }
    }
    final ambiguous = await call(
      'consult',
      'local:Team two or three is offline',
    );
    check(ambiguous['error'] != null, 'Clarification requested');
    final plan = await call('consult', 'local:${cases.last.$1}');
    final stamp = "${plan['rev']}|recover|auto|2,4|${approvalStamp(plan)}";
    final result = await call('approve', stamp);
    check(
      result['support'] == 6 &&
          result['away'].length == 2 &&
          result['alternatives'].last['scenarios'].length == 4,
      'Approved constraints recorded',
    );
    check(
      (await call('approve', stamp))['error'] != null,
      'Stale approval refused',
    );
    for (final id in [2, 4]) {
      final j = Packet.decode(result['tasks'][id - 1]['ticket']);
      final r = await call(
        'report',
        Packet.report(j, j['signal'], [0, 0, 0, 0]),
      );
      check(r['impact']['recovered'] == id ~/ 2, 'Recovery verified lab $id');
    }
  } finally {
    await call('close', '');
    c.close();
  }
}
