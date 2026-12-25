part of 'main.dart';

class Galaxy extends StatefulWidget {
  final Flight app;
  final bool large;
  final Json? plan;
  final ValueChanged<int>? toggle;
  const Galaxy(
    this.app, {
    super.key,
    this.large = false,
    this.plan,
    this.toggle,
  });
  @override
  State<Galaxy> createState() => _Galaxy();
}

class _Galaxy extends State<Galaxy> with SingleTickerProviderStateMixin {
  int? selected;
  late final AnimationController clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      clock.stop();
    } else {
      clock.repeat();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.app, r = a.room;
    final ok = a.tasks.where((t) => t['status'] == 'accepted').length;
    final silent = <int>{
      if (!a.signalUnknown) ...a.quiet,
      ...List<int>.from(r['flags'] ?? []),
    };
    final selectedTask = a.tasks.where((t) => t['id'] == selected).firstOrNull;
    final assignment = selectedTask == null
        ? null
        : (widget.plan?['moves'] as List? ?? [])
              .cast<Json>()
              .where((m) => m['id'] == selected)
              .firstOrNull;
    final checks = (r['missions'] as List? ?? []).cast<Json>();
    final selectedCheck = checks.where((c) => c['id'] == selected).firstOrNull;
    final label = a.tr('Living Classroom Galaxy 2.0', 'कक्षा की आकाशगंगा');
    return box(
      stack([
        tag(label),
        small,
        copy(
          '$ok / ${a.tasks.length} · ${a.tr("verified", "सत्यापित")}   •   ${r["lit"].length} ${a.tr("votes", "मत")}',
          color: mint,
        ),
        if (Evidence(a.tasks).accepted.isNotEmpty)
          copy(
            '${Evidence(a.tasks).clockLabel}   /   ${Evidence(a.tasks).orbitLabel}',
            size: 13,
            color: ice,
          ),
        RepaintBoundary(
          child: SizedBox(
            height: widget.large
                ? MediaQuery.sizeOf(context).height * .62
                : a.role == -1
                ? 375
                : a.tasks.length > 7
                ? 270
                : 224,
            width: double.infinity,
            child: Semantics(
              label: '$label, $ok verified, quiet teams ${silent.join(", ")}',
              child: LayoutBuilder(
                builder: (_, c) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: SkyMap(
                        a.tasks,
                        r,
                        silent,
                        clock,
                        widget.plan,
                        selected,
                      ),
                    ),
                    for (final t in a.tasks)
                      for (final o in [
                        orbitPoint(c.biggest, t['id'], a.tasks.length),
                      ])
                        Positioned(
                          left: o.dx - 22,
                          top: o.dy - 22,
                          width: 44,
                          height: 44,
                          child: Semantics(
                            button: true,
                            label: 'Inspect satellite ${t["id"]}',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () => setState(
                                () => selected = selected == t['id']
                                    ? null
                                    : t['id'],
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 230,
          ),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: selectedTask == null
              ? const SizedBox(width: double.infinity)
              : MissionEntrance(
                  key: ValueKey(selected),
                  child: box(
                    stack([
                      actions([
                        tag('Team $selected', color: gold),
                        copy(
                          '${selectedTask["kind"]} · ${selectedTask["status"]} · ${selectedTask["members"]} places',
                          size: 14,
                          color: paper,
                        ),
                      ]),
                      copy(
                        'Device ${selectedTask["owner"]}${assignment == null ? "" : " → proposed device ${assignment["owner"]}"} · ${selectedCheck?["state"] ?? "collect evidence"}',
                        size: 13,
                      ),
                      guidance(r, selected!),
                      if (widget.toggle != null &&
                          !r['away'].contains(selected))
                        TextButton(
                          onPressed: () => widget.toggle!(selected!),
                          child: Text(
                            (r['flags'] ?? []).contains(selected)
                                ? 'Restore signal flag'
                                : 'Flag device failure',
                          ),
                        ),
                    ]),
                    pad: 10,
                    color: ink,
                  ),
                ),
        ),
        copy(
          a.tr(
            'Tap a satellite   ·   ! offline   ·   violet review   ·   ★ verified',
            '✓ माप   •   ★ मत   •   ! संपर्क टूटा   •   → हस्तांतरण',
          ),
          size: 13,
        ),
        if (a.signalUnknown)
          copy('Presence unavailable. Check devices.', color: gold),
        if (!a.signalUnknown && a.quiet.isNotEmpty)
          copy(
            'No signal for 18+ seconds · ${a.quiet.join(", ")}. Confirm before moving work.',
            color: gold,
          ),
      ]),
    );
  }
}

Offset orbitPoint(Size s, int id, int count) {
  final z = math.pi * 2 * (id - 1) / count - .5 * math.pi - .32;
  return s.center(Offset.zero) +
      Offset(
        math.min(s.width * .406, s.height * 1.12) * math.cos(z),
        s.height * .384 * math.sin(z),
      );
}

class SkyMap extends CustomPainter {
  final List<Json> tasks;
  final Json room;
  final Set<int> quiet;
  final Animation<double> clock;
  final Json? proposal;
  final int? selected;
  SkyMap(
    this.tasks,
    this.room,
    this.quiet,
    this.clock,
    this.proposal,
    this.selected,
  ) : super(repaint: clock);
  @override
  void paint(Canvas c, Size s) {
    final mid = s.center(Offset.zero),
        n = tasks.length,
        rx = math.min(s.width * .406, s.height * 1.12),
        ry = s.height * .384;
    Offset at(int id) {
      final z = math.pi * 2 * (id - 1) / n - .5 * math.pi - .32;
      return mid + Offset(rx * math.cos(z), ry * math.sin(z));
    }

    void dot(Offset o, double size, Color shade) {
      c.drawCircle(o, size, Paint()..color = shade);
    }

    void glow(Offset o, Color shade, double radius) {
      final bounds = Rect.fromCircle(center: o, radius: radius);
      c.drawCircle(
        o,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [shade.withValues(alpha: .54), shade.withValues(alpha: 0)],
          ).createShader(bounds),
      );
    }

    void label(Offset o, String v, Color col) {
      final p = TextPainter(
        text: TextSpan(
          text: v,
          style: TextStyle(
            fontSize: 13,
            color: col,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(c, o - Offset(p.width / 2, p.height / 2));
    }

    final phase = clock.value;
    for (int j = 1; j < 86; j++) {
      dot(
        Offset((j * 73.31) % s.width, (j * j * 17.4) % s.height),
        .8,
        paper.withValues(alpha: .2),
      );
    }
    for (final f in [.55, .77, 1.0, 1.11]) {
      c.drawOval(
        Rect.fromCenter(center: mid, width: 2 * rx * f, height: 2 * ry * f),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke,
      );
    }
    final count = tasks.where((t) => t['status'] == 'accepted').length;
    final evidence = Evidence(tasks);
    final timing = evidence.seconds != null;
    final sky = evidence.moon != null;
    final radius = math.min(52.0, s.shortestSide * .16);
    glow(mid, evidence.ready ? mint : flare, radius * 1.6);
    drawWorld(c, mid, radius);
    c.save();
    c.translate(mid.dx, mid.dy);
    c.rotate(-.39);
    c.drawArc(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 3.6,
        height: radius * .89,
      ),
      -.24,
      3.36,
      false,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    c.restore();
    if (timing) {
      for (int i = 0; i < 5; i++) {
        final theta = i * math.pi * 2 / 5 + phase * 2 * math.pi;
        dot(
          mid + Offset(math.cos(theta), math.sin(theta)) * (radius + 9),
          2.5,
          gold,
        );
      }
    }
    if (sky && evidence.moon == true) {
      final angle = phase * math.pi * 2;
      final moon =
          mid + Offset(math.cos(angle), math.sin(angle)) * (radius + 16);
      glow(moon, gold, 13);
      dot(moon, 4, paper);
    }
    final rect = Rect.fromCircle(center: mid, radius: radius);
    if (timing) label(mid, '${evidence.seconds}s', ink);
    c.drawArc(
      rect.inflate(5),
      -math.pi / 2,
      2 * math.pi * count / n,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = mint,
    );
    for (final t in tasks) {
      final proposed = (proposal?['moves'] as List? ?? [])
          .cast<Json>()
          .where((m) => m['id'] == t['id'])
          .firstOrNull;
      final pathColor = proposed != null ? gold : mint;
      final i = t['id'] as int,
          k = (proposed?['owner'] ?? t['owner']) as int,
          o = at(i),
          dest = at(k);
      if (i != k) {
        final path = Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(mid.dx + 31, mid.dy - 27, dest.dx, dest.dy);
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = pathColor,
        );
        final arc = path.computeMetrics().first;
        dot(arc.getTangentForOffset(phase * arc.length)!.position, 4, paper);
      }
      if (t['status'] == 'accepted') {
        c.drawLine(dest, mid, Paint()..color = mint.withValues(alpha: .39));
        dot(Offset.lerp(dest, mid, phase)!, 2, mint);
      }
    }
    for (final t in tasks) {
      final i = t['id'] as int,
          o = at(i),
          down = quiet.contains(i) || room['away'].contains(i),
          lit = room['lit'].contains(i),
          done = t['status'] == 'accepted';
      final state = (room['missions'] as List? ?? [])
          .cast<Json>()
          .where((m) => m['id'] == i)
          .firstOrNull?['state'];
      final verified = state == 'verified';
      final color = verified
          ? mint
          : down
          ? coral
          : ['review', 'hint', 'peer'].contains(state) ||
                t['status'] == 'review'
          ? lilac
          : done
          ? gold
          : ice;
      if (selected == i || verified || down) {
        c.drawCircle(
          o,
          18 + (down ? phase * 6 : 0),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = color.withValues(alpha: selected == i ? 1 : .5)
            ..strokeWidth = selected == i ? 2 : 1,
        );
      }
      glow(o, color, 23 + 4 * math.sin(phase * 6.28 + i));
      dot(o, 16, down ? const Color(0xff3d251e) : ink);
      c.drawCircle(
        o,
        16,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25,
      );
      label(
        o,
        '$i${verified
            ? '★'
            : down
            ? "!"
            : lit
            ? "•"
            : done
            ? "✓"
            : ""}',
        color,
      );
    }
  }

  @override
  bool shouldRepaint(SkyMap old) => true;
}

/// A proposal disappears for several reasons. Only the server can confirm
/// that it has been applied. Check both team availability and task ownership.
String planStatus(Json? previous, Json room, bool replanning) {
  final ids = List<int>.from(previous?['teams'] ?? []);
  final away = Set<int>.from(room['away'] ?? []);
  final tasks = room['tasks'] as List;
  if (previous?['intent'] == 'recover' &&
      ids.isNotEmpty &&
      ids.every(away.contains) &&
      (previous?['moves'] as List? ?? []).every(
        (m) => tasks.any((t) => t['id'] == m['id'] && t['owner'] == m['owner']),
      )) {
    return 'Handoff approved · watching for replacement readings';
  }
  if (replanning) return 'Rechecked after conditions changed';
  if (previous?['intent'] == 'recover') {
    return 'Handoff withdrawn · signal or constraints changed';
  }
  return 'Room updated · monitoring the next observation';
}

class Pilot extends StatefulWidget {
  final Flight app;
  const Pilot(this.app, {super.key});
  @override
  State<Pilot> createState() => _Pilot();
}

class _Pilot extends State<Pilot> {
  Flight get a => widget.app;
  bool enabled = false, model = false;
  int? until;
  Timer? timer;
  int seconds = 0;
  final flagged = <int>{};
  final log = <String>[];
  Json? plan;
  String? error;
  String seen = '';
  int epoch = 0;
  bool working = false;
  Set<int> get away => Set<int>.from(a.room['away']);
  List<int> get missing =>
      ({...flagged, if (!a.signalUnknown) ...a.quiet}
          .difference(away)
          .where(
            (id) => a.tasks.any(
              (t) => t['owner'] == id && t['status'] == 'waiting',
            ),
          )
          .toList()
        ..sort());
  bool get disputed => a.tasks.any((t) => t['status'] == 'review');
  bool get urgent => until != null && seconds <= 60;
  String get request {
    if (disputed) return 'Retry failed trials';
    if (missing.isNotEmpty) {
      return 'Teams ${missing.join(" and ")} lost their phones';
    }
    if (urgent &&
        a.room['priority'] == null &&
        a.tasks.any((t) => t['status'] == 'waiting')) {
      return 'One minute left, prioritize the next observation';
    }
    return '';
  }

  void remember(String v) {
    log.insert(0, 'R${a.room["rev"]} · $v');
    if (log.length > 6) log.removeLast();
  }

  void update() {
    if (!mounted) return;
    final q = request;
    final signature =
        '${a.room["rev"]}/$q/$model/$enabled/$urgent/${a.quiet.join(",")}';
    if (seen == signature) return;
    seen = signature;
    final stamp = ++epoch;
    if (plan != null || working) {
      remember(planStatus(plan, a.room, q.isNotEmpty));
    }
    plan = null;
    error = null;
    working = enabled && q.isNotEmpty;
    if (!working) return;
    remember(q);
    Future<void>(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted || stamp != epoch) return;
      try {
        final result = a._parse(
          await client.flight
              .command(
                a.code,
                a.room['key'],
                'consult',
                '${model ? "free" : "local"}:$q',
              )
              .timeout(const Duration(seconds: 23)),
        );
        if (!mounted || stamp != epoch) return;
        if (result['rev'] != a.room['rev']) {
          error = 'Room changed. Refresh to compare.';
        } else {
          plan = result;
          remember(
            '${result["title"]} · ${result["strategy"] ?? "review"} · ${(result["moves"] as List? ?? []).map((m) => "T${m['id']} → T${m['owner']}").join(", ")}',
          );
        }
      } on FormatException catch (e) {
        if (mounted && stamp == epoch) error = e.message;
      } catch (_) {
        if (mounted && stamp == epoch) {
          error = 'Planner unavailable. Retry or switch to built-in.';
        }
      }
      if (mounted && stamp == epoch) setState(() => working = false);
    });
  }

  @override
  void initState() {
    super.initState();
    restore();
  }

  void restore() {
    final r = a.room;
    enabled = r['pilot'] == true;
    flagged
      ..clear()
      ..addAll(List<int>.from(r['flags'] ?? []));
    final end = r['deadline'] ?? 0;
    if (end != (until ?? 0)) {
      until = end == 0 ? null : end;
      timer?.cancel();
      if (until != null) {
        seconds = math.max(
          0,
          ((until! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil(),
        );
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          setState(() {
            seconds = math.max(
              0,
              ((until! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil(),
            );
            if (seconds == 0) t.cancel();
            update();
          });
        });
      }
    }
    update();
  }

  void control({
    bool? active,
    int? flag,
    int duration = -1,
    int? protect,
    Set<int>? failed,
  }) {
    final f = failed ?? {...flagged};
    if (flag != null && !f.remove(flag)) f.add(flag);
    a.send(
      'control',
      [
        a.room['rev'],
        f.join(','),
        protect ?? a.room['support'] ?? 0,
        duration,
        (active ?? enabled) ? 1 : 0,
      ].join('|'),
    );
  }

  @override
  void didUpdateWidget(Pilot old) {
    super.didUpdateWidget(old);
    restore();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> brief() async {
    final text = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Set classroom constraints'),
        content: TextField(
          controller: text,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Teams 2 and 4 offline. Protect team 5. 3 minutes.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, text.text),
            child: const Text('Review'),
          ),
        ],
      ),
    );
    if (value == null || !mounted) return;
    final settings = Brief.parse(value, a.room['teams']);
    if (settings.clarification != null) {
      notice(settings.clarification!);
      return;
    }
    final offline = Brief.failure.hasMatch(value.toLowerCase());
    if (!offline && settings.protect == null && settings.seconds == null) {
      notice('Name a failed phone, a team to protect or a deadline.');
      return;
    }
    final group = offline ? settings.failed.toSet() : {...flagged};
    final avoid = settings.protect ?? a.room['support'] ?? 0;
    if (group.contains(avoid)) {
      notice('The protected team cannot be flagged.');
      return;
    }
    final duration = settings.seconds ?? -1;
    final revision = a.room['rev'];
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apply these constraints?'),
        content: Text(
          'Only the following settings will change.\nFlagged teams: ${group.join(", ")}\nProtected team: $avoid\nDeadline: ${duration < 0 ? "unchanged" : "$duration seconds"}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) {
      if (revision != a.room["rev"]) {
        notice("The room changed. Review the constraints again.");
        return;
      }
      control(failed: group, protect: avoid, duration: duration);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = a.room,
        p = plan,
        open = a.tasks.where((t) => t['status'] != 'accepted').toList();
    final joined = List<String>.from(r['joined']);
    final virtual = open
        .where(
          (t) =>
              !joined.contains(t['owner'].toString()) &&
              t['status'] == 'waiting',
        )
        .firstOrNull;
    final judge = r['goal'] == 'Judge Blackout';
    final moves = (p?['moves'] as List? ?? []).cast<Json>();
    final card = stack([
      if (judge)
        Challenge(a)
      else ...[
        tag('Team network'),
        copy('Failed phones in coral, protected teams in violet.', size: 13),
      ],
      small,
      Galaxy(
        a,
        plan: p,
        toggle: (id) => control(flag: id, active: true),
      ),
      if (r['support'] != 0)
        copy('Protected · Team ${r["support"]}', color: lilac, size: 13),
    ]);
    final advice = box(
      stack([
        Row(
          children: [
            Expanded(
              child: tag(
                a.tr('Flight Director', 'फ़्लाइट डायरेक्टर'),
                color: mint,
              ),
            ),
            ExcludeSemantics(child: copy('Autopilot', size: 13)),
            Semantics(
              label: 'Autopilot',
              child: Switch(
                value: enabled,
                onChanged: (v) => control(active: v),
              ),
            ),
          ],
        ),
        if (enabled && r['watch'] != null) ...[
          small,
          tag(a.tr('Cloud watch · active', 'क्लाउड निगरानी चालू'), color: ice),
          copy(r['watch'], size: 14, color: paper),
          small,
        ],
        if (judge || enabled) FlightPath(r),
        small,
        if (!enabled)
          copy(
            'Turn on Autopilot to watch for signal loss and compare transfer routes.',
          ),
        if (enabled) ...[
          if (until != null)
            copy('$seconds s left · teacher clock', color: gold),
          if (working) ...[
            const LinearProgressIndicator(),
            small,
            copy('Inspecting devices and testing transfer routes…'),
          ],
          if (error != null)
            TextButton(
              onPressed: () {
                setState(() {
                  seen = '';
                  update();
                });
              },
              child: Text('$error Retry'),
            ),
          if (!working && error == null && p == null)
            FieldSheet(
              stack([
                title(
                  open.isEmpty
                      ? 'All readings verified'
                      : away.isNotEmpty
                      ? 'Watching replacement labs'
                      : 'Waiting for a signal',
                  size: 23,
                ),
                small,
                copy(
                  open.isEmpty
                      ? r['objective'] ?? 'Review team predictions'
                      : away.isNotEmpty
                      ? '${r["impact"]?["recovered"] ?? 0} recovered. Send the reassigned readings to verify the transfer.'
                      : judge
                      ? 'Choose two phones on the map panel or set a constraint below.'
                      : 'The Director proposes a plan when a device stops responding.',
                ),
                if (log.isNotEmpty) copy(log.first, color: mint, size: 13),
              ], align: CrossAxisAlignment.stretch),
            ),
          if (p != null) ...[
            MissionEntrance(
              key: ValueKey('plan-${p["rev"]}'),
              child: FieldSheet(
                stack([
                  expeditionTag(
                    moves.isEmpty ? 'Flight plan' : 'Recovery plan',
                  ),
                  small,
                  title(p['title'], size: 29),
                  small,
                  copy(
                    p['engine'] ?? 'Built-in planner',
                    size: 13,
                    color: mint,
                  ),
                  if (p['fallback'] != null)
                    copy(p['fallback'], color: gold, size: 13),
                  for (final m in moves) ...[
                    const Divider(color: Color(0x44183a3c), height: 24),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: const Color(0x22cb5524),
                          child: Text(
                            '${m["id"]}',
                            style: face(14, color: rust, weight: 800),
                          ),
                        ),
                        space,
                        Expanded(
                          child: copy('Lab ${m["id"]}', color: paper, size: 16),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 19,
                          color: rust,
                        ),
                        space,
                        Flexible(
                          child: stack([
                            copy('Team ${m["owner"]}', color: paper, size: 16),
                            copy(
                              joined.contains(m["owner"].toString())
                                  ? 'joined'
                                  : 'QR needed',
                              size: 13,
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ],
                  if (moves.isNotEmpty)
                    const Divider(color: Color(0x44183a3c), height: 24),
                  if (moves.isEmpty)
                    for (final step in p['steps']) copy(step),
                  if (p['rationale'] != null) copy(p['rationale'], size: 13),
                  if (moves.isNotEmpty)
                    actions([
                      TextButton(
                        onPressed: () => control(protect: moves.first['owner']),
                        child: Text(
                          'Protect Team ${moves.first["owner"]} · replan',
                        ),
                      ),
                      TextButton(
                        onPressed: () => control(failed: {}, protect: 0),
                        child: const Text('Clear phone flags'),
                      ),
                    ]),
                  if (p['button'] != null)
                    action(
                      p['button'],
                      a.busy
                          ? null
                          : () async {
                              if ((p['moves'] as List? ?? []).any(
                                (m) => !joined.contains(m['owner'].toString()),
                              )) {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Confirm offline access'),
                                    content: const Text(
                                      'Can every unjoined recipient use the offline lab and scan a new assignment?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c, false),
                                        child: const Text('Wait'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        child: const Text('Confirm QR access'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok != true || !mounted) return;
                              }
                              if (p != plan || p['rev'] != r['rev']) return;
                              await a.send(
                                'approve',
                                "${p['rev']}|${p['intent']}|${p['topic']}|${p['teams'].join(',')}|${approvalStamp(p)}",
                              );
                            },
                    ),
                ], align: CrossAxisAlignment.stretch),
              ),
            ),
            if (p['options'] != null)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                dense: true,
                title: copy('Compare routes & what if?', color: gold, size: 14),
                children: [routes(p)],
              ),
            tracePanel(p),
          ],
          actions([
            TextButton(
              onPressed: brief,
              child: const Text('Set multiple constraints'),
            ),
            if (disputed) copy('Repeat disputed trial', size: 13),
          ]),
          if (log.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              dense: true,
              title: copy('Replanning history', size: 14),
              children: [for (final s in log) copy(s, size: 13)],
            ),
        ],
      ]),
      pad: 16,
      border: mint.withValues(alpha: .32),
    );
    return stack([
      if (judge || enabled)
        LayoutBuilder(
          builder: (ctx, c) => c.maxWidth >= 850
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: card),
                    space,
                    Expanded(flex: 5, child: advice),
                  ],
                )
              : stack([card, small, advice], align: CrossAxisAlignment.stretch),
        )
      else ...[
        advice,
        small,
        Galaxy(a, toggle: (id) => control(flag: id, active: true)),
      ],
      if (judge || missing.isNotEmpty || away.isNotEmpty) ...[
        small,
        box(
          Universes(r, p, {
            ...flagged,
            ...away,
            if (!a.signalUnknown) ...a.quiet,
          }),
        ),
      ],
      if (enabled)
        ExpansionTile(
          title: copy('Devices, model & time limit', size: 14),
          tilePadding: EdgeInsets.zero,
          children: [
            if (r['providers']?['router'] == true)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: copy('Use free OpenRouter', color: paper),
                value: model,
                onChanged: (v) => setState(() {
                  model = v;
                  update();
                }),
              ),
            copy(
              'Joined · ${joined.isEmpty ? "waiting for phones" : joined.join(", ")}',
            ),
            ExpansionTile(
              title: copy(
                'Protect a team from extra work · ${r["support"] == 0 ? "none" : r["support"]}',
              ),
              children: [
                Wrap(
                  children: [
                    for (int i = 0; i <= r['teams']; i++)
                      TextButton(
                        onPressed: () => a.send('support', i),
                        child: Text(i == 0 ? 'Clear' : 'Team $i'),
                      ),
                  ],
                ),
              ],
            ),
            copy(
              'Flag a device after checking with the team. Unflag to cancel.',
            ),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 1; i <= r['teams']; i++)
                  FilterChip(
                    label: Text('T$i'),
                    selected: flagged.contains(i),
                    onSelected: (_) => control(flag: i),
                  ),
              ],
            ),
            actions([
              for (final n in [180, 60])
                TextButton(
                  onPressed: () => control(duration: n),
                  child: Text('Set ${n ~/ 60} min'),
                ),
            ]),
            if (until != null)
              copy('$seconds s left · teacher clock', color: gold),
          ],
        ),
      if (r['arena'] != true &&
          ['Hybrid Blackout', 'Judge Blackout'].contains(r['goal']) &&
          virtual != null) ...[
        small,
        copy(
          'Hybrid · unjoined teams only. A simulated result counts toward the class evidence.',
          color: gold,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: action('Simulate team ${virtual["owner"]}', () {
            final j = Packet.decode(virtual['ticket']);
            a.send('report', Packet.report(j, j['signal'], [0, 0, 0, 0]));
          }, secondary: true),
        ),
      ],
    ], align: CrossAxisAlignment.stretch);
  }
}

class WaterLab extends StatelessWidget {
  final Flight app;
  const WaterLab(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = app.room,
        w = r['water'] as Json,
        s = w['samples'] as Json,
        host = app.role == 0,
        done = w['done'] == true;
    final odd = s.keys
        .where((k) => s.values.where((x) => x == s[k]).length == 1)
        .firstOrNull;
    final missing = [
      for (int i = 1; i <= 6; i++)
        if (!s.containsKey('$i')) i,
    ];
    final conflict = s.length == 6 && s.values.toSet().length > 1;
    final tr = app.tr;
    final sites = [
      tr('Spring', 'झरना'),
      tr('River', 'नदी'),
      tr('Pond', 'तालाब'),
    ];
    final instruments = [
      tr('Cloudiness', 'धुंधलापन'),
      tr('Acidity', 'अम्लता'),
      tr('Tracer', 'संकेतक'),
      tr('Rainfall', 'वर्षा'),
      tr('Runoff map', 'प्रवाह'),
      tr('Sensor check', 'सेंसर'),
    ];
    return Scene(
      app,
      stack([
        expeditionTag(
          '02   /   ${tr("Village survey", "गाँव सर्वेक्षण")}   ·   ${app.code}',
        ),
        title(tr('The Last Drop', 'आखिरी बूँद')),
        small,
        SampleRack(s, conflict ? odd : null),
        small,
        Watershed(s, sites, instruments),
        small,
        copy(
          tr(
            'Which site deserves a follow-up? Compare six simulated anomaly scores. Higher means more unusual. This game cannot assess real water safety.',
            'किस स्थान की जाँच करें? छह काल्पनिक संकेतों की तुलना करें। अधिक अंक यानी ज़्यादा असामान्य। यह पानी की सुरक्षा की जाँच नहीं है।',
          ),
        ),
        gap,
        box(
          stack([
            tag('Flight Director   /   ${s.length} of 6'),
            if (done)
              title(
                '${sites[w["source"]]} · ${tr("investigate next", "अगली जाँच")}',
                color: mint,
              )
            else if (conflict) ...[
              title(tr('One survey disagrees', 'एक नक्शा अलग है'), size: 24),
              copy(
                tr(
                  'Five surveys point to one site. Recalibrate Team $odd and keep five readings.',
                  'पाँच संकेत एक जगह दिखाते हैं। टीम $odd दोबारा जाँच करे।',
                ),
              ),
              if (host)
                action(
                  tr('Approve recheck', 'दोबारा जाँच की अनुमति दें'),
                  () => app.send('recheck', ''),
                ),
            ] else if (s.length == 6) ...[
              copy(
                tr(
                  'Compare the peaks. Choose a site for further study.',
                  'अंक देखकर एक जगह चुनें।',
                ),
              ),
              actions([
                for (int i = 0; i < 3; i++)
                  action(
                    sites[i],
                    () => app.send('nominate', i),
                    secondary: w['mine'] != i,
                  ),
              ]),
              if (w['mine'] != null)
                copy(
                  host
                      ? 'Check which column peaks most often.'
                      : 'Vote recorded',
                ),
            ] else
              copy(
                w['round'] == 1
                    ? tr(
                        'Repeat survey ${missing.firstOrNull}.',
                        'फिर जाँचें: ${missing.firstOrNull}',
                      )
                    : tr(
                        'Join with the room code or run a survey together on this screen.',
                        'कोड से जुड़ें या इसी स्क्रीन पर जाँच करें।',
                      ),
              ),
            copy('${w["count"]} · ${tr("predictions", "अनुमान")}'),
            if (host) endButton(context, app),
            if (host) timeline(app),
          ]),
        ),
        gap,
        for (int i = 1; i <= 6; i++) ...[
          box(
            stack([
              tag('T$i   /   ${instruments[i - 1]}'),
              if (s['$i'] != null) ...[
                small,
                for (int j = 0; j < 3; j++)
                  Builder(
                    builder: (_) {
                      final n = s['$i'] == j
                          ? 82 + i * 2
                          : 14 + (i * 7 + j * 11) % 28;
                      return Row(
                        children: [
                          SizedBox(width: 85, child: copy(sites[j])),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: n / 100,
                              color: n > 70 ? gold : ice,
                            ),
                          ),
                          copy('   $n'),
                        ],
                      );
                    },
                  ),
              ] else if (host || app.role == i)
                action(
                  '${tr("Run survey", "जाँच करें")} $i',
                  () => app.send('sample', i),
                  secondary: true,
                )
              else
                copy(tr('Waiting', 'प्रतीक्षा')),
            ]),
          ),
          small,
        ],
      ]),
      limit: 790,
    );
  }
}
