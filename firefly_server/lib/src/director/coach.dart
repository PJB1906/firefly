import 'package:firefly_core/firefly_core.dart';

/// Created from the public evidence only. No access to Mission.target, packet
/// signals, bearer tokens or participant names. Plans are always recomputed
/// against the locked revision before any write.
class Coach {
  final Evidence evidence;
  final bool solo;
  final Set<int> away;
  final Set<int> joined;
  final FocusArea focus;
  final List<int> votes;
  Coach(Json data)
    : evidence = Evidence(data['tasks']),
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
  // Normalize ordinals only next to a team noun. A second observation,
  // for example, must never mark the second team's phone as missing.
  static const _ordinals = [
    'first|पहल[ाीे]',
    'second|दूसर[ाीे]',
    'third|तीसर[ाीे]',
    'fourth|चौथ[ाीे]',
    'fifth|पा[ँं]?चव[ाीे]',
    'sixth|छठ[ाीे]',
    'seventh|सातव[ाीे]',
    'eighth|आठव[ाीे]',
    'ninth|नौव[ाीे]',
    'tenth|दसव[ाीे]',
  ];
  static const _unit = r'(?:team|group|टीम|ग्रुप|समूह)';
  static const _start = r'(^|[\s,;:!?।(])';
  static const _end = r'(?=$|[\s,.!?;:।)])';
  static final _ordinalWords = _ordinals.map((o) => '($o)').join('|');
  static final _ordinalTeam = RegExp(
    '$_start(?:$_ordinalWords)\\s+$_unit$_end',
    caseSensitive: false,
  );
  static final _spokenTwo = RegExp(
    '$_start$_unit\\s+(?:टू|टु)$_end',
    caseSensitive: false,
  );

  static String normalizeTeams(String input) {
    return input
        .replaceAllMapped(_ordinalTeam, (match) {
          for (var i = 0; i < _ordinals.length; i++) {
            if (match[i + 2] != null) return '${match[1]}Team ${i + 1}';
          }
          return match[0]!;
        })
        .replaceAllMapped(_spokenTwo, (m) => '${m[1]}Team 2');
  }

  static List<int> numbers(String text) {
    const names = [
      'zero',
      'one',
      'two',
      'three',
      'four',
      'five',
      'six',
      'seven',
      'eight',
      'nine',
      'ten',
    ];
    const hindi = [
      'शून्य',
      'एक',
      'दो',
      'तीन',
      'चार',
      'पाँच',
      'छह',
      'सात',
      'आठ',
      'नौ',
      'दस',
    ];
    final normalized = normalizeTeams(text)
        .toLowerCase()
        .replaceAllMapped(
          RegExp('[०-९]'),
          (m) => (m[0]!.codeUnitAt(0) - 0x966).toString(),
        )
        .replaceAllMapped(RegExp(r'[a-z]+|[\u0900-\u0963\u0970-\u097f]+'), (m) {
          final word = m[0]!;
          if (names.contains(word)) return names.indexOf(word).toString();
          if (hindi.contains(word)) return hindi.indexOf(word).toString();
          return word;
        });
    return RegExp(r'\d+')
        .allMatches(normalized)
        .map((m) => int.tryParse(m[0]!) ?? -1)
        .toSet()
        .toList();
  }

  Json interpret(String input) {
    final s = input.toLowerCase();
    final ids = numbers(s);
    bool has(String pattern) => RegExp(pattern).hasMatch(s);
    final kind = has(r'back online|return|restor|फिर से जुड़|वापस')
        ? 'restore'
        : has(
            r'lost|offline|died|dead|broken|phone failed|device failed|missing phone|battery|recover|reassign|disconnect|unavailable|down|बंद|खराब|ऑफलाइन|बैटरी',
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
          'OpenRouter proposal · expected a question',
        );
      }
      final subject = request['topic'];
      if (subject == 'orbit' || subject == 'gravity') topic = subject;
    }
    if (['recover', 'restore'].contains(request['intent']) &&
        (intent != request['intent'] ||
            !(request['teams'] as List).every(teams.contains))) {
      throw const FormatException(
        'OpenRouter proposal · incomplete device request',
      );
    }
    return plan(intent, teams, topic);
  }

  Json plan(String intent, List<int> teams, String topic) {
    if (!intents.contains(intent) ||
        !['auto', 'gravity', 'orbit', 'reasoning'].contains(topic) ||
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
      final excluded = {...away, ...ids};
      final available = [
        for (int i = 1; i <= size; i++)
          if (!excluded.contains(i)) i,
      ];
      if (available.isEmpty) {
        throw const FormatException('At least one team must remain available.');
      }
      if (ids.every(away.contains)) {
        throw const FormatException('Those devices have already been covered.');
      }
      final load = {
        for (final i in available)
          i: pending.where((t) => t['owner'] == i).length,
      };
      for (final task in pending.where((t) => ids.contains(t['owner']))) {
        int score(int i) =>
            load[i]! * 4 +
            (joined.contains(i) ? 0 : 2) +
            (i.isOdd == (task['kind'] == 'gravity') ? 0 : 1);
        available.sort(
          (a, b) => score(a) == score(b)
              ? a.compareTo(b)
              : score(a).compareTo(score(b)),
        );
        final owner = available.first;
        final jobs = load[owner]!;
        final status = joined.contains(owner)
            ? 'joined'
            : 'needs an offline QR';
        final fit = owner.isOdd == (task['kind'] == 'gravity')
            ? ' · same instrument'
            : '';
        steps.add('Team $owner · $status · $jobs open before transfer$fit');
        load[owner] = jobs + 1;
        moves.add({'id': task['id'], 'owner': owner});
        steps.add('${lab(task)}   ·   Team ${task['owner']} → $owner');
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
          !away.contains(t['owner']) &&
          now - (t['since'] ?? now) >= 60000;
    }).toList();
    if (candidates.isEmpty || size - away.length < 2) return null;
    candidates.sort((a, b) => (a['since'] as int).compareTo(b['since']));
    final t = candidates.first;
    final owner = t['owner'] as int;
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
    if (intent == 'restore') away.removeAll(p['teams']);
    data['away'] = away.toList();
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
        if (run['reason'] != null) 'reason': run['reason'],
      });
    }
    return out;
  }
}
