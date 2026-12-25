import 'dart:convert';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';
import 'classroom.dart' show check, parse;

Future<void> main(List<String> args) async {
  final url = args.contains('--cloud')
      ? 'https://firefly-lab.api.serverpod.space/'
      : 'http://localhost:8080/';
  final host = Client(url);
  final ep = host.flight;
  final clients = List.generate(10, (_) => Client(url));
  Future<void> run(int n, String label, Future<void> Function(Json) fn) async {
    final r = parse(await ep.launch(n, n * 5, -1, false, label));
    try {
      await fn(r);
    } finally {
      await ep.command(r['code'], r['key'], 'close', '');
    }
  }

  Future<Json> cmd(Json r, String op, [String v = '']) async =>
      parse(await ep.command(r['code'], r['key'], op, v));
  String approval(Json p) =>
      [p['rev'], p['intent'], p['topic'], p['teams'].join(',')].join('|');
  String packet(Json t) {
    final j = Packet.decode(t['ticket']);
    return Packet.report(j, j['signal'], [0, 0, 0, 0]);
  }

  try {
    if (!args.contains('--pairs')) {
      await run(10, 'Live Blackout', (r) async {
        final keys = List.generate(10, (_) => token());
        final rooms = await Future.wait([
          for (int i = 0; i < 10; i++)
            clients[i].flight.join(r['code'], i + 1, keys[i]).then(parse),
        ]);
        final current = await cmd(r, 'snapshot');
        final subscriptions = [
          for (int i = 0; i < 10; i++)
            clients[i].flight
                .watch(r['code'], keys[i], current['rev'])
                .map(parse)
                .firstWhere((v) => v['tasks'][0]['status'] == 'accepted')
                .timeout(const Duration(seconds: 30)),
        ];
        await Future.wait([
          for (int i = 0; i < 10; i++)
            clients[i].flight
                .command(r['code'], keys[i], 'pulse', '')
                .then(parse),
        ]);
        await clients[0].flight.command(
          r['code'],
          keys[0],
          'report',
          packet(rooms[0]['tasks'][0]),
        );
        check(
          (await Future.wait(subscriptions)).length == 10,
          'Ten clients saw the report',
        );
        final p = await cmd(r, 'consult', 'local:Team 2 lost its phone');
        await cmd(r, 'support', '1');
        check(
          jsonDecode(
                await ep.command(r['code'], r['key'], 'approve', approval(p)),
              )['error'] !=
              null,
          'Rejected outdated approval after teacher changed constraints',
        );
        final q = await cmd(r, 'consult', 'local:Team 2 lost its phone');
        final a = await cmd(r, 'approve', approval(q));
        check(
          a['tasks'][1]['owner'] != 1,
          'Protected team received no extra work',
        );
      });
      await run(6, 'The Last Drop', (r) async {
        final k = token();
        await ep.join(r['code'], 1, k);
        check(
          jsonDecode(await ep.command(r['code'], k, 'sample', '2'))['error'] !=
              null,
          'Team cannot publish another group’s survey',
        );
        await ep.command(r['code'], k, 'sample', '1');
        for (int i = 2; i <= 6; i++) {
          await cmd(r, 'sample', '$i');
        }
        final before = (await cmd(r, 'snapshot'))['water'];
        check(
          (before['samples'] as Json).values.toSet().length == 2 &&
              before['source'] == null,
          'Conflict hides answer',
        );
        final repeat = await cmd(r, 'recheck');
        final i = [
          for (int j = 1; j <= 6; j++)
            if (repeat['water']['samples']['$j'] == null) j,
        ].single;
        final after = (await cmd(r, 'sample', '$i'))['water'];
        check(
          (after['samples'] as Json).values.toSet().length == 1,
          'Retest resolved conflict',
        );
        check(
          (await cmd(
            r,
            'nominate',
            after['samples']['1'].toString(),
          ))['water']['done'],
          'Water debrief',
        );
      });
    }
    if (!args.contains('--quick')) {
      for (int a = 1; a <= 5; a++) {
        for (int b = a + 1; b <= 6; b++) {
          await run(6, 'Blackout test', (r) async {
            final keep = List.generate(6, (i) => i + 1)
              ..remove(a)
              ..remove(b);
            await Future.wait(
              keep
                  .take(3)
                  .map((i) => cmd(r, 'report', packet(r['tasks'][i - 1]))),
            );
            final p = await cmd(
              r,
              'consult',
              'local:Teams $a and $b lost their phones',
            );
            final result = await cmd(r, 'approve', approval(p));
            final tasks = (result['tasks'] as List).cast<Json>();
            check(
              tasks.where((t) => t['status'] == 'accepted').length == 3 &&
                  tasks.every((t) => keep.contains(t['owner'])),
              'Pair $a + $b kept three readings and moved both jobs',
            );
            await Future.wait(
              tasks
                  .where((t) => t['status'] != 'accepted')
                  .map((t) => cmd(r, 'report', packet(t))),
            );
            check(
              ((await cmd(r, 'snapshot'))['tasks'] as List).every(
                (t) => t['status'] == 'accepted',
              ),
              'Pair $a + $b verified',
            );
          });
        }
      }
    }
  } finally {
    for (final c in clients) {
      c.close();
    }
    host.close();
  }
}
