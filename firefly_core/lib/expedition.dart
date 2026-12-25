part of 'firefly_core.dart';

/// Compare access, never fabricated completions. Already accepted evidence
/// survives either strategy. Only use assignments in the reviewed proposal.
class ParallelWorlds {
  final Set<int> down, kept = {}, stranded = {}, reachable = {}, access = {};
  final int count;
  int beforeSeats = 0, afterSeats = 0;
  ParallelWorlds(
    List<Json> tasks,
    Iterable<int> failed,
    List<Json> moves, {
    int protected = 0,
  }) : down = failed.toSet(),
       count = tasks.length {
    final routes = <int, int>{};
    for (final m in moves) {
      final k = m['owner'] as int;
      if (k > 0 && k <= count && !down.contains(k) && k != protected)
        routes[m['id']] = k;
    }
    for (final t in tasks) {
      final i = t['id'] as int, n = t['members'] as int;
      if (t['status'] == 'accepted') kept.add(i);
      if (!down.contains(i)) {
        beforeSeats += n;
        access.add(i);
      }
      final owner = routes[i] ?? t['owner'] as int;
      if (!down.contains(owner)) {
        reachable.add(i);
        access.add(i);
      }
      if (kept.contains(i)) reachable.add(i);
      if (down.contains(i) && !kept.contains(i)) stranded.add(i);
    }
    for (final t in tasks) {
      if (access.contains(t['id'])) afterSeats += t['members'] as int;
    }
  }
}

/// No secret planet, identities or tickets are used by the teaching policy.
class TeachingLoop {
  final Json data;
  final Evidence evidence;
  final List<Json> cases;
  TeachingLoop(this.data, this.cases) : evidence = Evidence(data['tasks']);
  Json evaluate() {
    final Json votes = data['votes'],
        roles = data['roles'] ?? <String, dynamic>{};
    final work = <Json>[];
    final verified = cases.where((c) => c['state'] == 'verified').length;
    final waiting = evidence.tasks
        .where((t) => t['status'] == 'waiting')
        .toList();
    final offline = Set<int>.from([...?data['away'], ...?data['flags']]);
    final left = (data['deadline'] ?? 0) as int;
    final urgent =
        left > 0 && left - DateTime.now().millisecondsSinceEpoch <= 60000;
    void add(String key, int team, String reason, String prompt, int rank) {
      work.add({
        'key': key,
        'team': team,
        'reason': reason,
        'prompt': prompt,
        'rank': rank,
      });
    }

    for (final t in evidence.tasks) {
      if (t['status'] == 'review') {
        add(
          'retest',
          t['id'],
          'A reading needs a repeat',
          'Repeat the disputed trial. Keep the other readings.',
          100,
        );
      } else if (t['status'] == 'waiting' && offline.contains(t['owner'])) {
        add(
          'recover',
          t['id'],
          'Device unavailable',
          'Check access before moving lab ${t["id"]}.',
          96,
        );
      }
    }
    for (final c in cases) {
      final id = c['id'] as int, vote = votes['$id'];
      final low = (roles['$id'] ?? 0) == 0;
      switch (c['state']) {
        case 'review':
          final clock = worlds[vote].reading != evidence.seconds;
          final sky = worlds[vote].hasMoon != evidence.moon;
          final useClock = clock && (!sky || id.isOdd);
          add(
            useClock ? 'timing' : 'motion',
            id,
            sky && clock
                ? 'Both clues conflict'
                : clock
                ? 'Timing conflict'
                : 'Moon evidence conflicts with the vote',
            useClock
                ? 'You timed five swings in ${evidence.seconds} s. Your choice predicts ${worlds[vote].reading} s. Which pair fits the clock?'
                : 'Compare the gold point against the stars. Your choice predicts ${worlds[vote].hasMoon ? "motion" : "no motion"}. Does it fit?',
            86,
          );
        case 'peer':
          final helper = c['partner'] == 'teacher'
              ? 'the teacher'
              : 'Team ${c["partner"]}';
          add(
            'mentor',
            id,
            'Two attempts need help',
            'Ask $helper to explain the unchanged clue without giving the answer.',
            90,
          );
        case 'hint':
          add(
            'scaffold',
            id,
            'Changed clue missed',
            c['sky'] == true
                ? 'Keep the time fixed. Cross out every world with a different time.'
                : 'Keep the sky fixed. Cross out worlds with the opposite moon result.',
            80,
          );
        case 'vote':
          add(
            'invite',
            id,
            low ? 'No crew check recorded' : 'Awaiting a prediction',
            'Pass the screen to Team $id. Which clue rules out a world?',
            low ? 68 : 61,
          );
        case 'compare':
          add(
            'transfer',
            id,
            'Prediction fits both clues',
            c['sky'] == true
                ? 'Keep the clock. Imagine the opposite moon result.'
                : 'Keep the moon result. Swap five and eight seconds.',
            55,
          );
      }
    }
    if (!evidence.ready && waiting.isNotEmpty) {
      final need = evidence.seconds == null ? 'gravity' : 'orbit';
      final t =
          waiting.where((t) => t['kind'] == need).firstOrNull ?? waiting.first;
      add(
        'measure',
        t['id'],
        urgent ? 'Under time pressure' : 'Missing evidence',
        t['kind'] == 'gravity'
            ? 'Time five swings to narrow the field.'
            : 'Compare three sky frames against the fixed stars.',
        urgent ? 85 : 40,
      );
    }
    if (work.isEmpty)
      add(
        'close',
        0,
        'Checks complete',
        'Review the evidence and reveal when ready.',
        0,
      );
    work.sort((a, b) {
      final score = (b['rank'] as int).compareTo(a['rank']);
      return score != 0 ? score : (a['team'] as int).compareTo(b['team']);
    });
    return {
      'steps': work,
      'verified': verified,
      'urgent': urgent,
      'accepted': evidence.accepted.length,
    };
  }
}

List<Json> previewPackets(Json room, Iterable<String> packets) {
  final tasks = [for (final t in room['tasks']) Json.from(t)];
  for (final raw in packets) {
    final p = Packet.parse(raw, 'R', 7);
    final id = int.parse(p[1]);
    if (p[0] != room['code'] || id < 1 || id > tasks.length)
      throw const FormatException('Wrong room or lab.');
    final t = tasks[id - 1];
    if (t['ticket'] == null)
      throw const FormatException('No assignment on this device.');
    final j = Packet.decode(t['ticket']);
    if (p[2] != '${j["owner"]}' ||
        p[3] != '${j["attempt"]}' ||
        p[4] != j['nonce'])
      throw const FormatException(
        'Assignment changed. Scan the latest ticket.',
      );
    final votes = p[6].split('-').map(int.parse).toList();
    if (votes.length != 4 ||
        votes.any((x) => x < 0 || x > 100) ||
        votes.reduce((a, b) => a + b) > j['members'])
      throw const FormatException('Invalid counts.');
    final value = int.parse(p[5]);
    if (t['status'] != 'waiting' && t['reading'] != value)
      throw const FormatException('A different report is already saved.');
    t['status'] = j['signal'] == value ? 'accepted' : 'review';
    t['reading'] = value;
  }
  return tasks;
}
