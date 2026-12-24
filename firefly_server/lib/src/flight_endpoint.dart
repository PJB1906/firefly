import 'dart:convert';
import 'dart:math';
import 'package:firefly_core/firefly_core.dart';
import 'package:serverpod/serverpod.dart';
import 'generated/protocol.dart';
import 'director/coach.dart';
import 'director/providers.dart';

class FlightEndpoint extends Endpoint {
  Providers _services(Session session) => Providers(
    routerKey: session.serverpod.getPassword('openRouterKey'),
    voiceKey: session.serverpod.getPassword('gnaniKey'),
  );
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
    final signal = worlds[planet].hasMoon
        ? 2 * (1 + random.nextInt(teams ~/ 2))
        : 0;
    final data = <String, dynamic>{
      'solo': solo,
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
    if (random.nextInt(10) == 0) {
      await Mission.db.deleteWhere(session, where: (m) => m.expires < now);
    }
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
    if (action == 'consult' || action == 'transcribe') {
      final room = await _lookup(session, code);
      if (room == null || key != room.host) {
        return _error('Only the teacher can use the director.');
      }
      final data = jsonDecode(room.state) as Json;
      if (data['claim'] != null) return _error('Mission already complete.');
      final services = _services(session);
      try {
        if (action == 'transcribe') {
          return jsonEncode({
            'transcript': await services.transcribe(code, payload),
          });
        }
        if (payload.length > 220 ||
            !(payload.startsWith('free:') || payload.startsWith('local:'))) {
          return _error('Check the request and keep it short.');
        }
        final input = payload.substring(payload.indexOf(':') + 1).trim();
        if (input.isEmpty) return _error('Describe the classroom issue.');
        final proposal = await services.consult(
          Coach(data),
          code,
          input,
          payload.startsWith('free:'),
        );
        return jsonEncode({...proposal, 'rev': room.revision});
      } on FormatException catch (e) {
        return _error(e.message);
      }
    }
    if (payload.length > 320) return _error('Invalid message.');
    if (action == 'snapshot') {
      final room = await _lookup(session, code);
      if (room == null) return _error('Room unavailable or expired.');
      return _view(session, room, jsonDecode(room.state), key);
    }
    return _change(session, code, key, (room, data) {
      final role = _role(room, data, key);
      if (role == null || role < 0) return 'Session expired. Join again.';
      final tasks = (data['tasks'] as List).cast<Json>();
      final evidence = Evidence(tasks);
      if (action == 'exit' || action == 'vote') {
        final value = int.tryParse(payload);
        if (value == null || value < 0 || value > 3) {
          return 'Choose one of the four worlds.';
        }
        if ((action == 'exit') != (data['claim'] != null)) {
          return 'This round has ended.';
        }
        data[action == 'exit' ? 'answers' : 'votes']['$role'] = value;
        if (action == 'vote') Coach(data).followVotes(data);
        return null;
      }
      if (data['claim'] != null) return 'Mission already complete.';
      if (action == 'respond') {
        Coach.respond(data, role, payload);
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
        data['history'].add(
          'Team ${t['owner']} · ${t['kind']} · ${correct ? 'recorded' : 'check requested'}',
        );
        return null;
      }
      if (role != 0) return 'Only the teacher can change the mission.';
      if (action == 'approve') {
        final fields = payload.split('|');
        if (fields.length != 4 || int.tryParse(fields[0]) != room.revision) {
          return 'The room changed. Review a fresh plan before approving.';
        }
        final coach = Coach(data);
        final ids = fields.last.isEmpty
            ? <int>[]
            : fields.last.split(',').map(int.parse).toList();
        final plan = coach.plan(fields[1], ids, fields[2]);
        coach.apply(data, plan);
        return null;
      }
      if (action == 'reveal') {
        if (!evidence.ready || evidence.possible.single.index != room.target) {
          return 'Both instruments need reliable data.';
        }
        final guess = int.tryParse(payload);
        if (guess == null || guess < 0 || guess > 3) return 'Choose a planet.';
        data['claim'] = guess;
        return null;
      }
      if (action == 'repeat' || action == 'reassign') {
        final args = payload.split('.');
        if (args.length != 2) return 'Invalid task.';
        final id = int.parse(args.first);
        if (id < 1 || id > tasks.length) return 'Unknown task.';
        final t = tasks[id - 1];
        if (t['attempt'] != int.parse(args.last)) {
          return 'Assignment changed. Refresh first.';
        }
        if (action == 'reassign') {
          if (t['status'] == 'accepted') return 'Task already finished.';
          final away = List<int>.from(data['away'] ?? []);
          final alternative = Director(
            evidence,
          ).plan(lost: id, exclude: away)['owner'];
          if (alternative == null) {
            return 'Restore a team before moving this task.';
          }
          t['owner'] = alternative;
        }
        Coach.rotate(t, t['owner']);
        data['history'].add(
          '${action == 'repeat' ? 'Repeat' : 'Reassigned'} · team ${t['owner']} · attempt ${t['attempt']}',
        );
        return null;
      }
      return 'Unknown operation.';
    });
  }

  Stream<String> watch(
    Session session,
    String code,
    String key,
    int revision,
  ) async* {
    var last = revision;
    bool first = true;
    while (true) {
      final room = await _lookup(session, code);
      if (room == null) {
        yield _error('Mission expired.');
        return;
      }
      if (first || room.revision != last) {
        first = false;
        final data = jsonDecode(room.state) as Json;
        if (_role(room, data, key) == null) {
          yield _error('Please rejoin.');
          return;
        }
        last = room.revision;
        yield _view(session, room, data, key);
      }
      await Future<void>.delayed(const Duration(milliseconds: 950));
    }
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
    String? Function(Mission, Json) mutate,
  ) async {
    try {
      return await session.db.transaction((tx) async {
        final room = await _lookup(session, code, tx);
        if (room == null) return _error('Room unavailable or expired.');
        final data = jsonDecode(room.state) as Json;
        final problem = mutate(room, data);
        if (problem != null) return _error(problem);
        final encoded = jsonEncode(data);
        if (encoded != room.state) {
          room.state = encoded;
          room.revision++;
          await Mission.db.updateRow(session, room, transaction: tx);
        }
        return _view(session, room, data, key);
      });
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
    final services = _services(session);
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
      'rev': room.revision,
      'role': role,
      'key': key,
      'advice': advice,
      if (role == 0)
        'providers': {'router': services.router, 'voice': services.voice},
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
        'votes',
        'answers',
        'claim',
      ])
        k: data[k],
      if (role == 0) 'viewer': data['viewer'],
      if (data['claim'] != null) 'planet': room.target,
    });
  }
}
