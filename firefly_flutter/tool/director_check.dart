import 'dart:convert';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';
import 'classroom.dart' show parse, check;

Future<void> main(List<String> args) async {
  final c = Client(
    args.contains('--cloud')
        ? 'https://firefly-lab.api.serverpod.space/'
        : 'http://localhost:8080/',
  );
  final ep = c.flight;
  final r = parse(await ep.launch(6, 30, 1, false, 'Live Blackout'));
  final code = r['code'] as String, host = r['key'] as String;
  Future<Json> send(String act, String msg, [String? k]) async =>
      parse(await ep.command(code, k ?? host, act, msg));
  String stamp(Json p) =>
      "${p['rev']}|${p['intent']}|${p['topic']}|${p['teams'].join(',')}|${approvalStamp(p)}";
  final k = token();
  try {
    final t = parse(await ep.join(code, 1, k));
    final j = Packet.decode(t['tasks'][0]['ticket']);
    await send('report', Packet.report(j, 5, [0, 0, 0, 0]), k);
    check(
      jsonDecode(await ep.command(code, k, 'role', '1.1.1'))['error'] != null,
      'Cannot skip operator check',
    );
    final answers = [0, 1, 5, 1, 0];
    for (int i = 0; i < 5; i++) {
      await send('role', '1.$i.${answers[i]}', k);
    }
    final state = await send('snapshot', '');
    check(state['roles']['1'] == 5, 'Five cooperative checks recorded');
    await send('control', "${state['rev']}|2,4|5|180|1");
    final resumed = await send('snapshot', '');
    check(
      resumed['pilot'] &&
          resumed['flags'].length == 2 &&
          resumed['deadline'] > 0 &&
          resumed['support'] == 5,
      'Constraints restored',
    );
    final p = await send('consult', 'local:Teams 2 and 4 lost their phones');
    check(
      p['options'].length == 3 && p['moves'].first['owner'] == 1,
      'Three routes compared',
    );
    await Future<void>.delayed(const Duration(seconds: 20));
    final active = await send('pulse', '');
    check(active['quiet'].contains(1), 'Finished team lost contact');
    check(
      jsonDecode(await ep.command(code, host, 'approve', stamp(p)))['error'] !=
          null,
      'Old route rejected on signal change',
    );
    final q = await send('consult', 'local:Teams 2 and 4 lost their phones');
    check(
      q['moves'].every((m) => ![1, 2, 4, 5].contains(m['owner'])),
      'Silent and protected teams excluded',
    );
    final approved = await send('approve', stamp(q));
    check(
      approved['events'].last['text'].contains('Approved'),
      'Replay includes handoff',
    );
  } finally {
    await ep.command(code, host, 'close', '');
    c.close();
  }
}
