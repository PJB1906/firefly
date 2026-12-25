part of 'main.dart';

class Galaxy extends StatefulWidget {
  final Flight app;
  final bool large;
  const Galaxy(this.app, {super.key, this.large = false});
  @override
  State<Galaxy> createState() => _Galaxy();
}

class _Galaxy extends State<Galaxy> with SingleTickerProviderStateMixin {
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
    final silent = a.signalUnknown ? <int>{} : a.quiet;
    final label = a.tr('Living Classroom Galaxy', 'कक्षा की आकाशगंगा');
    return box(
      stack([
        tag(label),
        small,
        copy(
          '$ok / ${a.tasks.length} · ${a.tr("verified", "सत्यापित")}   •   ${r["lit"].length} ${a.tr("votes", "मत")}',
          color: mint,
        ),
        RepaintBoundary(
          child: SizedBox(
            height: widget.large
                ? MediaQuery.sizeOf(context).height * .62
                : a.role == -1
                ? 375
                : 202,
            width: double.infinity,
            child: Semantics(
              label: '$label, $ok verified, quiet teams ${silent.join(", ")}',
              child: CustomPaint(painter: SkyMap(a.tasks, r, silent, clock)),
            ),
          ),
        ),
        copy(
          a.tr(
            '✓ report   •   ★ vote   •   ! signal gap   •   → handoff',
            '✓ माप   •   ★ मत   •   ! संपर्क टूटा   •   → हस्तांतरण',
          ),
          size: 13,
        ),
        if (a.signalUnknown)
          copy('Presence unavailable. Check devices.', color: gold),
        if (silent.isNotEmpty)
          copy(
            'No signal for 18+ seconds · ${silent.join(", ")}. Confirm before moving work.',
            color: gold,
          ),
      ]),
    );
  }
}

class SkyMap extends CustomPainter {
  final List<Json> tasks;
  final Json room;
  final Set<int> quiet;
  final Animation<double> clock;
  SkyMap(this.tasks, this.room, this.quiet, this.clock) : super(repaint: clock);
  @override
  void paint(Canvas c, Size s) {
    final mid = s.center(Offset.zero),
        n = tasks.length,
        rx = math.min(s.width * .39, s.height * .91),
        ry = s.height * .384;
    Offset at(int id) {
      final z = math.pi * 2 * (id - 1) / n - .5 * math.pi;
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
    for (final f in [.62, 1.0]) {
      c.drawOval(
        Rect.fromCenter(center: mid, width: 2 * rx * f, height: 2 * ry * f),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke,
      );
    }
    final count = tasks.where((t) => t['status'] == 'accepted').length;
    glow(mid, ice, 49);
    final rect = Rect.fromCircle(center: mid, radius: 25);
    c.drawCircle(
      mid,
      25,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-.42, -.45),
          radius: .8,
          colors: [count == n ? mint : gold, ice, ink],
        ).createShader(rect),
    );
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
      final i = t['id'] as int, k = t['owner'] as int, o = at(i), dest = at(k);
      if (i != k) {
        final path = Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(mid.dx + 31, mid.dy - 27, dest.dx, dest.dy);
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = gold,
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
      final color = down
          ? gold
          : done
          ? mint
          : ice;
      glow(o, color, 23 + 4 * math.sin(phase * 6.28 + i));
      dot(o, 14, ink);
      label(
        o,
        '$i${down
            ? "!"
            : lit
            ? "★"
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
      remember(
        q.isEmpty
            ? 'Handoff withdrawn · signal or constraints changed'
            : 'Rechecked after conditions changed',
      );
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
    final line = value.toLowerCase();
    final protected = RegExp(
      r'(?:protect|spare|avoid)\s+(?:team\s*)?(\d+)',
    ).firstMatch(line);
    final mins = RegExp(r'(\d+)\s*min').firstMatch(line);
    final failed = RegExp(
      r'teams?\s+([\d, &]+(?:and\s+\d+)?)\s*(?:are |is )?(?:offline|down|lost)',
    ).firstMatch(line);
    if (failed == null && protected == null && mins == null) {
      notice('Use team numbers, offline, protect and minutes.');
      return;
    }
    final group = failed == null
        ? {...flagged}
        : RegExp(r'\d+')
              .allMatches(failed[1]!)
              .map((m) => int.tryParse(m[0]!) ?? -1)
              .toSet();
    final avoid = protected == null
        ? a.room['support'] ?? 0
        : int.tryParse(protected[1]!) ?? -1;
    final duration = mins == null ? -1 : 60 * (int.tryParse(mins[1]!) ?? -1);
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
    return box(
      stack([
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: title('Autopilot', size: 23),
          subtitle: copy('Watch signals and replan · teacher approves'),
          value: enabled,
          onChanged: (v) => control(active: v),
        ),
        if (enabled) ...[
          tag('Goal · protect readings & finish before the bell'),
          if (p != null && (p['moves'] as List? ?? []).isNotEmpty)
            actions([
              TextButton(
                onPressed: () => control(protect: p['moves'][0]['owner']),
                child: Text("Protect Team ${p['moves'][0]['owner']} · replan"),
              ),
              TextButton(
                onPressed: () => control(failed: {}, protect: 0),
                child: const Text('Clear phone flags'),
              ),
            ]),
          TextButton(
            onPressed: brief,
            child: const Text('Set multiple constraints'),
          ),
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
          copy('Flag a device after checking with the team. Unflag to cancel.'),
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
          if (open.isEmpty)
            title('All readings verified', size: 20)
          else ...[
            tag('Strategy comparison'),
            copy(
              '${disputed ? "◆" : "·"} Repeat · ${disputed ? "invalid evidence needs a fresh trial" : "no disputed readings"}',
            ),
            copy(
              '${!disputed && missing.isNotEmpty ? "◆" : "·"} Reassign · ${missing.length} blocked teams',
            ),
            copy(
              '${!disputed && missing.isEmpty ? "◆" : "·"} ${urgent ? "Prioritise" : "Observe"} · ${urgent ? "find the most useful missing clue" : "keep assignments while signals are stable"}',
            ),
            small,
            if (working) const LinearProgressIndicator(),
            if (error != null)
              TextButton(
                onPressed: () => setState(() {
                  seen = "";
                  update();
                }),
                child: Text('$error Retry'),
              ),
            if (p != null) ...[
              tag(p['engine'] ?? 'Director', color: mint),
              title(p['title'], size: 21),
              compareRoutes(p),
              if (p['fallback'] != null) copy(p['fallback'], color: gold),
              for (final step in p['steps']) copy(step, color: paper),
              if (p['why'] != null) copy(p['why']),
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
                                    onPressed: () => Navigator.pop(c, false),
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
            ],
          ],
          if (log.isNotEmpty)
            ExpansionTile(
              title: copy('Replanning history'),
              children: [for (final s in log) copy(s)],
            ),
        ],
        if (['Hybrid Blackout', 'Judge Blackout'].contains(r['goal']) &&
            virtual != null) ...[
          small,
          copy(
            'Hybrid · unjoined teams only. A simulated result counts toward the class evidence.',
            color: gold,
          ),
          action('Simulate team ${virtual["owner"]}', () {
            final j = Packet.decode(virtual['ticket']);
            a.send('report', Packet.report(j, j['signal'], [0, 0, 0, 0]));
          }, secondary: true),
        ],
      ]),
    );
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
        tag(
          '02   /   ${tr("Village survey", "गाँव सर्वेक्षण")}   ·   ${app.code}',
        ),
        title(tr('The Last Drop', 'आखिरी बूँद')),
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
