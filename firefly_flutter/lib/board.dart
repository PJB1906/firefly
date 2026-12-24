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
    final message = actionName == 'repeat'
        ? 'Start another attempt for team ${task['owner']}? The current reading will be replaced.'
        : Director(Evidence(app.tasks)).plan(
            lost: id,
            exclude: List<int>.from(room['away'] ?? []),
          )['message'];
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
    if (ok == true) await app.send(actionName, '$id.${task['attempt']}');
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
        color: const Color(0xff101d35),
      ),
    );
  }

  Widget decision(Evidence e) {
    final vote = room['votes']['${app.role}'];
    return KeyedSubtree(
      key: _prediction,
      child: box(
        stack([
          tag('Your prediction', color: gold),
          small,
          title('Where did we land?', size: 27),
          small,
          copy(
            app.role == 0
                ? 'Choose a planet to lock your claim.'
                : 'Cast your team vote before the teacher reveals the planet.',
          ),
          PlanetRow(
            choice: guess ?? vote,
            pick: (i) => setState(() => guess = i),
            clues: false,
          ),
          if (app.role == 0)
            action(
              'Reveal planet',
              guess == null ? null : () => app.send('reveal', guess!),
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
    final counts = List.filled(4, 0);
    for (final n in room['votes'].values) {
      counts[n]++;
    }
    return Scene(
      app,
      stack([
        actions([
          title(
            app.solo
                ? 'Mission log'
                : host
                ? 'Mission control'
                : spectator
                ? 'Class observatory'
                : 'Team ${app.role}',
            size: 34,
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
            action('Scan result', receive, icon: Icons.qr_code_scanner),
            action('Project', project, secondary: true, icon: Icons.cast),
          ],
        ]),
        if (!app.solo) ...[
          small,
          copy(
            '${room['students']} students · ${room['teams']} teams · ${room['goal']}',
          ),
        ],
        if ((room['away'] as List? ?? []).isNotEmpty) ...[
          small,
          copy(
            'Unavailable teams · ${(room['away'] as List).join(', ')}',
            color: gold,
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
        if ((room['tracking'] as List? ?? []).isNotEmpty) ...[
          gap,
          box(
            actions([
              chip(
                Icons.track_changes_rounded,
                room['tracking'][0]['name'],
                ice,
              ),
              copy(room['tracking'][0]['status'], color: mint),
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
                Constellation(app.tasks),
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
                if (!app.solo) ...[
                  const Divider(color: line),
                  small,
                  copy('Team votes · ${room['votes'].length}', size: 13),
                  actions([
                    for (final w in worlds)
                      copy(
                        '${w.label} ${counts[w.index]}',
                        size: 13,
                        color: paper,
                      ),
                  ]),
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
    final correct = (room['answers'] as Json).values
        .where((n) => n == other.index)
        .length;
    final colour = worldColors[w.index];
    final size = math.min(MediaQuery.sizeOf(context).width * .75, 440.0);
    if (!skipped && !MediaQuery.disableAnimationsOf(context)) {
      return Landfall(w, () {
        if (mounted) setState(() => skipped = true);
      });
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
                'Exit answers · $correct correct of ${room['answers'].length} received',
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
            actions([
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
