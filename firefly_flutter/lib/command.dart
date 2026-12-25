part of 'main.dart';

int pendingProof(Json r) => (r['missions'] as List? ?? [])
    .where((m) => m['state'] != 'verified')
    .length;

Widget tracePanel(Json p) => ExpansionTile(
  tilePadding: EdgeInsets.zero,
  dense: true,
  title: copy('Decision record', color: ice, size: 14),
  expandedCrossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (final s in p['trace'] ?? []) copy(s, size: 13),
    if (p['why'] != null) copy(p['why'], size: 13),
  ],
);

Widget routes(Json p) {
  final unique = <String, Json>{};
  final labels = <String, List<String>>{};
  for (final Json o in p['options'] ?? []) {
    final key = (o['owners'] as List).join(',');
    unique[key] = o;
    (labels[key] ??= []).add(o['name']);
  }
  final jobs = p['tasks'] ?? [for (final m in p['moves'] ?? []) m['id']];
  return stack([
    for (final entry in unique.entries)
      for (final o in [entry.value])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: stack([
            copy(
              labels[entry.key]!.join('  ·  '),
              color: labels[entry.key]!.contains(p['strategy']) ? mint : paper,
              size: 13,
            ),
            copy(
              [
                for (var i = 0; i < jobs.length; i++)
                  'Lab ${jobs[i]} → T${o["owners"][i]}',
              ].join('     '),
              color: paper,
              size: 14,
            ),
            copy(
              'Peak jobs ${o["peak"]}  ·  QR ${o["qr"]}  ·  Instrument swaps ${o["switches"]}',
              size: 13,
            ),
          ]),
        ),
    if (unique.length == 1)
      copy('All strategies agree on this allocation.', size: 13),
    if ((p['scenarios'] ?? []).isNotEmpty) ...[
      const Divider(color: line, height: 24),
      tag('What if?    /    estimates'),
      small,
      for (final s in p['scenarios']) ...[
        copy(s['name'], color: paper, size: 14),
        copy(s['detail'], size: 13),
        small,
      ],
    ],
  ], align: CrossAxisAlignment.stretch);
}

class Impact extends StatelessWidget {
  final Json r;
  const Impact(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    if (r['impact'] == null) return const SizedBox.shrink();
    final d = r['impact'], round = Participation(r);
    final rows = <String, Object>{
      'Teams': round.size,
      if (r['arena'] == true) 'Simulated reports': r['simulatedCount'] ?? 0,
      'Readings accepted': Evidence(r['tasks']).accepted.length,
      'Reassigned labs': d['affected'],
      'Recovered labs': d['recovered'],
      'Verified readings outside recovered labs':
          Evidence(r['tasks']).accepted.length - (d['recovered'] as int),
      'Approved interventions': r['approvals'] ?? 0,
      'Director decisions retained': (r['decisions'] as List? ?? []).length,
      'Teams still awaiting checks': round.size - (d['verified'] as int),
      'Team votes': round.lit.length,
      'Conflicting predictions': d['review'],
      'Teams that corrected a conflict': d['corrected'] ?? 0,
      'Needed another attempt': d['helped'],
      'Changed cases verified': d['verified'],
      'Unfinished at reveal': r['skipped'] ?? 0,
      if (r['exitCorrect'] != null) 'Exit answers correct': r['exitCorrect'],
    };
    final report = [
      'Firefly • Anonymous team activity',
      if (r['goal'] == 'Judge Blackout') 'Judge simulation',
      ...rows.entries.map((e) => '${e.key}  ${e.value}'),
      'Group responses only. Individual learning was not measured.',
    ].join('\n');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: copy('Class report', color: mint),
      subtitle: copy(
        '${round.lit.length} votes   /   ${d["verified"]} verified   /   ${d["review"]} to revisit',
        size: 13,
      ),
      children: [
        for (final e in rows.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: copy(e.key, size: 14)),
                copy('${e.value}', color: paper),
              ],
            ),
          ),
        small,
        copy(
          'Group responses only. Simulated reports count in practice rooms.',
          size: 13,
        ),
        actions([
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: report));
              notice('Anonymous report copied');
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy report'),
          ),
          if (kIsWeb)
            TextButton.icon(
              onPressed: () => saveSummary(report),
              icon: const Icon(Icons.file_download_outlined, size: 17),
              label: const Text('Download report'),
            ),
        ]),
      ],
    );
  }
}

class TransferMap extends StatelessWidget {
  final Json room;
  final Json? plan;
  final Set<int> quiet;
  const TransferMap(this.room, this.plan, this.quiet, {super.key});
  @override
  Widget build(BuildContext context) {
    final paused = <int>{
      ...quiet,
      ...List<int>.from(room['away']),
      ...List<int>.from(room['flags'] ?? []),
    };
    final pairs = <int, int>{};
    final List tasks = room['tasks'];
    for (final t in tasks) {
      if (t['owner'] != t['id']) pairs[t['id']] = t['owner'];
    }
    for (final m in plan?['moves'] ?? []) {
      pairs[m['id']] = m['owner'];
    }
    final count = room['teams'] as int;
    final guard = room['support'] as int? ?? 0;
    final moves = pairs.entries
        .map((e) => 'T${e.key} to T${e.value}')
        .join(', ');
    return Semantics(
      label:
          'Device map. $moves. Flagged or silent ${paused.join(", ")}. Protected ${guard == 0 ? "none" : guard}.',
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$moves$guard'),
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 850,
        ),
        curve: Curves.easeOutCubic,
        tween: Tween(begin: 0, end: 1),
        builder: (c, v, _) => CustomPaint(
          painter: _Transfers(count, pairs, guard, paused, v, plan != null),
          child: const SizedBox(height: 186, width: double.infinity),
        ),
      ),
    );
  }
}

class _Transfers extends CustomPainter {
  final int count, guard;
  final Map<int, int> pairs;
  final Set<int> paused;
  final double v;
  final bool draft;
  _Transfers(
    this.count,
    this.pairs,
    this.guard,
    this.paused,
    this.v,
    this.draft,
  );
  @override
  void paint(Canvas c, Size s) {
    final centre = s.center(Offset.zero);
    final orbit = Rect.fromCenter(
      center: centre,
      width: math.min(402, s.width - 52),
      height: s.height - 50,
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = line;
    c.drawOval(orbit, pen);
    c.drawOval(orbit.deflate(25), pen);
    Offset point(int i) {
      final a = math.pi * 2 * (i - 1) / count - math.pi / 2;
      return centre +
          Offset(math.cos(a) * orbit.width / 2, math.sin(a) * orbit.height / 2);
    }

    for (final e in pairs.entries) {
      final a = point(e.key), b = point(e.value);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(
          centre.dx,
          centre.dy + (e.key.isEven ? 26 : -26),
          b.dx,
          b.dy,
        );
      final part = path.computeMetrics().first;
      final color = draft ? gold : mint;
      c.drawPath(
        part.extractPath(0, v * part.length),
        pen
          ..color = color
          ..strokeWidth = 1.9,
      );
      final t = part.getTangentForOffset(v * part.length * .68)!;
      c.save();
      c.translate(t.position.dx, t.position.dy);
      c.rotate(t.angle);
      c.drawPath(
        Path()
          ..moveTo(-6, -5)
          ..lineTo(1, 0)
          ..lineTo(-6, 5),
        pen..strokeWidth = 2.6,
      );
      c.restore();
    }
    for (int i = 1; i <= count; i++) {
      final p = point(i);
      final color = paused.contains(i)
          ? const Color(0xffff9483)
          : guard == i
          ? lilac
          : pairs.containsValue(i)
          ? mint
          : ice;
      c.drawCircle(p, 21, Paint()..color = ink);
      c.drawCircle(p, 20, Paint()..color = color.withValues(alpha: .14));
      c.drawCircle(
        p,
        20,
        pen
          ..color = color
          ..strokeWidth = 1.3,
      );
      final t = TextPainter(
        text: TextSpan(
          text: 'T$i',
          style: face(13, color: color, weight: 760),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(c, p - Offset(t.width / 2, t.height / 2));
      t.dispose();
      if (guard == i || paused.contains(i)) {
        final spot = p + const Offset(15, -14);
        c.drawCircle(spot, 8, Paint()..color = color);
        c.drawLine(
          spot - const Offset(4, 0),
          spot + const Offset(4, 0),
          pen
            ..color = ink
            ..strokeWidth = 2,
        );
        if (guard == i) {
          c.drawLine(spot - const Offset(0, 4), spot + const Offset(0, 4), pen);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Transfers old) => true;
}
