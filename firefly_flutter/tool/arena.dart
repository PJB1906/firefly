import 'dart:convert';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';
import 'classroom.dart' show check, parse;

Future<void> main(List<String> args) async {
  final url = args.contains('--cloud')
      ? 'https://firefly-lab.api.serverpod.space/'
      : 'http://localhost:8080/';
  final host = Client(url), ep = host.flight;
  Future<void> room(Future<void> Function(Json) run) async {
    final r = parse(await ep.launch(10, 50, -1, false, 'Judge Blackout'));
    try {
      await run(r);
    } finally {
      await ep.command(r['code'], r['key'], 'close', '');
    }
  }

  Future<Json> cmd(Json r, String op, [String payload = '']) async =>
      parse(await ep.command(r['code'], r['key'], op, payload));
  try {
    if (args.contains('--roles')) {
      // Ten independent shared-device clients. Each submits a real protocol
      // report from its own ticket, then passes through five scripted turns.
      final devices = List.generate(10, (_) => Client(url));
      try {
        await room((r) async {
          final keys = List.generate(10, (_) => token());
          final clock = Stopwatch()..start();
          await Future.wait([
            for (final (i, device) in devices.indexed)
              () async {
                final team = i + 1;
                final view = parse(
                  await device.flight.join(r['code'], team, keys[i]),
                );
                final task = view['tasks'][i];
                final ticket = Packet.decode(task['ticket']);
                Future<Json> send(String action, String payload) async => parse(
                  await device.flight.command(
                    r['code'],
                    keys[i],
                    action,
                    payload,
                  ),
                );
                final result = await send(
                  'report',
                  Packet.report(ticket, ticket['signal'], [0, 0, 0, 0]),
                );
                final lab = result['tasks'][i];
                final answers = [
                  0,
                  lab['kind'] == 'gravity' ? 1 : 0,
                  lab['reading'],
                  1,
                  0,
                ];
                for (final (step, answer) in answers.indexed) {
                  await send('role', '$team.$step.$answer');
                }
              }(),
          ]);
          final end = await cmd(r, 'snapshot');
          check(
            end['simulatedCount'] == 0 &&
                (end['tasks'] as List).every((t) => t['status'] == 'accepted'),
            'Ten ticket-based reports, no batch fill',
          );
          check(
            [
              for (int i = 1; i <= 10; i++) end['roles']['$i'],
            ].every((count) => count == 5),
            '50 scripted turns on ten clients in ${clock.elapsedMilliseconds} ms including joins and reports',
          );
        });
      } finally {
        for (final client in devices) {
          client.close();
        }
      }
      return;
    }
    if (args.contains('--lesson')) {
      await room((r) async {
        final key = token();
        final code = r['code'];
        await ep.join(code, 1, key).then(parse);
        final payload = jsonEncode([
          'Which property changes on another planet?',
          'Weight',
          'Mass',
          'Think about the force of gravity',
        ]);
        check(
          jsonDecode(
                await ep.command(code, key, 'publishCase', payload),
              )['error'] !=
              null,
          'Student cannot publish a lesson',
        );
        await cmd(r, 'publishCase', payload);
        final task = parse(await ep.command(code, key, 'snapshot', ''))['case'];
        check(
          task['hint'] == null && task['answer'] == null,
          'Hidden answer and hint',
        );
        final wrong = task['choices'].indexOf('Mass');
        final attempt = '${task["id"]}.0.$wrong';
        final miss = parse(await ep.command(code, key, 'caseVote', attempt));
        check(miss['case']['hint'] != null, 'Evidence hint delivered');
        check(
          jsonDecode(
                await ep.command(code, key, 'caseVote', attempt),
              )['error'] !=
              null,
          'Stale attempt refused',
        );
        await ep
            .command(code, key, 'caseVote', '${task["id"]}.1.${1 - wrong}')
            .then(parse);
        check(
          (await cmd(r, 'snapshot'))['case']['verified'] == 1,
          'Teacher sees verified correction',
        );
      });
      return;
    }
    if (!args.contains('--pairs')) {
      await room((r) async {
        final key = token();
        await ep.join(r['code'], 2, key).then(parse);
        final flag = parse(
          await ep.command(
            r['code'],
            key,
            'challengeSignal',
            '${(await cmd(r, "snapshot"))["rev"]}',
          ),
        );
        check(flag['myFlag'] == true, 'Judge flagged own phone');
        final back = parse(
          await ep.command(r['code'], key, 'challengeSignal', '${flag["rev"]}'),
        );
        check(back['myFlag'] == false, 'Judge restored own signal');
        check(
          jsonDecode(
                await ep.command(r['code'], key, 'simulate', '${back['rev']}'),
              )['error'] !=
              null,
          'Student simulation refused',
        );
        final start = await cmd(r, 'simulate', '${back['rev']}');
        check(
          start['simulatedCount'] == 9 &&
              start['tasks'][1]['status'] == 'waiting',
          'Skipped joined team',
        );
        // No teacher polling, student heartbeats or open watch streams.
        await Future<void>.delayed(const Duration(seconds: 28));
        final later = await cmd(r, 'snapshot');
        check(
          later['rev'] > start['rev'] && later['watchMoves']?.first['id'] == 2,
          'Unattended cloud proposal',
        );
        await ep.command(r['code'], key, 'pulse', '');
        await Future<void>.delayed(const Duration(seconds: 8));
        final end = await cmd(r, 'snapshot');
        check(
          end['watchMoves'] == null &&
              end['rev'] > later['rev'] &&
              end['approvals'] == 0,
          'Unattended withdrawal without transfer',
        );
      });
    }
    if (!args.contains('--monitor')) {
      final jobs = [
        for (var a = 1; a <= 9; a++)
          for (var b = a + 1; b <= 10; b++) [a, b],
      ];
      Future<void> worker() async {
        while (jobs.isNotEmpty) {
          final pair = jobs.removeAt(0);
          await room((r) async {
            final flags = await cmd(
              r,
              'control',
              '${r["rev"]}|${pair.join(",")}|0|0|1',
            );
            final first = await cmd(r, 'simulate', '${flags["rev"]}');
            final p = await cmd(
              r,
              'consult',
              'local:Teams ${pair.first} and ${pair.last} lost their phones',
            );
            final moved = await cmd(
              r,
              'approve',
              '${p["rev"]}|recover|${p["topic"]}|${pair.join(",")}|${approvalStamp(p)}',
            );
            final end = await cmd(r, 'simulate', '${moved["rev"]}');
            check(
              first['simulatedCount'] == 8 &&
                  end['simulatedCount'] == 10 &&
                  end['impact']['recovered'] == 2 &&
                  (end['tasks'] as List).every(
                    (t) =>
                        t['status'] == 'accepted' && !pair.contains(t['owner']),
                  ),
              'Pair ${pair.join("+")} · 8 kept, 2 recovered',
            );
          });
        }
      }

      await Future.wait([worker(), worker(), worker()]);
    }
  } finally {
    host.close();
  }
}
