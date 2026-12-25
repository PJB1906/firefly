import 'package:firefly/link.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:firefly_client/firefly_client.dart';
import 'package:firefly_core/firefly_core.dart';

Json parse(String raw) {
  final j = jsonDecode(raw) as Json;
  if (j['error'] != null) throw StateError(j['error']);
  return j;
}

Future<void> main(List<String> args) async {
  final url = args.contains('--cloud')
      ? 'https://firefly-lab.api.serverpod.space/'
      : 'http://localhost:8080/';
  CommandLink? link;
  Json? room;

  final a = Client(url), b = Client(url);
  final times = <int>[], acks = <int>[];
  StreamSubscription<String>? sub;
  try {
    final h = parse(
      await a.flight.launch(
        2,
        10,
        1,
        false,
        'Compare gravity and sky observations',
      ),
    );
    room = h;
    final code = h['code'];
    final t = parse(await b.flight.join(code, 1, token()));
    final w = Stopwatch()..start();
    var expected = t['rev'];
    var ready = Completer<int>();
    sub = a.flight.watch(code, h['key'], h['rev']).listen((raw) {
      final j = parse(raw);
      if (j['rev'] >= expected && !ready.isCompleted) {
        ready.complete(w.elapsedMilliseconds);
      }
    });
    await ready.future.timeout(Duration(seconds: 15));
    for (var i = 0; i < 2; i++) {
      final device = i == 0 ? t : parse(await b.flight.join(code, 2, token()));
      final ticket = Packet.decode(device['tasks'][i]['ticket']);
      if (i == 1) {
        stdout.writeln(
          "Late join after first reading = ${device['tasks'][0]['status']}",
        );
      }
      parse(
        await b.flight.command(
          code,
          device['key'],
          'report',
          Packet.report(ticket, ticket['signal'], [1, 1, 1, 2]),
        ),
      );
    }
    link = CommandLink(b, code, t['key']);
    for (int i = 0; i < 120 && !link.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!link.ready) throw StateError('Relay unavailable');
    final r = Random(6);
    final board = parse(await a.flight.command(code, h['key'], 'snapshot', ''));
    expected = board['rev'];
    final n = args.contains('--extended') ? 200 : 20;
    for (int k = 0; k < n; k++) {
      await Future.delayed(Duration(milliseconds: 240 + r.nextInt(480)));
      ready = Completer<int>();
      expected++;
      w.reset();
      if (!link.ready) throw StateError('Relay lost');
      final v = parse(await link.send('vote', (k.isEven ? 3 : 2).toString()));
      acks.add(w.elapsedMilliseconds);
      if (v['rev'] != expected) throw StateError('revision mismatch');
      final elapsed = await ready.future.timeout(Duration(seconds: 12));
      times.add(elapsed);
    }
    stdout.writeln('vote to host stream ms $times');
    stdout.writeln('sender acknowledgement ms $acks');
    times.sort();
    stdout.writeln(
      'median ${(times[n ~/ 2 - 1] + times[n ~/ 2]) / 2} ms · ${times.where((v) => v < 1000).length} / $n under 1 s',
    );
  } finally {
    await sub?.cancel();
    link?.close();
    if (room != null) {
      await a.flight.command(room['code'], room['key'], 'close', '');
    }
    a.close();
    b.close();
  }
}
