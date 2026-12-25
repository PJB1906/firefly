part of 'main.dart';

/// Local choices belong to a disposable teacher session. Every simulated
/// observation still goes through the room's ordinary revision and ticket checks.
class BlackoutRun {
  final lost = <int>{};
  final timer = Stopwatch();
  final preserved = <int>{};
  int? conflictTeam;
  bool started = false;
  bool get complete => started && !timer.isRunning;
  void observe(List<Json> tasks) {
    if (started && tasks.every((t) => t['status'] == 'accepted')) timer.stop();
  }

  Widget summary(Flight app) {
    final moved = app.tasks.where((t) => t['id'] != t['owner']).length;
    final kept = app.tasks
        .where((t) => preserved.contains(t['id']) && t['status'] == 'accepted')
        .length;
    return stack([
      tag(complete ? 'Recovery verified' : 'Recovery in progress', color: mint),
      small,
      actions([
        chip(Icons.shield_outlined, '$kept preserved', mint),
        chip(Icons.swap_horiz, '$moved reassigned', ice),
        chip(
          Icons.groups_outlined,
          '${Participation(app.room).lit.length} / 6 votes',
          gold,
        ),
        if (complete)
          chip(
            Icons.timer_outlined,
            '${(timer.elapsedMilliseconds / 1000).toStringAsFixed(1)} s elapsed',
            mint,
          ),
      ]),
      small,
      copy(
        'Simulation · elapsed time includes teacher review and replacement readings.',
        size: 13,
      ),
    ]);
  }
}

class DecisionPanel extends StatelessWidget {
  final Flight app;
  const DecisionPanel(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = app.room;
    final history = (r['tracking'] as List? ?? []).cast<Json>();
    final advice = r['advice'] as Json;
    final open = app.tasks.where((t) => t['status'] != 'accepted').length;
    final away = (r['away'] as List).length;
    final review = app.tasks.any((t) => t['status'] == 'review');
    final next =
        r['intervention']?['title'] ??
        (review
            ? 'Check the disputed capture'
            : open == 0
            ? 'Compare team predictions'
            : 'Prioritize the next reading');
    final recent = history.firstOrNull;
    final proposed =
        app.drill?.lost
            .where(
              (id) =>
                  !(r['away'] as List).contains(id) &&
                  app.tasks[id - 1]['owner'] == id &&
                  app.tasks[id - 1]['status'] != 'accepted',
            )
            .length ??
        0;
    final resolved = r['check']?['resolved'] == true;
    return box(
      stack([
        actions([
          tag('Flight Director  /  Live'),
          chip(
            app.disconnected ? Icons.sync_problem : Icons.sensors,
            app.disconnected ? 'Reconnecting' : 'Revision ${r['rev']}',
            app.disconnected ? gold : mint,
          ),
        ]),
        small,
        copy(
          '${app.tasks.length - open} verified   ·   $open open   ·   $away unavailable',
          color: paper,
        ),
        if (proposed > 0 && app.drill?.started == true)
          copy('$proposed reported failures awaiting approval', color: gold),
        small,
        Semantics(
          liveRegion: true,
          child: copy(
            resolved
                ? 'Votes match both clues.'
                : advice['diagnosis'] ?? 'Checking coverage',
            color: ice,
          ),
        ),
        if (recent != null) ...[
          small,
          copy('${recent['name']}  ·  ${recent['status']}', color: mint),
        ],
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 10),
          title: copy('Decision log', color: paper),
          children: [
            stack([
              tag('Built-in watch  /  suggested next step'),
              small,
              copy(next, color: paper),
              small,
              copy(advice['prompt'] ?? 'Check the available evidence.'),
              for (final item in history) ...[
                const Divider(color: line, height: 22),
                copy('${item['name']}  ·  ${item['status']}', color: mint),
                if (item['reason'] != null) copy(item['reason'], size: 14),
                if (item['preserved'] != null)
                  copy(
                    "${item['preserved']} kept · ${item['transfers']} moved · ${item['outstanding']} pending",
                    size: 14,
                  ),
                if (item['elapsedMs'] != null)
                  copy(
                    "Approval to verification · ${(item['elapsedMs'] / 1000).toStringAsFixed(1)} s",
                    size: 14,
                  ),
              ],
              if (history.isEmpty)
                copy('Approved actions and automatic checks will appear here.'),
            ], align: CrossAxisAlignment.stretch),
          ],
        ),
      ], align: CrossAxisAlignment.stretch),
      border: ice.withValues(alpha: .32),
      pad: 16,
    );
  }
}

class BlackoutPanel extends StatefulWidget {
  final Flight app;
  const BlackoutPanel(this.app, {super.key});
  @override
  State<BlackoutPanel> createState() => _BlackoutPanelState();
}

class _BlackoutPanelState extends State<BlackoutPanel> {
  Flight get app => widget.app;
  BlackoutRun get run => app.drill!;
  bool planning = false, online = false;
  Json? proposal;
  String? warning;
  String get names => (run.lost.toList()..sort()).join(' and ');
  Future<void> report(Json t, {bool wrong = false}) async {
    final job = Packet.decode(t['ticket']);
    final raw = await app.dispatch(
      'report',
      Packet.report(job, wrong ? -1 : job['signal'], [0, 0, 0, 0]),
    );
    if (mounted) app._apply(raw);
  }

  Future<void> plan(String request) async {
    if (planning) return;
    setState(() {
      planning = true;
      warning = null;
      proposal = null;
    });
    try {
      final p = app._parse(
        await client.flight
            .command(
              app.code,
              app.room['key'],
              'consult',
              "${online ? 'free' : 'local'}:$request",
            )
            .timeout(const Duration(seconds: 23)),
      );
      if (mounted) setState(() => proposal = p);
    } on FormatException catch (e) {
      if (mounted) setState(() => warning = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => warning = 'Plan unavailable. Retry with the built-in director.',
        );
      }
    } finally {
      if (mounted) setState(() => planning = false);
    }
  }

  Future<void> begin() async {
    final chosen = run.lost.toSet();
    final before = app.tasks
        .where((t) => !chosen.contains(t['id']) && t['status'] == 'waiting')
        .toList();
    await app.protect(() async {
      // Keep one unselected task open so load balancing matters.
      if (before.length > 1) {
        await Future.wait(before.take(before.length - 1).map((t) => report(t)));
      }
      if (!mounted) return;
      run.preserved.addAll(
        app.tasks
            .where((t) => t['status'] == 'accepted')
            .map<int>((t) => t['id']),
      );
      run.started = true;
      run.timer.start();
    });
    if (mounted && run.started) {
      await plan('Teams $names lost their phones');
    }
  }

  Future<void> approve(Json p) async {
    await app.send(
      'approve',
      "${p['rev']}|${p['intent']}|${p['topic']}|${p['teams'].join(',')}|${approvalStamp(p)}",
    );
    if (mounted) setState(() => proposal = null);
  }

  @override
  Widget build(BuildContext context) {
    if (app.drill == null) return const SizedBox.shrink();
    final e = Evidence(app.tasks);
    final away = List<int>.from(app.room['away']);
    final open = app.tasks.where((t) => t['status'] != 'accepted').toList();
    final disputed = open.any((t) => t['status'] == 'review');
    final selected = run.lost;
    final blocked = selected
        .where(
          (id) =>
              !away.contains(id) &&
              open.any((t) => t['owner'] == id && t['id'] == id),
        )
        .toList();
    final active = open
        .where((t) => !away.contains(t['owner']) && t['status'] == 'waiting')
        .toList();
    final p = proposal;
    final stale = p != null && p['rev'] != app.room['rev'];
    final round = Participation(app.room);
    final controls = box(
      stack([
        actions([
          tag('Mission Blackout', color: gold),
          chip(Icons.science_outlined, 'Simulation', lilac),
        ]),
        gap,
        title(
          !run.started
              ? 'Cut two signals.'
              : run.complete
              ? 'All six reports verified'
              : 'Bring the class back',
          size: 29,
        ),
        small,
        copy(
          !run.started
              ? 'Choose any two teams. Three other readings will arrive before the outage.'
              : 'These are simulated devices in a live Serverpod room. You can scan real assignments below.',
        ),
        gap,
        LayoutBuilder(
          builder: (context, c) {
            final n = c.maxWidth < 330 ? 2 : 3;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in app.tasks)
                  SizedBox(
                    width: (c.maxWidth - (n - 1) * 8) / n,
                    child: team(t),
                  ),
              ],
            );
          },
        ),
        gap,
        if (!run.started) ...[
          copy(
            '${selected.length} / 2 selected · The clock starts after setup.',
            size: 14,
          ),
          small,
          action(
            'Start blackout',
            selected.length == 2 ? begin : null,
            wide: true,
            icon: Icons.bolt,
          ),
        ] else if (run.complete) ...[
          run.summary(app),
          small,
          if (round.missing.isNotEmpty)
            action(
              'Simulate remaining predictions',
              () => app.protect(() async {
                // Deliberately introduce one conflict for the vote check.
                final right = e.possible.single.index;
                final missing = round.missing;
                run.conflictTeam = missing.first;
                for (final i in missing) {
                  if (!mounted) return;
                  final value = i == missing.first ? (right + 1) % 4 : right;
                  app._apply(await app.dispatch('record', '$i.$value'));
                }
              }),
              wide: true,
            )
          else if (app.room['check']?['resolved'] == false)
            stack([
              if (run.conflictTeam != null)
                copy(
                  'The simulation gave Team ${run.conflictTeam} a conflicting vote. Compare the clues, then update their prediction.',
                  color: gold,
                ),
              small,
              action(
                'Review recorded votes',
                () => recordPrediction(context, app),
                wide: true,
              ),
            ])
          else
            copy(
              'Choose the class prediction below to reveal the planet.',
              color: mint,
            ),
        ] else ...[
          StreamBuilder<int>(
            stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
            builder: (context, s) {
              final v = run.timer.elapsed.inSeconds;
              return Semantics(
                label: 'Recovery time $v seconds',
                child: stack([
                  actions([
                    chip(Icons.timer_outlined, '$v s elapsed', gold),
                    copy(
                      '${run.preserved.length} protected · ${open.length} open',
                    ),
                  ]),
                  small,
                  LinearProgressIndicator(
                    value: (v / 60).clamp(0.0, 1.0),
                    color: v < 60 ? mint : gold,
                  ),
                  small,
                  copy(
                    '60-second challenge · work continues after the timer',
                    size: 13,
                  ),
                ]),
              );
            },
          ),
          if (!planning &&
              blocked.isEmpty &&
              !disputed &&
              active.isNotEmpty) ...[
            gap,
            action(
              'Simulate replacement readings',
              () => app.protect(() async {
                for (final t in active) {
                  if (mounted) {
                    await report(t);
                  }
                }
              }),
              icon: Icons.sensors,
              wide: true,
            ),
            small,
            actions([
              action(
                'Inject bad capture',
                () => app.protect(() => report(active.first, wrong: true)),
                secondary: true,
              ),
              action(
                'Assignment code',
                () => displayCode(
                  context,
                  'Team ${active.first['owner']} · ${active.first['kind']}',
                  active.first['ticket'],
                  'Scan in Offline lab, then return the reading.',
                ),
                secondary: true,
              ),
            ]),
          ],
        ],
      ], align: CrossAxisAlignment.stretch),
      border: gold.withValues(alpha: .45),
    );
    final director = stack([
      DecisionPanel(app),
      if (!run.complete) ...[
        small,
        box(
          stack([
            if (app.room['providers']?['router'] == true)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: copy('Use free OpenRouter', color: paper),
                subtitle: copy('Off uses the built-in planner.', size: 13),
                value: online,
                onChanged: planning
                    ? null
                    : (v) => setState(() {
                        online = v;
                        proposal = null;
                      }),
              ),
            if (warning != null) copy(warning!, color: gold),
            if (planning) ...[
              const LinearProgressIndicator(),
              small,
              copy('Checking team workload and coverage…'),
            ] else if (p != null && !stale) ...[
              tag(p['engine'], color: mint),
              small,
              title(p['title'], size: 23),
              if (p['fallback'] != null) copy(p['fallback'], color: gold),
              for (final line in p['steps'])
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: copy(line, color: paper),
                ),
              if (p['why'] != null) ...[small, copy(p['why'], size: 13)],
              gap,
              actions([
                if (p['button'] != null) action(p['button'], () => approve(p)),
                TextButton(
                  onPressed: () => setState(() => proposal = null),
                  child: const Text('Revise'),
                ),
              ]),
            ] else if (run.started) ...[
              if (stale)
                copy('Evidence changed. Request a fresh plan.', color: gold),
              actions([
                if (blocked.isNotEmpty)
                  action(
                    'Replan handoff',
                    () => plan(
                      "Teams ${blocked.join(' and ')} lost their phones",
                    ),
                  ),
                if (disputed)
                  action(
                    'Review bad capture',
                    () => plan('Retry failed trials'),
                  ),
                if (!disputed)
                  action(
                    'One minute left',
                    () => plan(
                      'One minute left, prioritize the next observation',
                    ),
                    secondary: true,
                  ),
                if (away.isNotEmpty)
                  action(
                    'Restore team ${away.first}',
                    () => plan('Restore team ${away.first}'),
                    secondary: true,
                  ),
              ]),
              small,
              copy(
                'Use Ask director for your own instruction or Hindi voice.',
                size: 14,
              ),
            ] else
              copy('After the outage, inspect the plan before approving it.'),
          ], align: CrossAxisAlignment.stretch),
          pad: 16,
        ),
      ],
    ], align: CrossAxisAlignment.stretch);
    return Split(controls, director);
  }

  Widget team(Json t) {
    final id = t['id'] as int;
    final off = run.lost.contains(id);
    final done = t['status'] == 'accepted';
    final moved = t['owner'] != id;
    final isolated =
        off &&
        (!run.started ||
            (app.room['away'] as List).contains(id) ||
            (!moved && !done));
    final color = done
        ? mint
        : isolated
        ? gold
        : ice;
    final label = done
        ? 'Verified'
        : moved
        ? '→ Team ${t['owner']}'
        : isolated
        ? 'Offline'
        : t['kind'] == 'gravity'
        ? 'Gravity'
        : 'Orbit';
    return Semantics(
      selected: off,
      button: !run.started,
      label: 'Team $id, $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: run.started
              ? null
              : () => setState(() {
                  if (off) {
                    run.lost.remove(id);
                  } else if (run.lost.length < 2) {
                    run.lost.add(id);
                  } else {
                    notice('Deselect a team to change your pair.');
                  }
                }),
          child: AnimatedContainer(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 260,
            ),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
            decoration: BoxDecoration(
              border: Border.all(
                color: color.withValues(alpha: off ? .8 : .27),
              ),
              borderRadius: BorderRadius.circular(15),
              color: color.withValues(alpha: off ? .13 : .05),
            ),
            child: Column(
              children: [
                Icon(
                  done
                      ? Icons.check_circle_outline
                      : isolated
                      ? Icons.signal_wifi_off
                      : Icons.auto_awesome,
                  color: color,
                  size: 21,
                ),
                small,
                copy('Team $id', color: paper),
                copy(label, color: color, size: 13),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
