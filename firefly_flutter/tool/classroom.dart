import 'dart:convert';
import 'dart:io';

import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';

Json parse(String raw) {
  final result = jsonDecode(raw) as Json;
  if (result['error'] != null) throw StateError(result['error']);
  return result;
}

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
  stdout.writeln('PASS $message');
}

/// Simulate one class against a running server. No external AI services or
/// device permissions are used. The host and teams are anonymous test roles.
Future<void> main(List<String> args) async {
  if (args.isNotEmpty && (args.length != 1 || args.single != '--cloud')) {
    throw ArgumentError(
      'Run with no arguments for localhost or --cloud for the hosted demo.',
    );
  }
  final client = Client(
    args.isEmpty
        ? 'http://localhost:8080/'
        : 'https://firefly-lab.api.serverpod.space/',
  );
  final ep = client.flight;
  try {
    final host = parse(
      await ep.launch(
        10,
        50,
        1,
        false,
        'Combine gravity with the search for moons',
      ),
    );
    final String code = host['code'];
    Future<Json> cmd(Json client, String op, [String payload = '']) async =>
        parse(await ep.command(code, client['key'], op, payload));
    final stream = ep
        .watch(code, host['key'], host['rev'])
        .map(parse)
        .firstWhere((r) => r['rev'] > 1)
        .timeout(const Duration(seconds: 20));
    final teams = await Future.wait(
      List.generate(
        10,
        (i) async => parse(await ep.join(code, i + 1, token())),
      ),
    );
    check(
      (await stream)['joined'].isNotEmpty,
      'Stream updated on team arrival',
    );
    String packet(Json t) {
      final a = Packet.decode(t['ticket']);
      return Packet.report(a, a['signal'], [2, 1, 1, 1]);
    }

    await cmd(teams[0], 'report', packet(teams[0]['tasks'][0]));
    final first = await cmd(host, 'snapshot');
    final p = await cmd(host, 'consult', 'local:टीम दो और चार के फोन बंद हैं');
    check(
      p['intent'] == 'recover' && p['moves'].length == 2,
      'Hindi request produced two handoffs',
    );
    final answer = [
      p['rev'],
      p['intent'],
      p['topic'],
      p['teams'].join(','),
    ].join('|');
    final approved = await cmd(host, 'approve', answer);
    check(
      approved['tasks'][0]['reading'] == first['tasks'][0]['reading'],
      'Kept the accepted timer',
    );
    final old = jsonDecode(
      await ep.command(
        code,
        host['key'],
        'report',
        packet(teams[1]['tasks'][1]),
      ),
    );
    check(old['error'] != null, 'Old offline ticket refused');
    final after = await Future.wait(teams.map((t) => cmd(t, 'snapshot')));
    final updates = <Future<Json>>[];
    for (final task in approved['tasks']) {
      if (task['status'] == 'accepted') continue;
      final owner = task['owner'] as int;
      if (owner == 2 || owner == 4) throw StateError('Invalid transfer');
      final current = after[owner - 1];
      updates.add(
        cmd(current, 'report', packet(current['tasks'][task['id'] - 1])),
      );
    }
    await Future.wait(updates);
    final done = await cmd(host, 'snapshot');
    final e = Evidence(done['tasks']);
    check(
      e.ready && e.possible.single == World.venus && e.accepted.length == 10,
      'Ten accepted reports with two reassigned jobs',
    );
    check(
      e.accepted
              .expand((t) => (t['predictions'] as List).cast<int>())
              .reduce((a, b) => a + b) ==
          50,
      'Fifty simulated predictions',
    );
    check(
      done['tracking'].first['status'].contains('Verified'),
      'Director confirmed both replacement readings',
    );
    final t = teams.first;
    final clock = await cmd(t, 'vote', '3');
    check(
      clock['check']['question'].contains('8-second'),
      'First check targets time',
    );
    final sky = await cmd(t, 'vote', '2');
    check(
      sky['check']['question'].contains('same place'),
      'Second check switches to a stationary trace',
    );
    final id = sky['check']['id'];
    final wrong = await cmd(t, 'respond', '$id.0');
    check(wrong['check']['hint'] != null, 'Received a hint');
    final right = await cmd(t, 'respond', '$id.1');
    check(
      right['check']['recovered'] == 1 && right['check']['resolved'] == false,
      'Answer improved, vote still unresolved',
    );
    final fixed = await cmd(t, 'vote', '1');
    check(
      fixed['check']['resolved'] && fixed['planet'] == null,
      'Changed vote resolved the conflict and kept destination hidden',
    );
    final v = parse(await ep.command(code, host['viewer'], 'snapshot', ''));
    check(
      !(v['tasks'] as List).any((t) => t.containsKey('ticket')),
      'Projector has no private tickets',
    );
    final early = jsonDecode(
      await ep.command(code, host['key'], 'reveal', '1'),
    );
    check(
      early['error'] != null,
      'A single team cannot silently finish the class',
    );
    await Future.wait([
      for (final team in teams)
        if (team['role'] != 1 && team['role'] != 2 && team['role'] != 4)
          cmd(team, 'vote', '1'),
    ]);
    await cmd(host, 'record', '2.1');
    final last = await cmd(host, 'record', '4.1');
    check(
      Participation(last).ready &&
          last['lit'].length == 10 &&
          (last['votes'] as Json).isEmpty,
      'Ten private stars including two teacher-recorded predictions',
    );
    final revealed = await cmd(host, 'reveal', '1');
    check(revealed['planet'] == 1, 'Teacher revealed Venus');
    final exit = await cmd(t, 'exit', '2');
    check(exit['exitCorrect'] == 1, 'Exit question counted');
    check(
      (await cmd(host, 'close'))['closed'] == true,
      'Teacher closed the classroom',
    );
  } finally {
    client.close();
  }
}
