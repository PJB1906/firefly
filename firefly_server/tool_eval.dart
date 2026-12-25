import 'dart:convert';
import 'dart:io';
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/director/coach.dart';
import 'package:firefly_server/src/director/providers.dart';

/// Reproducible fixtures. Does not use a microphone, external model or secrets.
Future<void> main() async {
  final results = <Json>[];
  Future<void> record(
    String category,
    String input,
    Future<bool> Function() check,
  ) async {
    bool ok = false;
    try {
      ok = await check();
    } catch (e) {
      stderr.writeln('$category $input $e');
    }
    results.add({'group': category, 'input': input, 'pass': ok});
  }

  Json state() => {
    'tasks': assign(10, 50),
    'solo': false,
    'votes': <String, dynamic>{},
    'keys': <String, dynamic>{'1': 'fixture', '3': 'fixture'},
    'history': <String>[],
    'goal': 'Science',
  };
  for (final lang in ['English', 'Hindi', 'Hinglish']) {
    for (var i = 0; i < 15; i++) {
      final id = 1 + i % 10, other = id % 10 + 1;
      final q = switch (lang) {
        'English' => [
          'Group ${TeamSpeech.english[id]} lost power. Protect team $other.',
          'Team $id is offline. Team $other is struggling. 45 seconds left.',
          'Team $id has a broken phone. Spare team $other.',
        ][i ~/ 5],
        'Hindi' => [
          'टीम ${TeamSpeech.hindi[id]} का फोन बंद है। टीम $other व्यस्त है।',
          'समूह $id का मोबाइल खराब है। टीम $other को बचाओ।',
          'टीम $id ऑफलाइन है। टीम $other को सुरक्षित रखें।',
        ][i ~/ 5],
        _ => [
          'Team $id ka phone band hai. Protect team $other.',
          'Group $id offline hai. Team $other busy hai.',
          'टीम $id ka device kharab hai. Spare team $other.',
        ][i ~/ 5],
      };
      await record(lang, q, () async {
        final b = Brief.parse(q, 10);
        final r = state()..['support'] = b.protect;
        final p = await Providers().consult(Coach(r), 'simulation', q, false);
        return b.protect == other &&
            p['intent'] == 'recover' &&
            p['teams'].single == id &&
            p['moves'].single['owner'] != other;
      });
    }
  }
  for (int i = 1; i <= 6; i++) {
    for (int j = i + 1; j <= 6; j++) {
      await record('Dual failure', 'T$i and T$j', () async {
        final r = state();
        r['tasks'][9].addAll({'status': 'accepted', 'reading': 0});
        final coach = Coach(r), p = coach.plan('recover', [i, j], 'auto');
        coach.apply(r, p);
        return p['moves'].length == 2 &&
            p['moves'].every((m) => ![i, j].contains(m['owner'])) &&
            r['tasks'][9]['status'] == 'accepted';
      });
    }
  }
  for (final q in [
    'Team 1 or 2 is down',
    'The phone is dead',
    'टीम का फोन बंद है',
    'Team 2 is not offline',
    'Team 12 lost power',
    'Maybe team 4 lost power',
    'Team 3 lost its phone. Protect team 3',
    'Team 3 is back online but team 4 is offline',
    'Team do ka phone band nahi hai',
    'टीम दो का फोन बंद नहीं है',
  ]) {
    await record(
      'Clarify',
      q,
      () async => Brief.parse(q, 10).clarification != null,
    );
  }
  for (int i = 1; i <= 10; i++) {
    await record('Reconnection', 'T$i', () async {
      final r = state(),
          leases = <String, dynamic>{
            '$i': DateTime.now().millisecondsSinceEpoch - 30000,
          };
      r['leases'] = leases;
      final stale = Coach(r).plan('recover', [i], 'auto');
      leases['$i'] = DateTime.now().millisecondsSinceEpoch;
      return !Coach(r).quiet.contains(i) &&
          approvalStamp(stale) !=
              approvalStamp(Coach(r).plan('recover', [i], 'auto'));
    });
    await record('Disputed reading', 'Lab $i', () async {
      final r = state();
      r['tasks'][i - 1]['status'] = 'review';
      final p = Coach(r).plan('diagnose', [], 'auto');
      return p['intent'] == 'retry' && p['moves'].single['id'] == i;
    });
    await record('Missing provider', 'Team $i lost its device', () async {
      final p = await Providers().consult(
        Coach(state()),
        'simulation',
        'Team $i lost its device',
        true,
      );
      return p['engine'] == 'Built-in planner' &&
          p['fallback'] != null &&
          p['moves'].single['id'] == i;
    });
  }
  final passed = results.where((r) => r['pass'] == true).length;
  stdout.writeln('$passed / ${results.length} regression scenarios passed');
  for (final r in results.where((r) => r['pass'] == false)) {
    stdout.writeln(r);
  }
  File(
    '../docs/scenarios-200.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
  if (passed != 100 || results.length != 100) exitCode = 1;
}
