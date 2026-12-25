import 'dart:convert';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';
import 'classroom.dart' show parse, check;

/// Independent two-team rooms covering all four outcomes. No model calls.
Future<void> main(List<String> args) async {
  final client = Client(
    args.contains('--cloud')
        ? 'https://firefly-lab.api.serverpod.space/'
        : 'http://localhost:8080/',
  );
  final ep = client.flight;
  Future<void> run(int target) async {
    final h = parse(await ep.launch(2, 10, target, false, 'Compare the clues'));
    final code = h['code'] as String;
    final a = token();
    Future<Json> send(String op, String arg, [String? key]) async =>
        parse(await ep.command(code, key ?? h['key'], op, arg));
    String report(Json t) {
      final packet = Packet.decode(t['ticket']);
      return Packet.report(packet, packet['signal'], [0, 0, 0, 0]);
    }

    try {
      await ep.join(code, 1, a);
      await send('report', report(h['tasks'][0]), a);
      final p = await send('consult', 'local:Team 2 lost its phone');
      final r = await send(
        'approve',
        "${p['rev']}|recover|auto|2|${approvalStamp(p)}",
      );
      check(r['desks']['2'] == 1, 'Device 1 can host Team 2');
      await send('report', report(r['tasks'][1]), a);
      final field = await send(
        'field',
        '1.${r['tasks'][0]['attempt']}.${worlds[target].reading * 200}',
        a,
      );
      check(field['field'].contains(1), 'First field investigation');
      final shared = await send('field', '2.${r['tasks'][1]['attempt']}.1', a);
      check(
        shared['field'].length == 2,
        'Displaced group completes field investigation',
      );
      final first = await send('vote', '$target', a);
      check(
        !Participation(first).ready,
        'One star cannot finish a two-team room',
      );
      final both = await send('share', "${first['rev']}.2.$target", a);
      check(
        Participation(both).ready && both['votes'].length == 1,
        'Two stars, one private vote visible',
      );
      final reject = jsonDecode(
        await ep.command(code, h['viewer'], 'share', "${both['rev']}.2.0"),
      );
      check(reject['error'] != null, 'Projector cannot submit a shared vote');
      final wrong = await send('explain', "2.${both['rev']}.$target", a);
      check(wrong['missions'].last['state'] == 'hint', 'Targeted hint issued');
      final again = await send('explain', "2.${wrong['rev']}.$target", a);
      check(
        again['missions'].last['state'] == 'peer',
        'Peer help after second miss',
      );
      final w = worlds[target];
      final clock = worlds.singleWhere(
        (v) => v.hasMoon == w.hasMoon && v.reading != w.reading,
      );
      final sky = worlds.singleWhere(
        (v) => v.hasMoon != w.hasMoon && v.reading == w.reading,
      );
      final before = await send(
        'explain',
        "1.${again['rev']}.${clock.index}",
        a,
      );
      check(
        before['missions'].last['partner'] == '1',
        'Replanned with a verified peer',
      );
      final after = await send('explain', "2.${before['rev']}.${sky.index}", a);
      check(
        after['objective'].contains('Objective met'),
        '${w.label} · both comparisons verified',
      );
      final reveal = await send('reveal', '$target');
      check(reveal['planet'] == target, 'Correct reveal');
    } finally {
      await send('close', '');
    }
  }

  try {
    await Future.wait([for (int i = 0; i < 4; i++) run(i)]);
  } finally {
    client.close();
  }
}
