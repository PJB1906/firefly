import 'dart:convert';
import 'dart:io' show stdout;
import 'package:firefly_client/firefly_client.dart' show Client;
import 'package:firefly_core/firefly_core.dart';

/// Same six-team room. Only Team 1 joined. Team 4 has the same instrument
/// as Team 2 but needs a QR. No transfers are approved in this benchmark.
Future<void> main(List<String> args) async {
  final client = Client('https://firefly-lab.api.serverpod.space/');
  final ep = client.flight;
  const question =
      'Team 2 lost its phone. Keep each helper on the instrument they already know, even if we must carry a QR across the room.';
  final host =
      jsonDecode(await ep.launch(6, 30, 1, false, 'Judge Blackout')) as Json;
  if (host['key'] == null) throw StateError('No classroom available.');
  final code = host['code'], key = host['key'];
  try {
    final actor = jsonDecode(await ep.join(code, 1, token()));
    if (actor['key'] == null) throw StateError('No team joined.');
    stdout.writeln('Unassisted: lab 2 stranded');
    for (final route in [
      'local',
      if (args.contains('--one-paid-review')) 'claude',
      if (args.contains('--free')) 'free',
    ]) {
      await ep.command(code, actor['key'], 'pulse', '');
      final watch = Stopwatch()..start();
      final r = jsonDecode(
        await ep.command(code, key, 'consult', '$route:$question'),
      );
      if (r['moves'] == null || r['moves'].length != 1) {
        throw StateError('No valid recovery proposal.');
      }
      final move = r['moves'].first;
      final id = move['owner'] as int;
      if (move['id'] != 2 || id == 2 || id < 1 || id > 6) {
        throw StateError('Invalid transfer.');
      }
      stdout.writeln(
        '$route · ${r["engine"]} · ${r["topic"]} · device $id · preferred instrument ${id.isEven} · QR ${id != 1} · ${watch.elapsedMilliseconds} ms · fallback ${r["fallback"] != null}',
      );
      if (route == 'local' && id != 1) {
        throw StateError('Initial route changed.');
      }
    }
  } finally {
    await ep.command(code, key, 'close', '');
    client.close();
  }
}
