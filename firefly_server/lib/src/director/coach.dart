import 'dart:math' show max;
import 'package:firefly_core/firefly_core.dart';

/// Created from the public evidence only. No access to Mission.target, packet
/// signals, bearer tokens or participant names. Plans are always recomputed
/// against the locked revision before any write.
class Coach {
  final Evidence evidence;
  final bool solo;
  final Set<int> away;
  final Set<int> joined;
  static Set<int> silent(Json data) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      for (final e in (data['leases'] as Json? ?? {}).entries)
        if (now - (e.value as int) > 18000) int.parse(e.key),
    };
  }

  final Set<int> quiet, flags;
  final int deadline;
  String get signalKey => (quiet.toList()..sort()).join('.');
  Set<int> get blocked => {...quiet, ...flags, ...away, support};
  final int support;
  final FocusArea focus;
  final List<int> votes;
  Coach(Json data)
    : evidence = Evidence(data['tasks']),
      quiet = silent(data),
      flags = Set<int>.from(data['flags'] ?? []),
      deadline = data['deadline'] ?? 0,
      support = data['support'] ?? 0,
      solo = data['solo'],
      away = Set<int>.from(data['away'] ?? []),
      joined = (data['keys'] as Json).keys.map(int.parse).toSet(),
      focus = GoalModel.shared.infer(data['goal']),
      votes = (data['votes'] as Json).values.cast<int>().toList();

  int get size => evidence.tasks.length;
  List<Json> get pending =>
      evidence.tasks.where((t) => t['status'] != 'accepted').toList();
  List<Json> get disputed =>
      pending.where((t) => t['status'] == 'review').toList();
  int get clockErrors => votes
      .where(
        (i) =>
            evidence.seconds != null && worlds[i].reading != evidence.seconds,
      )
      .length;
  int get moonErrors => votes
      .where((i) => evidence.moon != null && worlds[i].hasMoon != evidence.moon)
      .length;
  String get weakness => clockErrors + moonErrors > 0
      ? (clockErrors >= moonErrors ? 'gravity' : 'orbit')
      : evidence.covered > 0 && evidence.moon == null
      ? 'orbit'
      : focus.name;
  String get diagnosis {
    if (disputed.isNotEmpty) {
      return disputed.length == 1
          ? 'One capture needs a repeat. All accepted readings are safe.'
          : '${disputed.length} captures need a repeat. All accepted readings are safe.';
    }
    if (clockErrors + moonErrors > 0) {
      return 'Votes to review · Timer $clockErrors / ${votes.length} · Sky survey $moonErrors / ${votes.length}';
    }
    if (evidence.ready) {
      return 'One world fits both measurements. Ask for a prediction before revealing it.';
    }
    if (evidence.covered > 0 && evidence.moon == null) {
      return '${evidence.covered} of ${evidence.sectors} sectors are clear. A moon could still be in the unsurveyed sky.';
    }
    if (evidence.seconds != null) {
      return 'The rounded timer leaves two worlds. A second timer alone cannot separate them.';
    }
    if (evidence.moon != null) {
      return 'The sky survey leaves two worlds. The pendulum can distinguish them.';
    }
    return 'All four worlds are possible. One team needs a timer and another needs the sky survey.';
  }

  static String lab(Json t) =>
      t['kind'] == 'gravity' ? 'Timer ${t['id']}' : 'Sector ${t['id'] ~/ 2}';

  /// The model requests one inspection and receives only this projection.
  Json inspect(String tool) => switch (tool) {
    'inspect_load' => {
      'teams': size,
      'joined': joined.toList(),
      'unavailable': away.toList(),
      'protected': support,
      'silent': quiet.toList(),
      'flagged': flags.toList(),
      'unfinished': [
        for (final t in pending)
          {'team': t['owner'], 'lab': lab(t), 'status': t['status']},
      ],
    },
    'inspect_votes' => {
      'team_votes': votes.length,
      'timer_conflicts': clockErrors,
      'orbit_conflicts': moonErrors,
      'focus': weakness,
    },
    'inspect_evidence' => {
      'worlds_remaining': evidence.possible.length,
      'has_timing': evidence.seconds != null,
      'sky_complete': evidence.moon != null,
      'sectors_checked': evidence.covered,
      'sectors_total': evidence.sectors,
      'needs_retry': [for (final t in disputed) t['owner']],
    },
    _ => throw const FormatException('Unknown inspection.'),
  };
  static const intents = [
    'recover',
    'restore',
    'retry',
    'checkpoint',
    'priority',
    'diagnose',
  ];
  static const inspections = [
    'inspect_load',
    'inspect_evidence',
    'inspect_votes',
  ];
  static String normalizeTeams(String input) =>
      TeamSpeech.normalizeTeams(input);
  static List<int> numbers(String text) => TeamSpeech.numbers(text);

  Json interpret(String input) {
    final s = input.toLowerCase();
    final brief = Brief.parse(s, size);
    if (brief.clarification != null) {
      throw FormatException(brief.clarification!);
    }
    final ids = brief.failed;
    bool has(String pattern) => RegExp(pattern).hasMatch(s);
    final kind =
        Brief.back.hasMatch(s) ||
            has(r'back online|return|restor|फिर से जुड़|वापस')
        ? 'restore'
        : Brief.failure.hasMatch(s) ||
              has(
                r'lost|offline|died|dead|broken|switched off|phone is off|not working|फोन नहीं चल|फ़ोन नहीं चल|काम नहीं कर|बन्द|बंद|ख़राब|फोन खो|डिस्कनेक्ट|phone failed|device failed|missing phone|battery|recover|reassign|disconnect|unavailable|down|बंद|खराब|ऑफलाइन|बैटरी',
              )
        ? 'recover'
        : has(r'repeat|retry|retest|invalid|दोहरा|दोबारा')
        ? 'retry'
        : has(
            r'quiz|confus|question|teach|check understanding|checkpoint|misconception|wrong vote|समझ|सवाल|प्रश्न',
          )
        ? 'checkpoint'
        : has(r'fast|minute|time left|priorit|next|मिनट|अगला')
        ? 'priority'
        : 'diagnose';
    return {
      'intent': kind,
      'teams': ['recover', 'restore', 'retry'].contains(kind) ? ids : <int>[],
      'topic': kind == 'checkpoint' ? GoalModel.shared.infer(s).name : 'auto',
    };
  }

  /// A model can select an intervention, but the teacher's explicit subject
  /// takes priority over the room focus or a generic model suggestion.
  Json planProposal(
    String input,
    String intent,
    List<int> teams,
    String topic,
  ) {
    final request = interpret(input);
    if (request['intent'] == 'checkpoint') {
      if (intent != 'checkpoint') {
        throw const FormatException(
          'Model proposal · expected a question',
        );
      }
      final subject = request['topic'];
      if (subject == 'orbit' || subject == 'gravity') topic = subject;
    }
    if (['recover', 'restore'].contains(request['intent']) &&
        (intent != request['intent'] ||
            teams.length != (request['teams'] as List).length ||
            !(request['teams'] as List).every(teams.contains))) {
      throw const FormatException(
        'Model proposal · incomplete device request',
      );
    }
    if (['recover', 'restore'].contains(intent)) {
      final spoken = Brief.parse(input, size).failed;
      if (spoken.isEmpty ||
          spoken.length != teams.length ||
          !spoken.every(teams.contains)) {
        throw const FormatException('Confirm the affected teams first.');
      }
    }
    return plan(intent, teams, topic);
  }

  Json plan(String intent, List<int> teams, String topic) {
    if (!intents.contains(intent) ||
        ![
          'auto',
          'gravity',
          'orbit',
          'reasoning',
          if (intent == 'recover') ...['familiar', 'online', 'spread'],
        ].contains(topic) ||
        teams.any((n) => n < 1 || n > size) ||
        teams.length > size) {
      throw FormatException(
        'Choose a supported action and team numbers from 1 to $size.',
      );
    }
    final ids = teams.toSet();
    final next = Director(evidence, focus: focus).plan();
    final steps = <String>[];
    final moves = <Json>[];
    final result = <String, dynamic>{
      'intent': intent,
      'teams': ids.toList(),
      'topic': topic,
      'diagnosis': diagnosis,
      'steps': steps,
      'moves': moves,
      'title': 'Evidence review',
    };
    if (intent == 'diagnose') {
      if (disputed.isNotEmpty) return plan('retry', [], 'auto');
      if (clockErrors + moonErrors > 0) return plan('checkpoint', [], 'auto');
      if (!evidence.ready) return plan('priority', [], 'auto');
      steps.add('Ask for the clue that rules out the nearest alternative.');
      steps.add('Reveal stays under your control.');
      return result;
    }
    if (intent == 'recover' || intent == 'restore') {
      if (solo) {
        throw const FormatException(
          'Device handoffs are available in a hosted class. Try a checkpoint here.',
        );
      }
      if (intent == 'recover' && ids.contains(support)) {
        throw const FormatException(
          'A protected team is also marked unavailable. Check the flags.',
        );
      }
      if (ids.isEmpty) {
        throw const FormatException(
          'Include the team number, for example “Team 2 lost its phone”.',
        );
      }
      if (intent == 'restore') {
        if (!ids.every(away.contains)) {
          throw const FormatException(
            'Only unavailable teams can be restored.',
          );
        }
        result['title'] = 'Welcome back · ${ids.join(', ')}';
        steps.add(
          'Return these teams to the assignment pool. Keep current assignments in place.',
        );
        result['button'] = 'Restore teams';
        return result;
      }
      final excluded = {...blocked, ...ids};
      final available = [
        for (int i = 1; i <= size; i++)
          if (!excluded.contains(i)) i,
      ];
      if (available.isEmpty) {
        throw const FormatException(
          'No eligible replacement. Wait for a signal or confirm another device before transferring.',
        );
      }
      if (ids.every(away.contains)) {
        throw const FormatException('Those devices have already been covered.');
      }
      final jobs = pending.where((t) => ids.contains(t['owner'])).toList();
      final base = {
        for (final i in available)
          i: pending.where((t) => t['owner'] == i).length,
      };
      final urgent =
          deadline > 0 &&
          deadline - DateTime.now().millisecondsSinceEpoch <= 60000;
      final options = <Json>[];
      for (final mode in ['Balance', 'Instrument match', 'Connected first']) {
        final loads = {...base};
        final owners = <int>[];
        int qr = 0, change = 0;
        for (final task in jobs) {
          int cost(int i) =>
              loads[i]! * (mode == 'Balance' ? 8 : 3) +
              (joined.contains(i)
                  ? 0
                  : mode == 'Connected first'
                  ? 100
                  : 2) +
              (i.isOdd == (task['kind'] == 'gravity')
                  ? 0
                  : mode == 'Instrument match'
                  ? 9
                  : 1);
          final order = [...available]
            ..sort(
              (a, b) => cost(a) == cost(b)
                  ? a.compareTo(b)
                  : cost(a).compareTo(cost(b)),
            );
          final k = order.first;
          owners.add(k);
          loads[k] = loads[k]! + 1;
          if (!joined.contains(k)) qr++;
          if (k.isOdd != (task['kind'] == 'gravity')) change++;
        }
        final peak = loads.values.reduce(max);
        final score =
            qr * (urgent ? 100 : 8) +
            peak * 4 +
            change * 2 +
            loads.values.fold<int>(0, (s, x) => s + x * x);
        options.add({
          'name': mode,
          'owners': owners,
          'peak': peak,
          'qr': qr,
          'switches': change,
          'score': score,
        });
      }
      final preference = const {
        'familiar': 'switches',
        'online': 'qr',
        'spread': 'peak',
      }[topic];
      // The model can suggest an objective. It never chooses a recipient.
      final best = options.reduce((a, b) {
        if (preference != null && a[preference] != b[preference]) {
          return a[preference] < b[preference] ? a : b;
        }
        return a['score'] <= b['score'] ? a : b;
      });
      result['options'] = options;
      result['rationale'] = [
        if (preference != null)
          'Priority · ${{'familiar': 'same instrument', 'online': 'fewer QR transfers', 'spread': 'lowest peak workload'}[topic]}',
        if (support > 0) 'T$support excluded by the teacher',
        if (quiet.isNotEmpty)
          'No signal from ${quiet.map((i) => "T$i").join(", ")}',
        if (urgent) 'Under a minute • prefer connected devices',
        '${evidence.accepted.length} readings kept',
        '${best["peak"]} jobs at peak • ${best["qr"]} QR transfers',
      ].join('  ·  ');
      result['scenarios'] = [
        {
          'name': 'Wait for reconnection',
          'detail': 'Jobs on hold · ${jobs.length}. No new tickets.',
        },
        if (jobs.isNotEmpty)
          {
            'name': 'First phone reconnects',
            'detail':
                'Back with T${jobs.first["owner"]} · ${jobs.where((j) => j["owner"] == jobs.first["owner"]).length}   /   Still to move · ${jobs.where((j) => j["owner"] != jobs.first["owner"]).length}',
          },
      ];
      result['strategy'] = best['name'];
      result['signalKey'] = signalKey;
      final load = {...base};
      for (int j = 0; j < jobs.length; j++) {
        final task = jobs[j];
        final owner = best['owners'][j] as int;
        final prior = load[owner]!;
        final status = joined.contains(owner)
            ? 'joined'
            : 'needs an offline QR';
        final fit = owner.isOdd == (task['kind'] == 'gravity')
            ? ' · same instrument'
            : '';
        steps.add('Team $owner · $status · $prior open before transfer$fit');
        load[owner] = prior + 1;
        moves.add({'id': task['id'], 'owner': owner});
        steps.add('${lab(task)}   ·   Team ${task['owner']} → $owner');
        if (ids.contains(task['id']) || away.contains(task['id'])) {
          steps.add(
            'Team ${task["id"]} shares device $owner for voting and role checks.',
          );
        }
      }
      result['title'] = ids.length == 1
          ? 'Cover team ${ids.first}'
          : 'Cover teams ${ids.join(' + ')}';
      result['button'] = 'Approve handoff';
      final kept = evidence.accepted.length;
      if (moves.isEmpty) {
        steps.add(
          'No work to transfer. Keep completed readings and skip unavailable teams in future assignments.',
        );
      } else {
        final keep = kept == 0
            ? ''
            : 'Keep $kept accepted ${kept == 1 ? 'reading' : 'readings'}. ';
        steps.add(
          '${keep}Replace ${moves.length} old ${moves.length == 1 ? 'ticket' : 'tickets'}.',
        );
      }
      result['why'] =
          'I compared remaining workload, joined devices and experience with the instrument. Share new QR codes with offline teams.';
    } else if (intent == 'retry') {
      final redo = disputed.where(
        (t) => ids.isEmpty || ids.contains(t['owner']),
      );
      if (redo.isEmpty) {
        throw const FormatException(
          'No disputed readings for that selection. Verified evidence stays locked.',
        );
      }
      for (final t in redo) {
        moves.add({'id': t['id'], 'owner': t['owner']});
        steps.add(
          'Team ${t['owner']} · ${lab(t)} · attempt ${t['attempt'] + 1}',
        );
      }
      result['title'] = 'Repair the experiment';
      result['button'] = 'Issue new trials';
      result['why'] =
          'Only disputed trials change. I’ll check the next result against the instrument.';
    } else if (intent == 'checkpoint') {
      final area = topic == 'auto' || topic == 'reasoning' ? weakness : topic;
      result['area'] = area;
      result['title'] = 'Check understanding';
      result['button'] = solo ? 'Start challenge' : 'Send to teams';
      steps.add(questions[area]![0]);
      result['why'] =
          'I’ll give a hint after a wrong response and track how many teams correct it. No planet is revealed.';
    } else {
      if (evidence.ready) {
        return plan('diagnose', [], 'auto');
      }
      if (disputed.isNotEmpty) return plan('retry', [], 'auto');
      result['title'] = 'Fastest useful observation';
      result['task'] = next['task'];
      final t = evidence.tasks[next['task'] - 1];
      steps.add('Team ${t['owner']}   ·   ${lab(t)}');
      steps.add(next['message']);
      result['button'] = 'Highlight next task';
      result['why'] =
          'I ranked open observations by expected information gain and teaching focus. I’ll update the priority as new clues arrive.';
    }
    return result;
  }

  /// A delay is a reason to check in, never proof that a device failed.
  /// Only propose a transfer for evidence still needed by the whole room.
  Json? intervention(Json data, int now) {
    if (solo || data['claim'] != null || evidence.ready) return null;
    if (disputed.isNotEmpty) {
      return {
        ...plan('retry', [], 'auto'),
        'observation': diagnosis,
      };
    }
    if (evidence.accepted.isEmpty || (data['quietUntil'] ?? 0) > now) {
      return null;
    }
    final candidates = pending.where((t) {
      final needed = t['kind'] == 'gravity'
          ? evidence.seconds == null
          : evidence.moon == null;
      return needed &&
          // A delay must never trigger a forbidden transfer during a room read.
          t['owner'] != support &&
          !away.contains(t['owner']) &&
          now - (t['since'] ?? now) >= 60000;
    }).toList();
    if (candidates.isEmpty || size - away.length < 2) return null;
    candidates.sort((a, b) => (a['since'] as int).compareTo(b['since']));
    final t = candidates.first;
    final owner = t['owner'] as int;
    if (!evidence.tasks.any(
      (t) => t['id'] != owner && !blocked.contains(t['id']),
    )) {
      return null;
    }
    final idle = (now - (t['since'] as int)) ~/ 1000;
    return {
      ...plan('recover', [owner], 'auto'),
      'observation':
          '${lab(t)} has no report after ${idle}s. Check with Team $owner before moving their unfinished work.',
      'team': owner,
    };
  }

  static void rotate(Json t, int owner) {
    t.addAll({
      'owner': owner,
      'attempt': t['attempt'] + 1,
      'since': DateTime.now().millisecondsSinceEpoch,
      'nonce': token(9),
      'status': 'waiting',
    });
    for (final k in ['packet', 'predictions', 'issue', 'reading']) {
      t.remove(k);
    }
  }

  void apply(Json data, Json p) {
    final intent = p['intent'];
    if (p['button'] == null) {
      throw const FormatException('This is a read-only review.');
    }
    if (intent == 'recover') away.addAll((p['teams'] as List).cast<int>());
    if (intent == 'restore') {
      away.removeAll(p['teams']);
      data['flags'] = (flags..removeAll(p['teams'])).toList();
    }
    data['away'] = away.toList();
    final desks = (data['desks'] ??= <String, dynamic>{}) as Json;
    desks.removeWhere(
      (id, owner) => !away.contains(int.parse(id)) || away.contains(owner),
    );
    if (intent == 'recover') {
      // The teacher approves a particular work transfer. Pair the original
      // group with this recipient only, never grant access to its session.
      for (final Json m in p['moves']) {
        final id = m['id'];
        if (away.contains(id)) desks['$id'] = m['owner'];
      }
      data['reassigned'] = <int>{
        ...List<int>.from(data['reassigned'] ?? []),
        for (final m in p['moves']) m['id'] as int,
      }.toList();
      final cases = (data['alternatives'] ??= <dynamic>[]) as List;
      cases.add({
        'title': p['title'],
        'options': p['options'],
        'scenarios': p['scenarios'] ?? [],
        'strategy': p['strategy'],
        'tasks': [for (final m in p['moves']) m['id']],
      });
      if (cases.length > 8) cases.removeAt(0);
    }
    for (final Json move in p['moves']) {
      rotate(evidence.tasks[move['id'] - 1], move['owner']);
    }
    if (intent == 'checkpoint') {
      data['check'] = {
        'id': token(8),
        'area': p['area'],
        'replies': <String, dynamic>{},
        'missed': <String>[],
      };
    }
    if (intent == 'priority') data['prioritize'] = true;
    data['history'].add(
      '${p['intent'] == 'checkpoint' ? 'Director' : 'Teacher approved'} · ${p['title']}',
    );
    for (final String s in p['steps']) {
      data['history'].add(s);
    }
    final runs = (data['runs'] ??= <dynamic>[]) as List;
    if (runs.length >= 12) runs.removeAt(0);
    runs.add({
      'name': p['title'],
      if (intent == 'recover') ...{
        'preserved': evidence.accepted.length,
        'transfers': (p['moves'] as List).length,
        'approvedAt': DateTime.now().millisecondsSinceEpoch,
      },
      if (intent == 'recover')
        'reason': (p['steps'] as List).take(2).join('  •  '),
      'intent': intent,
      'tasks': [
        for (final m in p['moves']) m['id'],
        if (p['task'] != null) p['task'],
      ],
      if (intent == 'checkpoint') 'check': data['check']['id'],
    });
  }

  /// Launch one evidence-specific learning check when a vote is inconsistent.
  /// A manually selected question always takes precedence. Updating a vote
  /// clears a discrepancy without forcing students to restart the mission.
  void followVotes(Json data) {
    if (!evidence.ready || solo || votes.isEmpty) return;
    final conflict = clockErrors + moonErrors > 0;
    final old = data['check'] as Json?;
    if (old != null && old['auto'] != true) return;
    if (!conflict) {
      if (old != null && old['resolved'] != true) {
        old['resolved'] = true;
        data['history'].add('Director · Votes now agree with both clues.');
      }
      return;
    }
    // Keep an active check stable while its conflict exists. If the revised
    // vote fixes one clue but still contradicts the other, teach that clue next.
    if (old != null && old['resolved'] != true) {
      final onClock = old['area'] == 'clockCheck';
      if (onClock ? clockErrors > 0 : moonErrors > 0) return;
    }
    final area = clockErrors >= moonErrors
        ? 'clockCheck'
        : evidence.moon == true
        ? 'skyCheck'
        : 'stillCheck';
    final p = plan('checkpoint', [], 'auto');
    p['area'] = area;
    p['title'] = area == 'clockCheck' ? 'Timing conflict' : 'Survey conflict';
    final question = area == 'clockCheck' && evidence.seconds == 8
        ? 'Can a 5-second world match our 8-second reading with this same pendulum?'
        : questions[area]![0];
    p['steps'] = [question];
    apply(data, p);
    data['check']['auto'] = true;
    data['check']['question'] = question;
  }

  static const questions = <String, List<String>>{
    'clockCheck': [
      'Can an 8-second world match a 5-second reading with this same pendulum?',
      'Yes, use a heavier bob',
      'No, the timing must match',
      'Compare the 5 s and 8 s labels. Mass cannot account for that difference. Revisit your vote.',
    ],
    'skyCheck': [
      'One sector shows a moving moon. Can a clear sector cancel that detection?',
      'Yes, take the majority',
      'No, one trace is enough',
      'Evidence of a moon anywhere counts. To rule moons out, every sector must be clear. Review your vote.',
    ],
    'stillCheck': [
      'The gold point stayed in the same place in all three frames. Does that count as a moving moon?',
      'Yes, any light counts',
      'No, it must move',
      'Compare its position against the fixed stars. In this simulation a moon changes position between frames.',
    ],
    'gravity': [
      'Same length, twice the bob mass. What happens to the period?',
      'It doubles',
      'It stays the same',
      'The period depends on length and gravity. Bob mass cancels out.',
    ],
    'orbit': [
      'One empty sector out of three. Can we rule out every moon?',
      'No, survey the rest',
      'Yes, one is enough',
      'A moon could be moving in either of the other two sectors.',
    ],
    'reasoning': [
      'Two worlds share the same rounded time. Which test can separate them?',
      'Repeat the same clock',
      'Search for a moon',
      'Repeating the same rounded measurement leaves the same pair.',
    ],
  };
  static bool correct(String area, int index) =>
      index == (area == 'orbit' ? 0 : 1);
  static void respond(Json data, int role, String answer) {
    final c = data['check'] as Json?;
    final values = answer.split('.');
    if (c == null ||
        values.length != 2 ||
        c['id'] != values[0] ||
        !['0', '1'].contains(values[1])) {
      throw const FormatException('This question has changed.');
    }
    if (role < 0 || (role == 0 && data['solo'] != true)) {
      throw const FormatException('Only learners can answer.');
    }
    final key = '$role';
    if (c['replies'][key] == true) return;
    final ok = correct(c['area'], int.parse(values[1]));
    if (!ok && !c['missed'].contains(key)) c['missed'].add(key);
    c['replies'][key] = ok;
  }

  static Json? checkView(Json data, int role) {
    final c = data['check'] as Json?;
    if (c == null) return null;
    final answers = c['replies'] as Json;
    final own = answers['$role'];
    final q = questions[c['area']]!;
    return {
      'id': c['id'],
      'question': c['question'] ?? q[0],
      'auto': c['auto'] == true,
      'resolved': c['resolved'] == true,
      'options': q.sublist(1, 3),
      'own': own,
      if (own != null) 'hint': q[3],
      'responses': answers.length,
      'correct': answers.values.where((v) => v == true).length,
      'recovered': (c['missed'] as List)
          .where((i) => answers[i] == true)
          .length,
    };
  }

  List<Json> log(Json data) {
    final out = <Json>[];
    for (final Json run in (data['runs'] as List? ?? []).reversed.take(4)) {
      final ids = run['tasks'] as List;
      final open = pending.where((t) => ids.contains(t['id'])).toList();
      final c = checkView(data, 0);
      final text = run['check'] != null
          ? (c == null || run['check'] != c['id']
                ? 'Replaced by a new check'
                : c['resolved'] == true
                ? 'Resolved · votes match both clues'
                : c['responses'] == 0
                ? 'Waiting for responses'
                : '${c['correct']} / ${c['responses']} correct · ${c['recovered']} improved')
          : open.isEmpty
          ? ids.isEmpty
                ? 'Applied'
                : 'Verified · ${ids.length} / ${ids.length} received'
          : open.any((t) => t['status'] == 'review')
          ? 'Retry needed · capture failed'
          : 'Tracking ${open.length} of ${ids.length} assignments';
      out.add({
        'name': run['name'],
        'status': text,
        if (run['approvedAt'] != null) ...{
          'preserved': run['preserved'],
          'transfers': run['transfers'],
          'outstanding': open.length,
          if (open.isEmpty && ids.isNotEmpty)
            'elapsedMs': max(
              0,
              evidence.tasks
                      .where((t) => ids.contains(t['id']))
                      .map((t) => (t['verifiedAt'] ?? run['approvedAt']) as int)
                      .reduce(max) -
                  (run['approvedAt'] as int),
            ),
        },
        if (run['reason'] != null) 'reason': run['reason'],
      });
    }
    return out;
  }
}
