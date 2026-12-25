import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/coach.dart';

/// Exhaustive, deterministic planning study. No student or provider data.
/// An unjoined device can accept a QR. One remaining phone is always busy.
void main() {
  final output = <Json>[];
  final devices = List.generate(10, (i) => i + 1);
  for (final a in devices) {
    for (final b in devices.where((n) => n > a)) {
      for (final c in [0, ...devices.where((n) => n > b)]) {
        final down = [a, b, if (c > 0) c];
        final up = devices.where((i) => !down.contains(i)).toList();
        final protected = up[down.reduce((x, y) => x + y) % up.length];
        final candidates = up.where((i) => i != protected).toList();
        final linked = up.where((i) => i.isOdd).toSet();
        final data = <String, dynamic>{
          'tasks': assign(10, 50),
          'keys': <String, dynamic>{for (final i in linked) '$i': 'test'},
          'flags': down,
          'support': protected,
          'votes': <String, dynamic>{},
          'history': <String>[],
          'solo': false,
          'goal': 'Science',
        };
        void measure(String name, List<int> recipients) {
          if (recipients.any((i) => !candidates.contains(i))) {
            throw StateError('Invalid recipient');
          }
          final loads = [
            for (final id in up) 1 + recipients.where((i) => i == id).length,
          ];
          output.add({
            'failed': down,
            'protected': protected,
            'policy': name,
            'reachable': up.length + recipients.length,
            'peak': loads.reduce(max),
            'qr': recipients.where((i) => !linked.contains(i)).length,
            'switches': [
              for (int j = 0; j < recipients.length; j++)
                if (down[j].isOdd != recipients[j].isOdd) j,
            ].length,
          });
        }

        measure('no sharing', []);
        measure('round robin', candidates.take(down.length).toList());
        for (final objective in ['auto', 'online', 'familiar']) {
          final plan = Coach(data).plan('recover', down, objective);
          final moves = (plan['moves'] as List).cast<Json>();
          measure(objective, [
            for (final id in down)
              moves.singleWhere((m) => m['id'] == id)['owner'] as int,
          ]);
        }
      }
    }
  }
  if (output.length != 825) throw StateError('Missing combination');
  for (final p in output.map((r) => r['policy']).toSet()) {
    final rows = output.where((r) => r['policy'] == p);
    int total(String k) => rows.fold(0, (n, r) => n + (r[k] as int));
    stdout.writeln(
      '$p | ${rows.length} scenarios | ${total("reachable")} reachable | ${total("qr")} QR | ${total("switches")} switches | ${rows.map((r) => r["peak"] as int).reduce(max)} max load',
    );
  }
  File('../docs/arena-400.json').writeAsStringSync(jsonEncode(output));
}
