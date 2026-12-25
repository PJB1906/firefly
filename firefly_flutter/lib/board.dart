part of 'main.dart';

class Board extends StatefulWidget {
  final Flight app;
  const Board(this.app, {super.key});
  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> {
  Flight get app => widget.app;
  Json get room => app.room;
  int? guess;
  final _network = GlobalKey(), _plan = GlobalKey(), _insights = GlobalKey();
  Widget jump(String label, GlobalKey key) => TextButton(
    onPressed: () {
      final c = key.currentContext;
      if (c != null) QuestionAnchor.reveal(c);
    },
    child: Text(label),
  );
  final _prediction = GlobalKey();
  Future<void> receive() async {
    final data = await readCode(
      context,
      'Collect observation',
      resultRoom: app.code,
    );
    if (!mounted) return;
    if (data != null) await app.collect(data);
  }

  void project() {
    final origin = kIsWeb
        ? Uri.base.origin
        : 'https://firefly-lab.serverpod.space';
    displayCode(
      context,
      'Projector view',
      '$origin/?view=${app.code}.${room['viewer']}',
      'Open this read-only link on a connected display.',
    );
  }

  Future<void> change(Json task, String actionName) async {
    final id = task['id'];
    final route = Director(Evidence(app.tasks)).plan(
      lost: id,
      exclude: [
        ...List<int>.from(room['away'] ?? []),
        ...app.quiet,
        ...List<int>.from(room['flags'] ?? []),
        room['support'] ?? 0,
      ],
    );
    final message = actionName == 'repeat'
        ? 'Start another attempt for team ${task['owner']}? The current reading will be replaced.'
        : route['message'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: title('Flight director', size: 24),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (ok == true && (actionName != 'reassign' || route['owner'] != null)) {
      await app.send(
        actionName,
        "$id.${task['attempt']}${actionName == 'reassign' ? ".${route['owner']}" : ""}",
      );
    }
  }

  Widget taskCard(Json task) {
    final done = task['status'] == 'accepted',
        review = task['status'] == 'review';
    final gravity = task['kind'] == 'gravity', id = task['id'];
    final color = done
        ? mint
        : review
        ? gold
        : gravity
        ? ice
        : lilac;
    final team = task['owner'];
    final name = gravity ? 'Gravity' : 'Orbit · ${id ~/ 2}';
    final priority = room['priority'] == id;
    final state = done
        ? gravity
              ? '${task['reading']} s'
              : task['reading'] == 1
              ? 'Moon detected'
              : 'Clear'
        : review
        ? 'Repeat needed'
        : room['joined'].contains('$team')
        ? 'Connected'
        : 'Waiting';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: box(
        Row(
          children: [
            Icon(
              done
                  ? Icons.task_alt
                  : review
                  ? Icons.error_outline
                  : gravity
                  ? Icons.av_timer_rounded
                  : Icons.radar_rounded,
              color: color,
              size: 25,
            ),
            space,
            Expanded(
              child: stack([
                Text('Team $team · $name', style: face(15, weight: 680)),
                copy(
                  priority ? 'Next up · $state' : state,
                  size: 13,
                  color: priority ? gold : color,
                ),
              ]),
            ),
            if (app.role == 0) ...[
              if (!done && !review)
                IconButton(
                  onPressed: () => displayCode(
                    context,
                    'Team $team · $name',
                    task['ticket'],
                    'Scan with Offline lab. Keep this code with team $team.',
                  ),
                  tooltip: 'Assignment QR',
                  icon: const Icon(Icons.qr_code_2_rounded),
                ),
              if (review)
                TextButton(
                  onPressed: () => change(task, 'repeat'),
                  child: const Text('Retry'),
                ),
              PopupMenuButton<String>(
                tooltip: 'Task options',
                onSelected: (value) => change(task, value),
                itemBuilder: (_) => [
                  if (!done)
                    const PopupMenuItem(
                      value: 'reassign',
                      child: Text('Reassign task'),
                    ),
                  const PopupMenuItem(
                    value: 'repeat',
                    child: Text('Repeat trial'),
                  ),
                ],
              ),
            ] else if (app.role == team && !done && !review)
              TextButton(
                onPressed: () => app.openLab(task),
                child: const Text('Open lab'),
              ),
          ],
        ),
        pad: 12,
        border: priority ? gold : line,
        color: const Color(0xff0a292d),
      ),
    );
  }

  Future<void> reveal() async {
    final round = Participation(room);
    final rev = room['rev'];
    final waiting = !round.ready;
    final missing = !app.solo && (waiting || pendingProof(room) > 0);
    if (missing) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: title(
            waiting
                ? 'Reveal before everyone votes?'
                : 'Skip remaining checks?',
            size: 23,
          ),
          content: Text(
            waiting
                ? 'Still waiting for teams ${round.missing.join(', ')}. You can record their predictions or continue without them.'
                : '${pendingProof(room)} comparisons still open. The report will mark them unfinished.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Keep collecting'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Reveal early'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    await app.send('reveal', missing ? '$guess|$rev' : guess!);
  }

  Widget decision(Evidence e) {
    final round = Participation(room);
    final vote = room['votes']['${app.role}'];
    return KeyedSubtree(
      key: _prediction,
      child: box(
        stack([
          if (!app.solo) ...[
            FinalConstellation(round),
            if (app.role == 0 &&
                (round.lit.length < round.size ||
                    (room['offlineVotes'] as List? ?? []).isNotEmpty))
              TextButton.icon(
                icon: const Icon(Icons.edit_note),
                onPressed: () => recordPrediction(context, app),
                label: const Text('Record offline vote'),
              ),
            const Divider(color: line),
            small,
          ],
          tag(
            app.role == 0 && !app.solo ? 'Class prediction' : 'Your prediction',
            color: gold,
          ),
          small,
          title('Where did we land?', size: 27),
          small,
          copy(
            app.role == 0
                ? 'Choose a planet to lock your claim.'
                : 'Vote privately to light your star. Discuss the clues and change your mind anytime before reveal.',
          ),
          PlanetRow(
            choice: guess ?? vote,
            pick: (i) => setState(() => guess = i),
            clues: false,
          ),
          if (app.role == 0)
            action(
              !app.solo && !round.ready
                  ? 'Review early reveal'
                  : 'Reveal planet',
              guess == null ? null : reveal,
              icon: Icons.auto_awesome_rounded,
              wide: true,
            )
          else
            action(
              vote == null ? 'Send vote' : 'Update vote',
              guess == null ? null : () => app.send('vote', guess!),
              wide: true,
            ),
          if (vote != null) ...[
            small,
            copy('Vote received · ${worlds[vote].label}', color: mint),
          ],
        ]),
      ),
    );
  }

  Widget soloSteps(Evidence e) {
    final pending = app.tasks
        .where((t) => t['status'] != 'accepted')
        .firstOrNull;
    if (pending == null) return decision(e);
    final retry = pending['status'] == 'review';
    final orbit = pending['kind'] == 'orbit';
    return box(
      stack([
        tag(retry ? 'Flight director' : 'Next instrument', color: gold),
        gap,
        title(
          retry
              ? 'One more check'
              : orbit
              ? 'Look for a moon'
              : 'Test gravity',
          size: 30,
        ),
        gap,
        copy(
          retry
              ? room['advice']['message']
              : orbit
              ? 'The clock alone leaves two possible worlds. Capture three frames of the sky to separate them.'
              : 'Release the pendulum and send your reading.',
        ),
        gap,
        action(
          retry
              ? 'Repeat trial'
              : orbit
              ? 'Open orbit lab'
              : 'Open gravity lab',
          () async {
            if (retry) {
              await app.send(
                'repeat',
                '${pending['id']}.${pending['attempt']}',
              );
            }
            final updated = app.tasks[pending['id'] - 1];
            if (updated['status'] == 'waiting') app.openLab(updated);
          },
          icon: Icons.arrow_forward_rounded,
          wide: true,
        ),
      ]),
      pad: 24,
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = Evidence(app.tasks);
    final host = app.role == 0, spectator = app.role == -1;
    final visible =
        app.tasks
            .where(
              (t) => host || spectator || t['owner'] == app.role,
            )
            .toList()
          ..sort((a, b) {
            int rank(Json t) => room['priority'] == t['id'] ? -1 : t['id'];
            return rank(a).compareTo(rank(b));
          });
    final feedback = e.ready
        ? 'Evidence complete'
        : '${e.possible.length} possible worlds';
    final wideNav =
        host &&
        !app.solo &&
        MediaQuery.sizeOf(context).width >= 980 &&
        MediaQuery.textScalerOf(context).scale(14) < 18;
    final navigation = actions([
      jump(app.tr('Classroom', 'कक्षा'), _network),
      jump(app.tr('Director', 'निर्देशक'), _plan),
      jump(app.tr('Insights', 'विश्लेषण'), _insights),
    ]);
    return Scene(
      app,
      stack([
        expeditionTag(
          room['water'] != null ? 'The Last Drop' : 'Mystery Planet',
        ),
        small,
        actions([
          title(
            app.solo
                ? 'Mission log'
                : host
                ? 'Mission control'
                : spectator
                ? 'Class observatory'
                : 'Team ${app.role}',
            size: MediaQuery.sizeOf(context).width < 620 ? 34 : 46,
          ),
          if (host)
            action(
              'Ask director',
              () => showDirector(context, app),
              icon: Icons.auto_awesome,
              secondary: true,
            ),
          if (!app.solo)
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: app.code));
                notice('Room code copied');
              },
              icon: const Icon(Icons.copy, size: 19),
              label: Text(
                app.code,
                style: face(20, color: gold, weight: 750, tracking: 2),
              ),
            ),
          if (!app.solo && host) ...[
            action(
              'Invite by QR',
              () => displayCode(
                context,
                'Join a team',
                'https://firefly-lab.serverpod.space/?join=${app.code}',
                'Scan with a phone camera. Pick an available team.',
              ),
              icon: Icons.qr_code,
              secondary: true,
            ),
            action(
              'Scan result',
              receive,
              icon: Icons.qr_code_scanner,
              secondary: true,
            ),
            action('Project', project, secondary: true, icon: Icons.cast),
            endButton(context, app),
          ],
        ]),
        if (host &&
            !app.solo &&
            (app.disconnected || app.queue.isNotEmpty)) ...[
          small,
          FieldDesk(app),
        ],
        if (!app.solo) ...[
          small,
          copy(
            '${room['students']} students · ${room['teams']} teams · ${room['goal']}',
          ),
        ],
        if ((room['away'] as List? ?? []).isNotEmpty) ...[
          small,
          copy(
            'Phones unavailable · teams still vote · ${(room['away'] as List).join(', ')}',
            color: gold,
          ),
        ],
        if (!app.solo && app.drill == null) ...[
          small,
          if (room['arena'] == true && !host && !spectator) ...[
            box(
              stack([
                tag(app.tr('Judge controls', 'जज नियंत्रण'), color: gold),
                copy(
                  app.tr(
                    'Only your simulated signal changes. The phone stays connected.',
                    'सिर्फ़ ऐप का सिग्नल बदलेगा। फ़ोन जुड़ा रहेगा।',
                  ),
                  size: 13,
                ),
                if (!room['away'].contains(app.role))
                  action(
                    room['myFlag'] == true
                        ? app.tr('Restore my signal', 'सिग्नल वापस लाएँ')
                        : app.tr('Drop my signal', 'सिग्नल रोकें'),
                    () => app.send('challengeSignal', room['rev']),
                    icon: Icons.cell_tower,
                  )
                else
                  copy('Your lab was transferred. You still have a vote.'),
              ]),
            ),
          ],
          if (host) ...[
            if (!wideNav) navigation,
            KeyedSubtree(
              key: _network,
              child: Pilot(app, key: ValueKey(app.code)),
            ),
          ],
          if (!spectator && (host || room['case'] != null)) Investigation(app),
          if (host || spectator)
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Theatre()),
              ),
              icon: const Icon(Icons.fullscreen, size: 17),
              label: const Text('Mission theatre'),
            ),
          if (!spectator) ...[
            if (host || Evidence(app.tasks).ready) ...[
              small,
              Objective(room, app.role, app.send, hindi: app.hindi),
            ],
            small,
            CrewLab(app),
            if (e.ready && e.accepted.length == app.tasks.length) ...[
              small,
              Fieldwork(app),
            ],
          ],
          if (host) ...[
            small,
            KeyedSubtree(key: _insights, child: timeline(app)),
          ],
        ],
        if (host && !app.solo) ...[
          gap,
          if (app.drill != null)
            BlackoutPanel(app)
          else ...[
            KeyedSubtree(key: _plan, child: DecisionPanel(app)),
          ],
        ],
        if (!host && !app.solo) ...[gap, Galaxy(app)],
        if (host && app.drill == null && room['intervention'] != null) ...[
          gap,
          QuestionAnchor(
            key: ValueKey('watch-${room['rev']}'),
            active: true,
            child: Intervention(app, room['intervention']),
          ),
        ],
        if (room['check'] case final Json check) ...[
          gap,
          QuestionAnchor(
            key: ValueKey(check['id']),
            active: check['resolved'] != true && check['own'] != true,
            child: Checkpoint(app),
          ),
          if (app.role > 0 &&
              e.ready &&
              check['own'] == true &&
              check['resolved'] != true)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  final target = _prediction.currentContext;
                  if (target != null) QuestionAnchor.reveal(target);
                },
                icon: const Icon(Icons.arrow_downward_rounded),
                label: const Text('Review prediction'),
              ),
            ),
        ],
        if (!host && (room['tracking'] as List? ?? []).isNotEmpty) ...[
          gap,
          box(
            actions([
              chip(
                Icons.track_changes_rounded,
                room['tracking'][0]['name'],
                ice,
              ),
              copy(room['tracking'][0]['status'], color: mint),
              if (room['tracking'][0]['reason'] != null)
                copy(
                  'Teacher approved · ${room['tracking'][0]['reason']}',
                  size: 13,
                ),
            ]),
            pad: 14,
            border: const Color(0x5561dbda),
          ),
        ],
        gap,
        Split(
          stack([
            box(
              stack([
                tag(
                  app.solo
                      ? 'Solo mission'
                      : '${e.accepted.length} / ${app.tasks.length} reports',
                  color: gold,
                ),
                small,
                title(feedback, size: 29),
                if (!e.ready || app.solo)
                  Constellation(app.tasks)
                else ...[
                  small,
                  if (spectator)
                    FinalConstellation(Participation(room))
                  else
                    chip(Icons.science_outlined, 'Evidence sufficient', mint),
                  gap,
                ],
                actions([
                  chip(Icons.av_timer, e.clockLabel, ice),
                  chip(Icons.radar, e.orbitLabel, lilac),
                ]),
                gap,
                if (e.ready) ...[
                  copy('Compare both clues before you commit.', size: 14),
                  const PlanetRow(),
                ] else
                  PlanetRow(evidence: e),
                if (e.ready && !app.solo) ...[
                  const Divider(color: line),
                  small,
                  copy(
                    'Team votes · ${Participation(room).lit.length}',
                    size: 14,
                  ),
                  if (room['check']?['resolved'] == false)
                    copy(
                      'Compare your prediction with the director’s question.',
                      color: gold,
                    ),
                ],
              ]),
            ),
            if (!app.solo) ...[
              gap,
              box(
                stack([
                  tag('Flight director', color: gold),
                  small,
                  if (room['advice']['diagnosis'] != null) ...[
                    copy(room['advice']['diagnosis']),
                    small,
                  ],
                  copy(room['advice']['message'], color: paper),
                  if (host && room['advice']['prompt'] != null) ...[
                    gap,
                    tag(room['advice']['focus']),
                    small,
                    copy(room['advice']['prompt']),
                  ],
                  if (host)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: copy('Mission activity'),
                      children: [
                        for (final event
                            in (room['history'] as List).reversed.take(10))
                          Align(
                            alignment: Alignment.centerLeft,
                            child: copy(event, size: 13),
                          ),
                      ],
                    ),
                ]),
              ),
            ],
          ], align: CrossAxisAlignment.stretch),
          app.solo
              ? soloSteps(e)
              : stack([
                  if (e.ready && !spectator) ...[decision(e), gap],
                  if (!host && !spectator && visible.isEmpty)
                    copy(
                      'Your task has been reassigned. Watch for new assignments.',
                    ),
                  for (final t in visible) taskCard(t),
                  if (host)
                    copy(
                      'Use the QR beside a team for an offline assignment. Online teams join with the room code.',
                      size: 13,
                    ),
                ], align: CrossAxisAlignment.stretch),
        ),
      ], align: CrossAxisAlignment.stretch),
      navigation: wideNav ? navigation : null,
      limit: 1270,
    );
  }
}

Widget chip(IconData icon, String text, Color color) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, color: color, size: 20),
    const SizedBox(width: 6),
    Flexible(child: copy(text, size: 14, color: color)),
  ],
);

class Discovery extends StatefulWidget {
  final Flight app;
  const Discovery(this.app, {super.key});
  @override
  State<Discovery> createState() => _DiscoveryState();
}

class _DiscoveryState extends State<Discovery> {
  bool skipped = false;
  @override
  Widget build(BuildContext context) {
    final app = widget.app, room = app.room;
    if (room['planet'] == null) return const SizedBox.shrink();
    final w = worlds[room['planet']];
    final guess = worlds[room['claim']];
    final answer = room['answers']['${app.role}'];
    final other = worlds.firstWhere(
      (p) => p.reading == w.reading && p.hasMoon != w.hasMoon,
    );
    final correct = room['exitCorrect'] ?? 0;
    final colour = worldColors[w.index];
    final size = math.min(MediaQuery.sizeOf(context).width * .75, 440.0);
    if (!skipped && !MediaQuery.disableAnimationsOf(context)) {
      return Landfall(w, () {
        if (mounted) setState(() => skipped = true);
      }, round: app.solo ? null : Participation(room));
    }
    return Scene(
      app,
      Split(
        stack([
          Globe(w, size, turn: true),
          tag(
            guess == w
                ? 'Correct · Landfall confirmed'
                : 'You predicted ${guess.label}',
            color: gold,
          ),
          small,
          title(w.label, size: 62),
          small,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Text(
              w.fact,
              style: face(16, color: muted),
              textAlign: TextAlign.center,
            ),
          ),
        ], align: CrossAxisAlignment.center),
        box(
          stack([
            if (!app.solo) ...[
              FinalConstellation(Participation(room), compact: true),
              if (room['early'] == true)
                copy('Teacher chose to reveal early.', color: gold),
              gap,
            ],
            if (app.drill case final BlackoutRun run) ...[
              run.summary(app),
              gap,
            ],
            tag('Mission debrief', color: colour),
            gap,
            title('How we know', size: 29),
            gap,
            chip(
              Icons.timer_outlined,
              '${w.reading} seconds · five swings',
              ice,
            ),
            small,
            copy(
              'The ideal pendulum takes ${w.duration.toStringAsFixed(2)} s at ${w.gravity} m/s². Our clock left ${w.label} and ${other.label}.',
            ),
            gap,
            chip(
              Icons.radar,
              w.hasMoon ? 'Moon detected' : 'Complete scan · no moons',
              lilac,
            ),
            small,
            copy(
              '${w.label} has ${w.moons == 1 ? 'one natural satellite' : '${w.moons} natural satellites'}. That rules out ${other.label}.',
            ),
            gap,
            if (app.role != -1) ...[
              const Divider(color: line),
              gap,
              tag('Exit question', color: gold),
              small,
              copy(
                'Same timing, but ${w.hasMoon ? 'no moons' : 'a moon'} this time. Where are you?',
                color: paper,
              ),
              PlanetRow(
                choice: answer,
                clues: false,
                pick: (i) => app.send('exit', i),
              ),
              if (answer != null)
                copy(
                  answer == other.index
                      ? 'Exactly. Only the moon clue changed.'
                      : 'Check the clock and moon clue again.',
                  color: answer == other.index ? mint : gold,
                ),
            ],
            if (!app.solo && app.role <= 0) ...[
              small,
              copy(
                'Exit answers · $correct correct out of ${room['exitCount']} team replies',
              ),
              if (app.role == 0 && room['firstSeconds'] != null)
                copy(
                  'First reading after ${room['firstSeconds']} s · ${app.tasks.where((t) => t['status'] == 'accepted').length} accepted reports · ${room['offlineVotes'].length} offline votes',
                ),
              if (app.role == 0)
                TextButton.icon(
                  onPressed: () => displayCode(
                    context,
                    'Class summary',
                    Packet.pack('S', [app.code, w.index]),
                    'Scan with Offline lab.',
                  ),
                  icon: const Icon(Icons.qr_code),
                  label: const Text('Share summary'),
                ),
            ],
            gap,
            if (!app.solo && app.role == 0) ...[
              Impact(room),
              gap,
              timeline(app),
            ],
            actions([
              if (!app.solo && app.role == 0) ...[
                endButton(context, app),
              ],
              if (app.solo)
                action('Play again', () => app.launch(), icon: Icons.replay),
              action(
                'Home',
                app.back,
                secondary: true,
                icon: Icons.home_outlined,
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
