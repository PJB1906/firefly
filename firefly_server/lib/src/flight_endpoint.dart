import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firefly_core/firefly_core.dart';
import 'package:serverpod/serverpod.dart';
import 'generated/protocol.dart';
import 'director/coach.dart';
import 'director/budget.dart';
import 'director/learning.dart';
import 'package:firefly_core/fieldwork.dart';
import 'director/providers.dart';

// A restart recovers active monitors from PostgreSQL. Recheck under the
// room lock so parallel workers cannot publish duplicate interventions.
Future<void> patrolRooms(Session session) async {
  final endpoint = FlightEndpoint();
  final rows = await Mission.db.find(
    session,
    where: (m) =>
        (m.expires > DateTime.now().toUtc()) & m.state.like('%"pilot":true%'),
  );
  for (final row in rows) {
    final snapshot = jsonDecode(row.state) as Json;
    if (snapshot['claim'] != null ||
        snapshot['pilot'] != true ||
        snapshot['watchKey'] == _watchKey(snapshot)) {
      continue;
    }
    await endpoint._change(session, row.code, row.host, (room, d) {
      if (d['pilot'] == true &&
          d['claim'] == null &&
          d['watchKey'] != _watchKey(d)) {
        _direct(d);
        d['_event'] = 'Cloud watch · ${d['watch']}';
      }
      return null;
    }, 'patrol');
  }
}

String _watchKey(Json d) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final deadline = d['deadline'] as int? ?? 0;
  return '${Coach(d).signalKey}/${deadline == 0
      ? 0
      : deadline <= now
      ? 3
      : deadline - now <= 60000
      ? 2
      : 1}';
}

void _direct(Json d) {
  final c = Coach(d);
  final down = {...c.flags, ...c.quiet}.difference(c.away);
  final ids = down.where((i) => c.pending.any((t) => t['owner'] == i)).toList()
    ..sort();
  final previous = d['watch'] as String? ?? '';
  d['watchKey'] = _watchKey(d);
  d.remove('watchMoves');
  if (ids.isNotEmpty) {
    try {
      final p = c.plan('recover', ids, 'auto');
      d['watchMoves'] = p['moves'];
      d['watch'] =
          'Proposed · ${(p['moves'] as List).map((m) => "Lab ${m['id']} → T${m['owner']}").join('  ')}';
    } on FormatException {
      d['watch'] = 'No safe route. Check access.';
    }
  } else {
    final jobs = TeachingLoop(d, Learning(d).instructions(0)).evaluate();
    final step = jobs['steps'].first;
    d['watch'] = previous.startsWith('Proposed') && c.away.isEmpty
        ? 'Backup withdrawn · signal or task changed'
        : '${step['team'] == 0 ? "Class" : "T${step['team']}"} · ${step['prompt']}';
  }
}

class FlightEndpoint extends Endpoint {
  void _scenarios(Json proposal, Json policy) {
    if (proposal['intent'] == 'recover' &&
        (proposal['moves'] as List).isNotEmpty) {
      final first = proposal['moves'].first['owner'];
      for (final urgent in [false, true]) {
        final sample = Coach({
          ...policy,
          if (!urgent) 'flags': [...?policy['flags'] as List?, first],
          if (urgent) 'deadline': DateTime.now().millisecondsSinceEpoch + 45000,
        });
        String detail;
        try {
          final ids = List<int>.from(proposal['teams']);
          final p = sample.plan('recover', [
            ...ids,
            if (!urgent) first,
          ], 'auto');
          final choice = (p['options'] as List).firstWhere(
            (o) => o['name'] == p['strategy'],
          );
          detail =
              '${(p["moves"] as List).map((m) => "L${m["id"]} → T${m["owner"]}").join("   ")} · ${choice["peak"]} peak jobs · ${choice["qr"]} QR';
        } on FormatException {
          detail = 'No eligible device. Wait for a connection.';
        }
        proposal['scenarios'].add({
          'name': urgent ? '45 seconds left' : 'T$first also fails',
          'detail': detail,
        });
      }
    }
  }

  Providers _services(Session session, Mission room) {
    final cloud = session.serverpod.runMode == ServerpodRunMode.production;
    final local =
        session.serverpod.runMode == ServerpodRunMode.development &&
        const {
          '127.0.0.1',
          '::1',
          '::ffff:127.0.0.1',
        }.contains(session.request?.connectionInfo.remote.address.toString());
    return Providers(
      anthropicKey: cloud || local
          ? session.serverpod.getPassword('anthropicKey') ??
                session.serverpod.getPassword('ANTHROPICKEY')
          : null,
      reserve: (model) => ClaudeBudget.reserve(session, room.id!, model),
      routerKey: session.serverpod.getPassword('openRouterKey'),
      voiceKey: session.serverpod.getPassword('gnaniKey'),
    );
  }

  static final _launches = <String, List<DateTime>>{};
  Future<String> launch(
    Session session,
    int teams,
    int students,
    int target,
    bool solo,
    String goal,
  ) async {
    final now = DateTime.now().toUtc();
    final address =
        session.request?.connectionInfo.remote.address.toString() ?? 'local';
    _launches.removeWhere(
      (_, list) => list.last.isBefore(now.subtract(const Duration(minutes: 1))),
    );
    final hits = _launches.putIfAbsent(address, () => []);
    hits.removeWhere((t) => now.difference(t).inMinutes > 0);
    if (hits.length >= 50) {
      return _error('Please wait a minute before starting another room.');
    }
    hits.add(now);
    if (teams < 2 ||
        teams > 10 ||
        students < teams ||
        students > 100 ||
        target < -1 ||
        target >= worlds.length ||
        goal.length > 160) {
      return _error('Check team count and class size.');
    }
    final random = Random.secure();
    final planet = target < 0 ? random.nextInt(4) : target;
    final tasks = assign(teams, students);
    for (final task in tasks) {
      task['since'] = now.millisecondsSinceEpoch;
    }
    final signal = worlds[planet].hasMoon
        ? 2 * (1 + random.nextInt(teams ~/ 2))
        : 0;
    final data = <String, dynamic>{
      'solo': solo,
      if (goal == 'Judge Blackout' && teams == 10) 'pilot': true,
      if (goal == 'The Last Drop')
        'water': <String, dynamic>{
          'samples': <String, dynamic>{},
          'round': 0,
          'fault': 1 + random.nextInt(6),
          'source': random.nextInt(3),
          'votes': <String, dynamic>{},
          'done': false,
        },
      'started': now.millisecondsSinceEpoch,
      'goal': goal,
      'students': students,
      'tasks': tasks,
      'viewer': token(),
      'teams': teams,
      'keys': <String, dynamic>{},
      'history': ['Assigned $teams teams across two instruments.'],
      'answers': <String, dynamic>{},
      'votes': <String, dynamic>{},
    };
    // Persist the first observation with the room so the first teacher
    // command never races a redundant background revision.
    if (data['pilot'] == true) _direct(data);
    final room = await Mission.db.insertRow(
      session,
      Mission(
        code: token(7),
        host: token(36),
        target: planet,
        signalSector: signal,
        revision: 1,
        expires: now.add(const Duration(hours: 6)),
        state: jsonEncode(data),
      ),
    );
    return _view(session, room, data, room.host);
  }

  Future<String> join(
    Session session,
    String code,
    int team,
    String key,
  ) async {
    if (key.length < 22 || key.length > 60) {
      return _error('Invalid team session.');
    }
    return _change(session, code, key, (room, data) {
      if (team < 1 || team > data['teams'] || data['solo'] == true) {
        return 'Choose a team from 1 to ${data['teams']}.';
      }
      final keys = data['keys'] as Json;
      if (key == room.host || key == data['viewer']) {
        return 'Please use a new team session.';
      }
      if (keys.containsValue(key) && keys['$team'] != key) {
        return 'This session has another team.';
      }
      if (keys['$team'] != null && keys['$team'] != key) {
        return 'Team $team already joined. Choose another team.';
      }
      if (keys['$team'] == null) {
        for (final t in data['tasks']) {
          if (t['owner'] == team && t['status'] == 'waiting') {
            t['since'] = DateTime.now().millisecondsSinceEpoch;
          }
        }
      }
      (data['leases'] ??= <String, dynamic>{})['$team'] =
          DateTime.now().millisecondsSinceEpoch;
      keys['$team'] = key;
      return null;
    });
  }

  Future<String> command(
    Session session,
    String code,
    String key,
    String action,
    String payload,
  ) async {
    if (action == 'pulse') {
      // Leases are transport metadata. A heartbeat must never invalidate an approval.
      return session.db.transaction((tx) async {
        final row = await _lookup(session, code, tx);
        if (row == null) return _error('Room unavailable.');
        final state = jsonDecode(row.state) as Json;
        final id = _role(row, state, key);
        if (id == null) return _error('Join first.');
        final now = DateTime.now().millisecondsSinceEpoch;
        final leases = (state['leases'] ??= <String, dynamic>{}) as Json;
        if (id > 0 && now - (leases['$id'] as int? ?? 0) > 3500) {
          leases['$id'] = now;
          row.state = jsonEncode(state);
          await Mission.db.updateRow(session, row, transaction: tx);
        }
        return jsonEncode({
          'quiet': [
            for (final e in leases.entries)
              if (now - (e.value as int) > 18000) int.parse(e.key),
          ],
        });
      });
    }
    if (action == 'consult' || action == 'transcribe') {
      final room = await _lookup(session, code);
      if (room == null || key != room.host) {
        return _error('Only the teacher can use the director.');
      }
      final data = jsonDecode(room.state) as Json;
      if (data['claim'] != null) return _error('Mission already complete.');
      final services = _services(session, room);
      try {
        if (action == 'transcribe') {
          return jsonEncode({
            'transcript': await services.transcribe(
              code,
              payload.substring(payload.indexOf(':') + 1),
              teams: data['teams'],
              language: payload.contains(':')
                  ? payload.split(':').first
                  : 'both',
            ),
          });
        }
        if (payload.length > 220 || !payload.contains(':')) {
          return _error('Check the request and keep it short.');
        }
        final route = payload.split(':').first;
        if (!const {'local', 'free', 'claude'}.contains(route)) {
          return _error('Unknown planning provider.');
        }
        final input = payload.substring(payload.indexOf(':') + 1).trim();
        if (input.isEmpty) return _error('Describe the classroom issue.');
        final brief = Brief.parse(input, data['teams']);
        if (brief.clarification != null) return _error(brief.clarification!);
        final model = route != 'claude'
            ? null
            : brief.complexRecovery(input)
            ? ClaudeModel.sonnet
            : ClaudeModel.haiku;
        final structured =
            Brief.failure.hasMatch(input.toLowerCase()) &&
            (brief.protect != null || brief.seconds != null);
        final policy = <String, dynamic>{
          ...data,
          if (structured && brief.protect != null) 'support': brief.protect,
          if (structured && brief.seconds != null)
            'deadline':
                DateTime.now().millisecondsSinceEpoch + brief.seconds! * 1000,
        };
        final agent = Coach(policy);
        final proposal = await services.consult(
          agent,
          code,
          input,
          route != 'local',
          model: model,
        );
        if (structured && proposal['intent'] == 'recover') {
          proposal['constraint'] =
              '${brief.protect ?? -1}~${brief.seconds ?? -1}';
          (proposal['steps'] as List).insert(
            0,
            [
              if (brief.protect != null) 'Protect Team ${brief.protect}',
              if (brief.seconds != null)
                'Start ${brief.seconds}s clock on approval',
            ].join(' · '),
          );
        }
        final trace = <String>[
          'Evidence · ${agent.evidence.accepted.length} verified, ${agent.pending.length} open',
          'Participation · ${agent.votes.length} votes, ${agent.clockErrors} timing and ${agent.moonErrors} sky conflicts',
          if (model != null)
            model == ClaudeModel.sonnet
                ? 'Sonnet · multiple failures or competing constraints'
                : 'Haiku · routine review',
          if (proposal['inspection'] != null)
            proposal['localInspection'] == true
                ? 'Built-in inspection · ${proposal["inspection"]} · Claude proposed the action'
                : 'Model requested ${proposal["inspection"]}',
          if (proposal['options'] != null)
            'Simulated ${proposal["options"].length} strategies against live availability',
          if (proposal['button'] != null)
            'Approval required · verify against revision ${room.revision}',
        ];
        _scenarios(proposal, policy);
        return jsonEncode({...proposal, 'trace': trace, 'rev': room.revision});
      } on FormatException catch (e) {
        return _error(e.message);
      }
    }
    if (payload.length > 320) return _error('Invalid message.');
    if (action == 'close') {
      final result = await session.db.transaction((tx) async {
        final room = await _lookup(session, code, tx);
        if (room == null || room.host != key) {
          return _error('Only the teacher can end this class.');
        }
        await Mission.db.deleteRow(session, room, transaction: tx);
        return jsonEncode({'closed': true});
      });
      if (jsonDecode(result)['closed'] == true) {
        await _notify(session, code, -1);
      }
      return result;
    }
    if (action == 'snapshot') {
      final room = await _lookup(session, code);
      if (room == null) return _error('Room unavailable or expired.');
      return _view(session, room, jsonDecode(room.state), key);
    }
    return _change(session, code, key, (room, data) {
      final role = _role(room, data, key);
      if (role == null || role < 0) return 'Session expired. Join again.';
      final tasks = (data['tasks'] as List).cast<Json>();
      final desks = (data['desks'] as Json?) ?? <String, dynamic>{};
      if (action == 'desk') {
        final f = payload.split('.');
        if (role != 0 ||
            data['claim'] != null ||
            f.length != 3 ||
            int.tryParse(f.first) != room.revision) {
          return 'Teacher must review the current room.';
        }
        final guest = int.parse(f[1]), owner = int.parse(f[2]);
        final coach = Coach(data);
        if (!coach.away.contains(guest) ||
            (owner != 0 &&
                (!coach.joined.contains(owner) ||
                    coach.blocked.contains(owner)))) {
          return 'Choose an available joined device.';
        }
        data['desks'] = desks;
        if (owner == 0) {
          desks.remove('$guest');
        } else {
          desks['$guest'] = owner;
        }
        data['_event'] = owner == 0
            ? 'Team $guest · teacher assistance'
            : 'Team $guest shares device $owner';
        return null;
      }
      if (action == 'share') {
        final f = payload.split('.');
        if (f.length != 3 ||
            role <= 0 ||
            data['claim'] != null ||
            !Evidence(tasks).ready ||
            int.tryParse(f[0]) != room.revision ||
            desks[f[1]] != role) {
          return 'Shared desk changed. Ask the teacher.';
        }
        final choice = int.parse(f[2]);
        if (choice < 0 || choice > 3) return 'Choose a planet.';
        final id = f[1];
        final sharedVotes =
            (data['sharedVotes'] ??= <String, dynamic>{}) as Json;
        if (data['votes'][id] != null && sharedVotes[id] != role) {
          return 'Prediction already recorded. Ask the original team to review.';
        }
        sharedVotes[id] = role;
        data['votes'][id] = choice;
        data['_event'] = 'Team $id voted via device $role';
        Coach(data).followVotes(data);
        return null;
      }
      if (action == 'explain') {
        final f = payload.split('.');
        if (f.length != 3 || data['claim'] != null || !Evidence(tasks).ready) {
          return 'Check the evidence first.';
        }
        final id = f[0];
        if (role != 0 && '$role' != id && desks[id] != role) {
          return 'Choose your own team.';
        }
        final vote = data['votes'][id];
        if (vote == null || int.tryParse(f[1]) != room.revision) {
          return 'Vote changed. Review the new prediction.';
        }
        final value = int.parse(f.last);
        if (value < 0 || value > 3) return 'Select a comparison.';
        final goal = Learning(data);
        if (!goal.matches(vote)) return 'Resolve the conflicting clue first.';
        final correct = goal.transfer(vote, value, int.parse(id));
        final tries = (data['tries'] ??= <String, dynamic>{}) as Json;
        final proof = (data['proof'] ??= <String, dynamic>{}) as Json;
        if (proof[id] == vote) return 'Comparison already verified.';
        tries[id] = (tries[id] ?? 0) + 1;
        if (correct) proof[id] = vote;
        data['_event'] = correct
            ? 'Team $id · new case verified'
            : tries[id] >= 2
            ? 'Team $id · peer review requested'
            : 'Team $id · comparison hint sent';
        return null;
      }
      if (action == 'field') {
        final f = payload.split('.');
        final clues = Evidence(tasks);
        if (f.length != 3 ||
            !clues.ready ||
            clues.accepted.length != tasks.length ||
            data['claim'] != null ||
            data['water'] != null ||
            data['solo'] == true) {
          return 'Verify every report first.';
        }
        final id = int.parse(f.first);
        if (id < 1 ||
            id > tasks.length ||
            (role != 0 && role != id && desks['$id'] != role)) {
          return 'Use your own desk.';
        }
        if (f[1] != tasks[id - 1]['attempt'].toString()) {
          return 'Check the latest trial.';
        }
        final completed = (data['field'] ??= <int>[]) as List;
        if (completed.contains(id)) return null;
        if (int.tryParse(f.last) != fieldTask(clues, id).answer) {
          return 'Recheck the evidence. Try the hint.';
        }
        completed.add(id);
        data['_event'] = 'Team $id · ${fieldTask(clues, id).title} verified';
        return null;
      }
      if (action == 'role') {
        final f = payload.split('.');
        if (f.length != 3 || data['claim'] != null || data['water'] != null) {
          return 'Round closed.';
        }
        final team = int.tryParse(f[0]) ?? 0,
            step = int.tryParse(f[1]) ?? -1,
            answer = int.tryParse(f[2]) ?? -1;
        if (team < 1 ||
            team > tasks.length ||
            (role != 0 && role != team && desks["$team"] != role)) {
          return 'Choose your own team.';
        }
        final roles = (data['roles'] ??= <String, dynamic>{}) as Json;
        final job = tasks[team - 1];
        if (step != (roles['$team'] ?? 0) || step >= 5) {
          return 'Pass the phone to the next role.';
        }
        if (job['status'] != 'accepted') {
          return 'Verify the original experiment first.';
        }
        final truth = [
          0,
          job['kind'] == 'gravity' ? 1 : 0,
          job['reading'],
          1,
          0,
        ];
        if (truth[step] != answer) {
          return 'Compare your answer with the verified observation. Try again.';
        }
        roles['$team'] = step + 1;
        return null;
      }
      if (action == 'control') {
        if (role != 0 || data['claim'] != null || data['water'] != null) {
          return 'Teacher only.';
        }
        final parts = payload.split('|');
        if (parts.length != 5 || int.tryParse(parts[0]) != room.revision) {
          return 'Room changed. Review constraints again.';
        }
        final flags = parts[1].isEmpty
            ? <int>[]
            : parts[1].split(',').map(int.parse).toSet().toList();
        final protect = int.parse(parts[2]), seconds = int.parse(parts[3]);
        if (flags.any((i) => i < 1 || i > tasks.length) ||
            protect < 0 ||
            protect > tasks.length ||
            seconds < -1 ||
            seconds > 3600 ||
            !['0', '1'].contains(parts[4])) {
          return 'Check the constraints.';
        }
        data['flags'] = flags;
        data['support'] = protect;
        data['pilot'] = parts[4] == '1';
        if (seconds >= 0) {
          data['deadline'] = seconds == 0
              ? 0
              : DateTime.now().millisecondsSinceEpoch + seconds * 1000;
        }
        return null;
      }
      if (data['water'] case final Json w) {
        if (w['done'] == true) return 'Survey finished.';
        final i = int.tryParse(payload) ?? -1;
        final samples = w['samples'] as Json;
        final votes = w['votes'] as Json;
        if (action == 'sample' &&
            i >= 1 &&
            i <= 6 &&
            (role == 0 || role == i) &&
            samples['$i'] == null) {
          // Two independent passes per site. One faulty first pass must be rechecked.
          samples['$i'] = i == (w['fault'] ?? 5) && w['round'] == 0
              ? (w['source'] + 1) % 3
              : w['source'];
        } else if (action == 'recheck' &&
            role == 0 &&
            samples.length == 6 &&
            w['round'] == 0) {
          final scores = samples.values.toList();
          final outliers = samples.keys
              .where((k) => scores.where((x) => x == samples[k]).length == 1)
              .toList();
          if (outliers.length != 1) {
            return 'Insufficient agreement. Keep the investigation open.';
          }
          samples.remove(outliers.single);
          w['round'] = 1;
        } else if (action == 'nominate' &&
            samples.length == 6 &&
            w['round'] == 1 &&
            i >= 0 &&
            i < 3) {
          votes['$role'] = i;
          if (role == 0 && i == w['source']) w['done'] = true;
        } else {
          return 'Check the survey stage and team.';
        }
        return null;
      }
      final evidence = Evidence(tasks);
      if (action == 'support') {
        final i = int.tryParse(payload);
        if (role != 0 ||
            i == null ||
            i < 0 ||
            i > data['teams'] ||
            data['claim'] != null) {
          return 'Choose a team as teacher.';
        }
        data['support'] = i;
        return null;
      }
      if (action == 'exit' || action == 'vote') {
        final value = int.tryParse(payload);
        if (value == null || value < 0 || value > 3) {
          return 'Choose one of the four worlds.';
        }
        if ((action == 'exit') != (data['claim'] != null)) {
          return 'This round has ended.';
        }
        if (action == 'vote' && !evidence.ready) {
          return 'Collect both clues first.';
        }
        if (action == 'vote' && role == 0 && data['solo'] != true) {
          return 'Record a team prediction instead.';
        }
        if (action == 'vote') (data['sharedVotes'] as Json?)?.remove('$role');
        if (action == 'vote') (data['offlineVotes'] as List?)?.remove(role);
        data[action == 'exit' ? 'answers' : 'votes']['$role'] = value;
        if (action == 'vote') Coach(data).followVotes(data);
        return null;
      }
      if (data['claim'] != null) return 'Mission already complete.';
      if (action == 'respond') {
        Coach.respond(data, role, payload);
        return null;
      }
      if (action == 'publishCase') {
        if (role != 0 ||
            data['case'] != null ||
            data['solo'] == true ||
            data['water'] != null ||
            payload.length > 1400) {
          return 'One teacher investigation per room.';
        }
        final fields = jsonDecode(payload);
        if (fields is! List ||
            fields.length != 4 ||
            fields.any(
              (v) => v is! String || v.trim().isEmpty || v.length > 180,
            ) ||
            fields[1].trim() == fields[2].trim()) {
          return 'Enter a question, two distinct choices and an evidence hint.';
        }
        final right = Random.secure().nextInt(2);
        data['case'] = {
          'id': token(8),
          'question': fields[0],
          'choices': right == 0
              ? [fields[1], fields[2]]
              : [fields[2], fields[1]],
          'hint': fields[3],
          'answer': right,
          'responses': <String, dynamic>{},
        };
        data['_event'] = 'Teacher investigation published';
        return null;
      }
      if (action == 'caseVote') {
        final task = data['case'] as Json?;
        final parts = payload.split('.');
        if (role < 1 ||
            task == null ||
            parts.length != 3 ||
            parts.first != task['id'] ||
            !['0', '1'].contains(parts.last)) {
          return 'Choose a current investigation.';
        }
        final responses = task['responses'] as Json;
        final old = responses['$role'] as Json?;
        final tries = old?['tries'] ?? 0;
        if (parts[1] != '$tries' || old?['ok'] == true || tries >= 2) {
          return 'Response already recorded.';
        }
        final ok = int.parse(parts.last) == task['answer'];
        responses['$role'] = {'ok': ok, 'tries': tries + 1};
        data['_event'] =
            'Team $role · ${ok
                ? "investigation verified"
                : tries == 0
                ? "hint delivered"
                : "teacher review requested"}';
        return null;
      }
      if (action == 'challengeSignal') {
        if (role <= 0 ||
            data['goal'] != 'Judge Blackout' ||
            data['teams'] != 10 ||
            payload != room.revision.toString() ||
            (data['away'] as List? ?? []).contains(role)) {
          return 'Only active challenge teams can change their own signal.';
        }
        final flags = Set<int>.from(data['flags'] ?? []);
        final restored = flags.remove(role);
        if (!restored) flags.add(role);
        data['flags'] = flags.toList()..sort();
        data['_event'] =
            'Team $role · simulated ${restored ? "return" : "outage"}';
        return null;
      }
      if (action == 'simulate') {
        if (role != 0 ||
            data['goal'] != 'Judge Blackout' ||
            data['teams'] != 10 ||
            payload != room.revision.toString()) {
          return 'Refresh the challenge.';
        }
        final c = Coach(data);
        var count = 0;
        for (final t in tasks) {
          if (t['status'] != 'waiting' ||
              c.joined.contains(t['owner']) ||
              c.flags.contains(t['owner']) ||
              c.away.contains(t['owner'])) {
            continue;
          }
          t.addAll({
            'status': 'accepted',
            'reading': _signal(room, t),
            'simulated': true,
            'verifiedAt': DateTime.now().millisecondsSinceEpoch,
            'predictions': [0, 0, 0, 0],
          });
          count++;
        }
        if (count == 0) return 'No eligible simulated reports.';
        data['firstReport'] ??= DateTime.now().millisecondsSinceEpoch;
        data['_event'] = 'Simulation · $count reports from unjoined devices';
        data['history'].add(data['_event']);
        if (Evidence(tasks).ready) Coach(data).followVotes(data);
        return null;
      }
      if (action == 'report') {
        final p = Packet.parse(payload, 'R', 7);
        final id = int.parse(p[1]);
        if (p[0] != code || id < 1 || id > tasks.length) {
          return 'Report belongs to a different mission.';
        }
        final t = tasks[id - 1];
        if (role != 0 && t['owner'] != role) {
          return 'This task belongs to another team.';
        }
        if (p[2] != '${t['owner']}' ||
            p[3] != '${t['attempt']}' ||
            p[4] != t['nonce']) {
          return 'Old assignment. Scan the latest code.';
        }
        if (t['packet'] == payload) return null;
        if (t['status'] != 'waiting') {
          return 'Conflicting report. Request a new attempt first.';
        }
        final reading = int.parse(p[5]);
        final votes = p[6].split('-').map(int.parse).toList();
        if (votes.length != 4 ||
            votes.any((n) => n < 0 || n > 100) ||
            votes.reduce((a, b) => a + b) > t['members']) {
          return 'Check the vote count.';
        }
        final expected = _signal(room, t);
        final correct = reading == expected;
        t.addAll({
          'status': correct ? 'accepted' : 'review',
          'packet': payload,
          'reading': reading,
          'predictions': votes,
        });
        if (!correct) {
          t['issue'] = reading < 0
              ? 'The capture is incomplete.'
              : t['kind'] == 'gravity'
              ? 'The timing is outside calibration.'
              : 'The trace needs verification.';
        }
        if (correct) {
          t['verifiedAt'] = DateTime.now().millisecondsSinceEpoch;
          data['firstReport'] ??= DateTime.now().millisecondsSinceEpoch;
        }
        if (correct && Evidence(tasks).ready) Coach(data).followVotes(data);
        data['history'].add(
          'Team ${t['owner']} · ${t['kind']} · ${correct ? 'recorded' : 'check requested'}',
        );
        return null;
      }
      if (role != 0) return 'Only the teacher can change the mission.';
      if (action == 'wait') {
        data['quietUntil'] = DateTime.now().millisecondsSinceEpoch + 90000;
        return null;
      }
      if (action == 'record') {
        final f = payload.split('.');
        if (f.length != 2 || !evidence.ready || data['solo'] == true) {
          return 'Check the prediction round.';
        }
        final id = int.tryParse(f[0]), value = int.tryParse(f[1]);
        if (id == null ||
            id < 1 ||
            id > data['teams'] ||
            value == null ||
            value < 0 ||
            value > 3) {
          return 'Choose a team and a planet.';
        }
        final recorded = (data['offlineVotes'] ??= <int>[]) as List;
        if (data['votes']['$id'] != null &&
            !recorded.contains(id) &&
            data['sharedVotes']?['$id'] == null) {
          return 'This team has already voted online.';
        }
        (data['sharedVotes'] as Json?)?.remove('$id');
        if (!recorded.contains(id)) recorded.add(id);
        data['votes']['$id'] = value;
        Coach(data).followVotes(data);
        return null;
      }
      if (action == 'approve') {
        final fields = payload.split('|');
        if ((fields.length != 4 && fields.length != 5) ||
            int.tryParse(fields[0]) != room.revision) {
          return 'The room changed. Review a fresh plan before approving.';
        }
        final stamp = fields.length == 5 ? fields.last.split('~') : <String>[];
        final constraints = <String, dynamic>{};
        if (stamp.length > 1) {
          if (stamp.length != 3 || fields[1] != 'recover') {
            return 'Check constraints.';
          }
          final protect = int.parse(stamp[1]), seconds = int.parse(stamp[2]);
          if (protect < -1 ||
              protect == 0 ||
              protect > tasks.length ||
              seconds < -1 ||
              seconds == 0 ||
              seconds > 3600) {
            return 'Check constraints.';
          }
          if (protect > 0) constraints['support'] = protect;
          if (seconds > 0) {
            constraints['deadline'] =
                DateTime.now().millisecondsSinceEpoch + seconds * 1000;
          }
        }
        final coach = Coach({...data, ...constraints});
        final ids = fields[3].isEmpty
            ? <int>[]
            : fields[3].split(',').map(int.parse).toList();
        final plan = coach.plan(fields[1], ids, fields[2]);
        if (stamp.length == 3) plan['constraint'] = '${stamp[1]}~${stamp[2]}';
        if (fields.length == 5 && fields[4] != approvalStamp(plan)) {
          return 'Availability or strategy changed. Review the new recipients.';
        }
        data.addAll(constraints);
        _scenarios(plan, data);
        coach.apply(data, plan);
        data['_event'] =
            'Approved · ${plan["title"]} · ${plan["strategy"] ?? plan["intent"]}';
        return null;
      }
      if (action == 'reveal') {
        if (!evidence.ready || evidence.possible.single.index != room.target) {
          return 'Both instruments need reliable data.';
        }
        final fields = payload.split('|');
        final needOverride = data['solo'] != true && !Participation(data).ready;
        if (fields.length > 1 &&
            (fields.length != 2 ||
                int.tryParse(fields.last) != room.revision)) {
          return 'Participation changed. Review the new votes.';
        }
        if (needOverride && fields.length != 2) {
          return 'Waiting for team predictions. Confirm to reveal early.';
        }
        final guess = int.tryParse(fields.first);
        if (guess == null || guess < 0 || guess > 3) return 'Choose a planet.';
        if (needOverride) data['early'] = true;
        if (data['solo'] != true) {
          final skipped = Learning(
            data,
          ).instructions(0).where((m) => m['state'] != 'verified').length;
          data['skipped'] = skipped;
          if (skipped > 0) {
            data['_event'] = 'Revealed · $skipped comparisons unfinished';
          }
        }
        data['claim'] = guess;
        return null;
      }
      if (action == 'repeat' || action == 'reassign') {
        final args = payload.split('.');
        if (args.length != 2 && args.length != 3) return 'Invalid task.';
        final id = int.parse(args.first);
        if (id < 1 || id > tasks.length) return 'Unknown task.';
        final t = tasks[id - 1];
        if (t['attempt'] != int.parse(args[1])) {
          return 'Assignment changed. Refresh first.';
        }
        if (action == 'reassign') {
          if (t['status'] == 'accepted') return 'Task already finished.';
          final away = Coach(data).blocked.toList();
          final alternative = Director(
            evidence,
          ).plan(lost: id, exclude: away)['owner'];
          if (alternative == null) {
            return 'Restore a team before moving this task.';
          }
          if (args.length == 3 && int.tryParse(args.last) != alternative) {
            return 'Availability changed. Review again.';
          }
          t['owner'] = alternative;
        }
        if (evidence.ready) {
          data['votes'] = <String, dynamic>{};
          data.remove('offlineVotes');
          data.remove('sharedVotes');
          data.remove('proof');
          data.remove('field');
          data.remove('tries');
          if (data['check']?['auto'] == true) data.remove('check');
        }
        (data['roles'] as Json?)?.remove('$id');
        Coach.rotate(t, t['owner']);
        data['history'].add(
          '${action == 'repeat' ? 'Repeat' : 'Reassigned'} · team ${t['owner']} · attempt ${t['attempt']}',
        );
        return null;
      }
      return 'Unknown operation.';
    }, action);
  }

  // Short classroom commands ride the already open WebSocket. Never
  // retry an ambiguous write automatically (except idempotent reports).
  Stream<String> relay(
    Session session,
    String code,
    String key,
    Stream<String> frames,
  ) async* {
    yield 'ready';
    await for (final frame in frames) {
      if (frame.length > 400) return;
      final head = frame.indexOf('|');
      final tail = frame.indexOf('|', head + 1);
      if (head <= 0 ||
          tail <= head ||
          int.tryParse(frame.substring(0, head)) == null) {
        return;
      }
      final action = frame.substring(head + 1, tail);
      // Open the connection while the team is typing. This lobby channel
      // can only perform a single normal, fully validated join.
      if (code.isEmpty && key.isEmpty) {
        final fields = frame.substring(tail + 1).split('.');
        if (action != 'join' ||
            fields.length != 3 ||
            fields.first.length != 7) {
          return;
        }
        final result = await join(
          session,
          fields.first,
          int.tryParse(fields[1]) ?? -1,
          fields.last,
        );
        yield '${frame.substring(0, head)}|$result';
        return;
      }
      if (!const {
        'support',
        'desk',
        'field',
        'share',
        'explain',
        'sample',
        'simulate',
        'publishCase',
        'caseVote',
        'challengeSignal',
        'control',
        'role',
        'recheck',
        'nominate',
        'vote',
        'exit',
        'respond',
        'report',
        'approve',
        'record',
        'repeat',
        'reassign',
        'reveal',
        'wait',
      }.contains(action)) {
        return;
      }
      final response = await command(
        session,
        code,
        key,
        action,
        frame.substring(tail + 1),
      );
      yield '${frame.substring(0, head)}|$response';
    }
  }

  // In-process subscribers can use the exact committed row. Never publish
  // this private object on the message bus. Remote workers get revisions only.
  static final _listeners = <String, Set<void Function(Mission)>>{};
  Future<void> _notify(Session s, String code, int revision) async {
    try {
      await s.messages.postMessage(
        'mission:$code',
        RoomPulse(revision: revision),
      );
    } catch (_) {
      s.log(
        'Room notification unavailable. Watchers will resync.',
        level: LogLevel.warning,
      );
    }
  }

  Stream<String> watch(Session session, String code, String key, int revision) {
    late final StreamController<String> out;
    StreamSubscription<RoomPulse>? pulses;
    Mission? pending;
    Timer? catchUp;
    var last = -1, reading = false, dirty = false, stopped = false;
    String? alert;
    Future<void> sync() async {
      dirty = true;
      if (reading || stopped || out.isClosed) return;
      reading = true;
      try {
        while (dirty && !stopped) {
          dirty = false;
          final latest = pending;
          pending = null;
          final room =
              latest != null && latest.expires.isAfter(DateTime.now().toUtc())
              ? latest
              : await _lookup(session, code);
          if (stopped) return;
          if (room == null) {
            out.add(_error('Class ended or expired.'));
            unawaited(out.close());
            return;
          }
          final data = jsonDecode(room.state) as Json;
          final role = _role(room, data, key);
          if (role == null) {
            out.add(_error('Please rejoin.'));
            unawaited(out.close());
            return;
          }
          final next = role == 0
              ? Coach(
                  data,
                ).intervention(data, DateTime.now().millisecondsSinceEpoch)
              : null;
          final marker = next?['title'] as String?;
          if (room.revision > last ||
              (room.revision == last && marker != alert)) {
            last = room.revision;
            alert = marker;
            out.add(_view(session, room, data, key));
          }
        }
      } catch (e, st) {
        if (!stopped && !out.isClosed) {
          out.addError(e, st);
          unawaited(out.close());
        }
      } finally {
        reading = false;
      }
    }

    void receive(Mission row) {
      if (stopped ||
          row.revision <= last ||
          row.revision <= (pending?.revision ?? -1)) {
        return;
      }
      pending = row;
      unawaited(sync());
    }

    out = StreamController<String>(
      onListen: () {
        // Subscribe before the first read to cover a concurrent join or vote.
        (_listeners[code] ??= {}).add(receive);
        pulses = session.messages
            .createStream<RoomPulse>('mission:$code')
            .listen((p) {
              if (p.revision > last || p.revision < 0) unawaited(sync());
            });
        catchUp = Timer.periodic(
          const Duration(seconds: 10),
          (_) => unawaited(sync()),
        );
        unawaited(sync());
      },
      onCancel: () async {
        stopped = true;
        _listeners[code]?.remove(receive);
        if (_listeners[code]?.isEmpty == true) _listeners.remove(code);
        catchUp?.cancel();
        await pulses?.cancel();
      },
    );
    return out.stream;
  }

  String _error(String message) => jsonEncode({'error': message});
  Future<Mission?> _lookup(Session s, String code, [Transaction? tx]) =>
      Mission.db.findFirstRow(
        s,
        where: (m) =>
            m.code.equals(code) & (m.expires > DateTime.now().toUtc()),
        transaction: tx,
        lockMode: tx == null ? null : LockMode.forUpdate,
      );

  Future<String> _change(
    Session session,
    String code,
    String key,
    String? Function(Mission, Json) mutate, [
    String op = 'join',
  ]) async {
    try {
      Mission? committed;
      final result = await session.db.transaction((tx) async {
        final room = await _lookup(session, code, tx);
        if (room == null) return _error('Room unavailable or expired.');
        final data = jsonDecode(room.state) as Json;
        final problem = mutate(room, data);
        if (problem != null) return _error(problem);
        if (jsonEncode(data) != room.state) {
          if (data['water'] == null && data['solo'] != true) {
            final before = jsonDecode(room.state) as Json;
            for (final id in (data['votes'] as Json).keys) {
              if (before['votes'][id] != data['votes'][id]) {
                (data['proof'] as Json?)?.remove(id);
                (data['tries'] as Json?)?.remove(id);
              }
            }
            final loop = Learning(data);
            final conflicts = <String>{
              ...List<String>.from(data['conflicts'] ?? []),
            };
            for (final m in loop.instructions(0)) {
              if (m['state'] == 'review') {
                conflicts.add('${m["id"]}');
              }
            }
            data['conflicts'] = conflicts.toList();
            // A bounded journal records changes of plan, not repeated snapshots.
            if (data['pilot'] == true &&
                data['claim'] == null &&
                op != 'patrol') {
              _direct(data);
            } else if (data['pilot'] != true) {
              data.remove('watch');
              data.remove('watchKey');
              data.remove('watchMoves');
            }
            final policy = TeachingLoop(data, loop.instructions(0)).evaluate();
            final next = policy['steps'].first as Json;
            final journal = (data['decisions'] ??= <dynamic>[]) as List;
            if (journal.isEmpty ||
                journal.last['key'] != next['key'] ||
                journal.last['team'] != next['team'] ||
                journal.last['prompt'] != next['prompt']) {
              journal.add({
                ...next,
                'revision': room.revision + 1,
                'verified': policy['verified'],
              });
              if (journal.length > 40) journal.removeAt(0);
            }
            if (op == 'approve') {
              data['approvals'] = (data['approvals'] ?? 0) + 1;
            }
            final stage = loop.summary;
            if (stage != before['objective']) {
              data['objective'] = stage;
              data['_event'] = "${data['_event'] ?? op} · $stage";
            }
          }
          final events = (data['events'] ??= <dynamic>[]) as List;
          events.add({
            's':
                (DateTime.now().millisecondsSinceEpoch -
                    (data['started'] as int)) ~/
                1000,
            'r': room.revision + 1,
            'text':
                data.remove('_event') ??
                switch (op) {
                  'join' => 'Team joined',
                  'role' => 'Role check passed',
                  'control' || 'support' => 'Teacher updated constraints',
                  'report' => data['history'].last,
                  'vote' => 'Team prediction',
                  'record' => 'Teacher recorded prediction',
                  'exit' => 'Exit response',
                  'reveal' => 'Class reveal',
                  'recheck' => 'Disputed survey reopened',
                  'sample' => 'Survey received',
                  'nominate' => 'Investigation vote',
                  _ => op,
                },
          });
          if (events.length > 120) events.removeAt(0);
        }
        final encoded = jsonEncode(data);
        if (encoded != room.state) {
          room.state = encoded;
          room.revision++;
          await Mission.db.updateRow(session, room, transaction: tx);
          committed = room;
        }
        return _view(session, room, data, key);
      });
      final row = committed;
      if (row != null) {
        for (final notify
            in _listeners[code]?.toList() ?? <void Function(Mission)>[]) {
          notify(row);
        }
        await _notify(session, code, row.revision);
      }
      return result;
    } on FormatException {
      return _error('Check the packet and scan again.');
    }
  }

  int? _role(Mission room, Json data, String key) {
    if (room.host == key) return 0;
    if (data['viewer'] == key) return -1;
    for (final entry in (data['keys'] as Json).entries) {
      if (entry.value == key) return int.parse(entry.key);
    }
    return null;
  }

  Json _projectCase(Json task, int role) {
    final responses = task['responses'] as Json;
    final own = responses['$role'];
    return {
      'id': task['id'],
      'question': task['question'],
      'choices': task['choices'],
      if (role == 0) ...{
        'count': responses.length,
        'verified': responses.values.where((v) => v['ok'] == true).length,
        'review': [
          for (final e in responses.entries)
            if (e.value['tries'] == 2 && e.value['ok'] == false) e.key,
        ],
      },
      if (own != null) ...{
        'own': own,
        if (own['ok'] == false) 'hint': task['hint'],
      },
    };
  }

  int _signal(Mission room, Json t) => t['kind'] == 'gravity'
      ? worlds[room.target].reading
      : (room.signalSector == t['id'] ? 1 : 0);
  String _view(Session session, Mission room, Json data, String key) {
    final role = _role(room, data, key);
    if (role == null) return _error('Join this room first.');
    final tasks = (data['tasks'] as List).cast<Json>();
    final focus = GoalModel.shared.infer(data['goal']);
    final evidence = Evidence(tasks);
    final advice = Director(evidence, focus: focus).plan();
    final coach = Coach(data);
    final services = _services(session, room);
    advice['diagnosis'] = coach.diagnosis;
    advice['focus'] = focus.label;
    advice['prompt'] = focus.prompt;
    final votes = (data['votes'] as Json).values;
    if (evidence.ready && votes.isNotEmpty) {
      final wrongClock = votes
          .where((n) => worlds[n].reading != evidence.seconds)
          .length;
      final wrongMoon = votes
          .where((n) => worlds[n].hasMoon != evidence.moon)
          .length;
      if (wrongMoon + wrongClock > 0) {
        advice['prompt'] = wrongMoon > wrongClock
            ? 'Ask the class to check the orbit trace. $wrongMoon predictions conflict with it.'
            : 'Ask the class to compare five-swing times. $wrongClock predictions conflict with the clock.';
      }
    }
    final visible = tasks.map((t) {
      final result = Json.of(t)
        ..remove('nonce')
        ..remove('packet');
      if (role == 0 || role == t['owner']) {
        result['ticket'] = Packet.assignment(
          room.code,
          t,
          _signal(room, t),
          t['members'],
        );
      }
      return result;
    }).toList();
    return jsonEncode({
      'code': room.code,
      'votes': {
        if (data['votes']['$role'] != null) '$role': data['votes']['$role'],
      },
      if (data['water'] case final Json w)
        'water': {
          'samples': w['samples'],
          'round': w['round'],
          'done': w['done'],
          'count': (w['votes'] as Json).length,
          'mine': w['votes']['$role'],
          if (w['done'] == true) 'source': w['source'],
        },
      if (role >= 0 && data['case'] != null)
        'case': _projectCase(data['case'], role),
      'lit': Participation(data).lit.toList()..sort(),
      if (data['goal'] == 'Judge Blackout' && data['teams'] == 10) ...{
        'arena': true,
        'myFlag': (data['flags'] as List? ?? []).contains(role),
      },
      if (role == 0) ...{
        'events': data['events'] ?? [],
        'skipped': data['skipped'] ?? 0,
        'decisions': data['decisions'] ?? [],
        'approvals': data['approvals'] ?? 0,
        'impact': {
          'verified': Learning(
            data,
          ).instructions(0).where((m) => m['state'] == 'verified').length,
          'recovered': (data['reassigned'] as List? ?? [])
              .where((i) => data['tasks'][i - 1]['status'] == 'accepted')
              .length,
          'affected': (data['reassigned'] as List? ?? []).length,
          'corrected': (data['conflicts'] as List? ?? [])
              .where(
                (id) =>
                    data['votes'][id] != null &&
                    Learning(data).matches(data['votes'][id]),
              )
              .length,
          'review': Learning(
            data,
          ).instructions(0).where((m) => m['state'] == 'review').length,
          'helped': (data['tries'] as Json? ?? {}).values
              .where((n) => n > 1)
              .length,
        },
        'flags': data['flags'] ?? [],
        'pilot': data['pilot'] ?? false,
        'watch': data['watch'],
        'watchMoves': data['watchMoves'],
        'simulatedCount': (data['tasks'] as List)
            .where((t) => t['simulated'] == true)
            .length,
        'deadline': data['deadline'] ?? 0,
        'support': data['support'] ?? 0,
        'intervention': coach.intervention(
          data,
          DateTime.now().millisecondsSinceEpoch,
        ),
        'offlineVotes': [
          ...?data['offlineVotes'] as List?,
          ...?(data['sharedVotes'] as Json?)?.keys.map(int.parse),
        ],
        if (data['firstReport'] != null && data['started'] != null)
          'firstSeconds':
              ((data['firstReport'] as int) - (data['started'] as int)) ~/ 1000,
      },
      'early': data['early'] == true,
      'exitCount': (data['answers'] as Json).keys.where((i) => i != '0').length,
      if (data['claim'] != null)
        'exitCorrect': (data['answers'] as Json).entries
            .where(
              (e) =>
                  e.key != '0' &&
                  worlds[e.value].reading == worlds[room.target].reading &&
                  worlds[e.value].hasMoon != worlds[room.target].hasMoon,
            )
            .length,
      'answers': {
        if (data['answers']['$role'] != null) '$role': data['answers']['$role'],
      },
      'roles': data['roles'] ?? {},
      'desks': data['desks'] ?? {},
      if (data['water'] == null && data['solo'] != true) ...{
        'field': data['field'] ?? [],
        'objective': Learning(data).summary,
        if (role >= 0) ...{
          'missions': Learning(data).instructions(role),
          'guidance': [
            for (final item in TeachingLoop(
              data,
              Learning(data).instructions(0),
            ).evaluate()['steps'])
              if (role == 0 ||
                  item['team'] == role ||
                  data['desks']?['${item["team"]}'] == role)
                item,
          ],
        },
        if (role == 0) 'alternatives': data['alternatives'] ?? [],
      },
      'rev': room.revision,
      'role': role,
      'key': key,
      'advice': advice,
      if (role == 0)
        'providers': {
          'router': services.router,
          'voice': services.voice,
          'claude': services.claude,
        },
      'away': data['away'] ?? [],
      'tracking': coach.log(data),
      if (data['prioritize'] == true) 'priority': advice['task'],
      if (data['check'] != null) 'check': Coach.checkView(data, role),
      'tasks': visible,
      'joined': (data['keys'] as Json).keys.toList(),
      for (final k in [
        'teams',
        'students',
        'goal',
        'solo',
        'history',

        'claim',
      ])
        k: data[k],
      if (role == 0) 'viewer': data['viewer'],
      if (data['claim'] != null) 'planet': room.target,
    });
  }
}
