part of 'main.dart';

/// A real short-lived classroom. Host and learner views only advance from
/// their own authenticated streams. This never overwrites a saved lesson.
class Showcase extends StatefulWidget {
  final Flight app;
  const Showcase(this.app, {super.key});
  @override
  State<Showcase> createState() => _ShowcaseState();
}

class _ShowcaseState extends State<Showcase>
    with SingleTickerProviderStateMixin {
  late final pendulum = AnimationController(vsync: this);
  final links = <int, CommandLink>{};
  final watches = <StreamSubscription<String>>[];
  final screens = <int, Json>{};
  final sent = Stopwatch();
  final approvalKey = GlobalKey();
  Timer? presence;
  Future<void> keepAlive() async {
    // Both students share this screen. Keep both leases alive while a judge reads.
    if (!mounted || exiting || failed) return;
    try {
      await Future.wait([
        for (final role in [1, 2])
          client.flight
              .command(host['code'], screens[role]!['key'], 'pulse', '')
              .timeout(const Duration(seconds: 5)),
      ]);
    } catch (_) {
      // The next heartbeat can recover. The server still checks eligibility.
    }
  }

  bool busy = false, failed = false, finished = false, exiting = false;
  int frame = 0;
  bool injected = false;
  int? measured;
  int team = 1;
  bool requested = false;
  Json? proposal;
  String? error;
  Json get host => screens[0]!;
  Json parse(String s) => widget.app._parse(s);
  @override
  void initState() {
    super.initState();
    unawaited(start());
  }

  Future<void> start() async {
    try {
      final launch = parse(
        await client.flight.launch(
          2,
          10,
          -1,
          false,
          'Compare timing with motion',
        ),
      );
      if (!mounted) {
        unawaited(remove(launch));
        return;
      }
      screens[0] = launch;
      final teams = await Future.wait([
        for (int i = 1; i <= 2; i++)
          client.flight.join(launch['code'], i, token()),
      ]);
      if (!mounted) return;
      screens[1] = parse(teams[0]);
      screens[2] = parse(teams[1]);
      for (final role in [0, 1, 2]) {
        final screen = screens[role]!;
        links[role] = CommandLink(client, screen['code'], screen['key']);
        watches.add(
          client.flight
              .watch(screen['code'], screen['key'], screen['rev'])
              .listen(
                (s) {
                  if (!mounted || exiting) return;
                  try {
                    final next = parse(s);
                    if (next['rev'] < screens[role]!['rev']) return;
                    if (role == 0 &&
                        sent.isRunning &&
                        next['rev'] > host['rev']) {
                      sent.stop();
                      measured = sent.elapsedMilliseconds;
                    }
                    setState(() => screens[role] = next);
                  } catch (_) {
                    disconnect();
                  }
                },
                onError: (_) => disconnect(),
                onDone: disconnect,
              ),
        );
      }
      presence = Timer.periodic(
        const Duration(seconds: 6),
        (_) => unawaited(keepAlive()),
      );
      pendulum.duration = Duration(
        seconds: Packet.decode(screens[1]!['tasks'][0]['ticket'])['signal'],
      );
      setState(() {});
    } catch (_) {
      disconnect();
    }
  }

  void disconnect() {
    if (mounted && !exiting) setState(() => failed = true);
  }

  Future<void> remove(Json room) async {
    try {
      await client.flight.command(room['code'], room['key'], 'close', '');
    } catch (_) {
      /* Automatic expiry covers abrupt exits. */
    }
  }

  @override
  void dispose() {
    exiting = true;
    presence?.cancel();
    pendulum.dispose();
    for (final s in watches) {
      unawaited(s.cancel());
    }
    for (final l in links.values) {
      l.close();
    }
    if (screens[0] != null) unawaited(remove(host));
    super.dispose();
  }

  Future<void> run(int role, String act, Object arg) async {
    if (busy) return;
    if (act == 'reveal' &&
        (host['tasks'][1]['owner'] != 1 ||
            pendingProof(host) > 0 ||
            !Participation(host).ready)) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (act == 'consult') {
        proposal = parse(
          await client.flight.command(
            host['code'],
            host['key'],
            'consult',
            'local:Team 2 lost its phone',
          ),
        );
      } else {
        if (role > 0) {
          sent
            ..reset()
            ..start();
        }
        final ack = parse(
          await links[role]!
              .send(act, arg)
              .timeout(const Duration(seconds: 10)),
        );
        if (!mounted) return;
        if (sent.isRunning && host['rev'] >= ack['rev']) sent.stop();
        if (act == 'approve') {
          proposal = null;
          frame = 0;
        }
        if (act == 'repeat') {
          injected = true;
          frame = 0;
        }
        // Show the remote reaction, even if the acknowledgement came first.
        for (
          int i = 0;
          i < 120 &&
              mounted &&
              screens.values.any((v) => v['rev'] < ack['rev']);
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        if (mounted && screens.values.any((v) => v['rev'] < ack['rev'])) {
          disconnect();
        }
        if ((act == 'vote' || act == 'share') && mounted) {
          final round = Participation(host);
          if (round.missing.isNotEmpty) team = round.missing.first;
        }
      }
    } on FormatException catch (e) {
      error = e.message;
      proposal = null;
      sent.stop();
    } catch (_) {
      disconnect();
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (act == 'consult') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = approvalKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(
                ctx,
                alignment: .64,
                duration: const Duration(milliseconds: 320),
              );
            }
          });
        }
      }
    }
  }

  Future<void> choose(int i) async {
    final rev = host['rev'];
    if (pendingProof(host) > 0 || !Participation(host).ready) return;
    await run(0, 'reveal', '$i|$rev');
  }

  Widget teacher(Evidence e) {
    final r = Participation(host);
    final transfer = host['tasks'][1]['owner'] == 1;
    final retry = host['tasks'][1]['status'] == 'review';
    if (e.seconds != null && !transfer && !requested && !busy && !retry) {
      requested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !exiting) unawaited(run(0, 'consult', ''));
      });
    }
    return box(
      stack([
        actions([
          tag('01   /   Teacher', color: ice),
          chip(
            Icons.sensors_rounded,
            measured == null ? 'Server connected' : '${measured!} ms to board',
            mint,
          ),
        ]),
        gap,
        title(
          e.ready
              ? 'Evidence complete'
              : '${e.possible.length} possible worlds',
          size: 30,
        ),
        if (!e.ready && proposal != null)
          copy(
            'No team left behind · pass the working phone to Team 2 for its own vote.',
            color: mint,
          )
        else if (!e.ready)
          Constellation(List<Json>.from(host['tasks']))
        else ...[
          gap,
          FinalConstellation(r, compact: true),
          gap,
        ],
        actions([
          chip(Icons.av_timer_rounded, e.clockLabel, ice),
          chip(Icons.radar, e.orbitLabel, lilac),
        ]),
        if (!e.ready && proposal == null) PlanetRow(evidence: e),
        if (transfer) ...[
          small,
          copy(
            e.ready
                ? 'Handoff verified · original timer kept'
                : 'Approved · Team 1 now has the sky survey',
            color: mint,
          ),
        ],
        gap,
        if (e.ready) ...[
          if (host['check']?['resolved'] == false)
            copy(host['advice']['diagnosis'], color: gold),
          if (!r.ready)
            copy('Each team chooses a planet. Watch a new star light up here.')
          else ...[
            copy(host['objective'] ?? '', color: mint),
            copy(
              pendingProof(host) > 0
                  ? 'Choose each team on the student screen. Resolve any conflicting prediction and test one changed clue.'
                  : 'Both comparisons verified. Choose the class prediction.',
            ),
            small,
            if (pendingProof(host) == 0) ...[
              tag('Teacher   /   Reveal planet', color: gold),
              PlanetRow(clues: false, pick: choose),
            ] else ...[
              guidance(host, team),
              copy(
                'Finish both checks to unlock the planet.',
                size: 13,
                color: gold,
              ),
            ],
          ],
        ] else if (retry) ...[
          copy(
            'The sky report needs a second look. Check the gold point against the fixed stars.',
          ),
          small,
          action(
            'Retry sky survey',
            () => run(0, 'repeat', '2.${host['tasks'][1]['attempt']}'),
          ),
        ] else if (proposal != null) ...[
          KeyedSubtree(
            key: approvalKey,
            child: tag('Flight Director 5.0 · automatic review', color: gold),
          ),
          small,
          for (final String line in proposal!['steps'])
            copy(line, color: paper),
          small,
          actions([
            action(
              'Approve handoff',
              () => run(
                0,
                'approve',
                "${proposal!['rev']}|recover|auto|2|${approvalStamp(proposal!)}",
              ),
            ),
            TextButton(
              onPressed: () => setState(() => proposal = null),
              child: const Text('Pause'),
            ),
          ]),
        ] else if (e.seconds != null && !transfer) ...[
          copy('Team 2 is offline. Review a backup to unlock the survey.'),
          small,
          action(
            'Review recovery',
            () => run(0, 'consult', ''),
            secondary: true,
            icon: Icons.phonelink_erase,
          ),
        ] else
          copy(
            transfer
                ? 'Finish the missing observation on Team 1.'
                : 'Release the pendulum on the team screen. Watch this board narrow four worlds to two.',
          ),
      ]),
      border: ice.withValues(alpha: .4),
    );
  }

  Widget learner(Evidence e) {
    final role = e.ready
        ? team
        : e.seconds == null
        ? 1
        : host['tasks'][1]['owner'] as int;
    if (e.seconds != null && !e.ready && role == 2) {
      return box(
        stack([
          tag('02    /    Simulated interruption', color: coral),
          small,
          title('Team 2 lost its phone', size: 25),
          small,
          copy('Sky survey paused. The clock reading is safe.', size: 14),
          gap,
          Universes(host, proposal, {2}, compact: true),
        ]),
        border: coral.withValues(alpha: .6),
      );
    }
    final view = screens[role]!;
    final t = view['tasks'][e.seconds == null ? 0 : 1] as Json;
    final job = t['ticket'] == null ? null : Packet.decode(t['ticket']);
    final check = view['check'];
    final mission = (host['missions'] as List? ?? [])
        .cast<Json>()
        .where((m) => m['id'] == role)
        .firstOrNull;
    final voted = view['votes']['$role'] != null;
    final review = mission?['state'] == 'review';
    final all = Participation(host).ready;
    if (view['rev'] != host['rev'] || job == null && !e.ready) {
      return box(copy('Receiving team update…'));
    }
    return box(
      stack([
        tag('02   /   Team $role', color: lilac),
        gap,
        if (e.ready) ...[
          title(
            !voted
                ? 'Light your star'
                : review
                ? 'Check your vote'
                : !all
                ? 'Pass the phone'
                : mission?['state'] == 'verified'
                ? 'Comparison verified'
                : 'Change one clue',
            size: 26,
          ),
          small,
          actions([
            for (final i in [1, 2])
              ChoiceChip(
                label: Text('Team $i'),
                selected: team == i,
                onSelected: (_) => setState(() => team = i),
              ),
          ]),
          small,
          if (check != null && check['resolved'] != true) ...[
            copy(check['question'], color: gold),
            if (check['own'] != true)
              for (int i = 0; i < 2; i++)
                TextButton(
                  onPressed: () => run(role, 'respond', "${check['id']}.$i"),
                  child: Text(check['options'][i]),
                ),
            if (check['hint'] != null) copy(check['hint']),
          ] else if (!voted)
            copy(
              host['away'].contains(role)
                  ? 'Shared device · pass to Team $role. Your vote lights a separate star.'
                  : 'Tap a planet to vote. Pass the screen for the next team.',
            ),
          if (review) guidance(host, role),
          if (!voted || review)
            PlanetRow(
              choice: view['votes']['$role'],
              clues: false,
              pick: (i) => host['desks']?['$role'] == 1
                  ? run(1, 'share', "${host['rev']}.$role.$i")
                  : run(role, 'vote', i),
            ),
          if (voted && all && !review) ...[
            for (final Json m in host['missions'] ?? [])
              if (m['id'] == role)
                CaseCard(
                  host,
                  m,
                  role,
                  (act, arg) =>
                      run(host['desks']?['$role'] == 1 ? 1 : role, act, arg),
                  key: ValueKey('case-$role'),
                ),
          ],
          if (voted &&
              mission?['state'] == 'verified' &&
              pendingProof(host) > 0)
            action(
              'Pass to Team ${3 - role}',
              () => setState(() => team = 3 - role),
            ),
          if (voted)
            copy(
              'Vote received · ${worlds[view['votes']['$role']].label}',
              color: mint,
            ),
        ] else if (e.seconds == null) ...[
          title('Measure gravity', size: 28),
          small,
          copy('Time five swings of a 25 cm pendulum.'),
          AnimatedBuilder(
            animation: pendulum,
            builder: (ctx, _) => stack([
              SizedBox(
                height: 213,
                width: double.infinity,
                child: CustomPaint(
                  painter: _Pendulum(
                    pendulum.value,
                    -1,
                    MediaQuery.disableAnimationsOf(ctx),
                  ),
                ),
              ),
              action(
                pendulum.isCompleted
                    ? 'Send reading · ${job!['signal']} s'
                    : pendulum.isAnimating
                    ? 'Timing five swings…'
                    : 'Release pendulum',
                pendulum.isAnimating
                    ? null
                    : () => pendulum.isCompleted
                          ? run(
                              1,
                              'report',
                              Packet.report(job!, job['signal'], [0, 0, 0, 0]),
                            )
                          : pendulum.forward(),
                icon: Icons.av_timer,
                wide: true,
              ),
            ]),
          ),
        ] else if (t['status'] == 'review')
          copy('Ask the teacher to reopen this observation.')
        else ...[
          title('Search for moons', size: 28),
          if (frame == 0 && !injected)
            TextButton.icon(
              icon: const Icon(Icons.science_outlined, size: 16),
              label: const Text('Optional · inject a bad reading'),
              onPressed: () => run(
                role,
                'report',
                Packet.report(job!, job['signal'] == 1 ? 0 : 1, [0, 0, 0, 0]),
              ),
            ),
          small,
          copy('Frame ${frame + 1} of 3 · Does the gold point move?'),
          copy(
            'Gold point · ${job!['signal'] == 1 ? [28, 50, 72][frame] : 28}% across',
            size: 13,
            color: gold,
          ),
          TweenAnimationBuilder<double>(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 480,
            ),
            tween: Tween(end: frame.toDouble()),
            builder: (_, v, child) => SizedBox(
              height: 218,
              width: double.infinity,
              child: CustomPaint(painter: _Scope(v, job['signal'] == 1, 2)),
            ),
          ),
          if (frame < 2)
            action(
              'Next frame',
              () => setState(() => frame++),
              icon: Icons.arrow_forward,
              wide: true,
              tint: lilac,
            )
          else
            actions([
              for (int i in [1, 0])
                action(
                  i == 1 ? 'Moving object' : 'No movement',
                  () =>
                      run(role, 'report', Packet.report(job, i, [0, 0, 0, 0])),
                  secondary: i == 0,
                ),
              TextButton(
                onPressed: () => setState(() => frame = 0),
                child: const Text('Replay'),
              ),
            ]),
        ],
      ]),
      border: lilac.withValues(alpha: .4),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Scene(
        widget.app,
        box(
          stack([
            title('Connection interrupted'),
            gap,
            copy('Return home to launch a fresh pair of screens.'),
            gap,
            action('Home', widget.app.back),
          ]),
        ),
      );
    }
    if (links.length < 3) {
      return Scene(
        widget.app,
        Center(
          child: stack([
            const CircularProgressIndicator(),
            gap,
            copy('Opening a live room for two teams…'),
          ], align: CrossAxisAlignment.center),
        ),
      );
    }
    final e = Evidence(host['tasks']);
    if (host['planet'] != null) {
      final w = worlds[host['planet']];
      if (!finished && !MediaQuery.disableAnimationsOf(context)) {
        return Landfall(
          w,
          () => setState(() => finished = true),
          round: Participation(host),
        );
      }
      return Scene(
        widget.app,
        Split(
          stack([
            Globe(
              w,
              math.min(310, MediaQuery.sizeOf(context).width * .62),
              turn: true,
            ),
            title(w.label, size: 50),
          ], align: CrossAxisAlignment.center),
          box(
            stack([
              tag('Mission debrief', color: gold),
              copy(
                '${host["impact"]["recovered"]} recovered lab · ${host["impact"]["verified"]} checks passed',
                color: mint,
              ),
              small,
              title(
                w.index == host['claim']
                    ? 'Landfall confirmed'
                    : 'You chose ${worlds[host['claim']].label}',
                size: 28,
              ),
              gap,
              copy('${e.clockLabel} · ${e.orbitLabel}', color: mint),
              small,
              copy(w.fact),
              gap,
              FinalConstellation(Participation(host), compact: true),
              gap,
              copy(
                host['away'].isEmpty
                    ? 'Try a shared phone in the live challenge.'
                    : 'Both teams kept their stars on one working device.',
              ),
              copy(host['objective'] ?? '', color: mint),
              Impact(host),
              action(
                'Open Judge’s Challenge',
                () => widget.app.mission('challenge'),
                icon: Icons.bolt,
              ),
              copy(
                'Invite another phone or simulate a failure.',
              ),
              gap,
              actions([
                action('Host a class', () => widget.app.go('host')),
                action('Home', widget.app.back, secondary: true),
              ]),
            ]),
          ),
        ),
      );
    }
    return Scene(
      widget.app,
      stack([
        actions([
          title('One room, two screens', size: 31),
          chip(Icons.cloud_done_outlined, 'Live on Serverpod', mint),
        ]),
        small,
        copy(
          'Try both roles here. For separate devices, host a class from home.',
        ),
        gap,
        progressGuide(
          e.ready
              ? 4
              : (host['away'] as List).isNotEmpty
              ? 3
              : e.accepted.isEmpty
              ? 1
              : 2,
          () {
            widget.app.go('judge');
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (widget.app.page == 'judge') widget.app.go('showcase');
            });
          },
        ),
        gap,
        if (error != null) copy(error!, color: gold),
        if (busy) const LinearProgressIndicator(minHeight: 2),
        AbsorbPointer(absorbing: busy, child: Split(teacher(e), learner(e))),
      ], align: CrossAxisAlignment.stretch),
    );
  }
}
