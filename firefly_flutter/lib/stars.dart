part of 'main.dart';

/// One anonymous point per team. The network never sends another team's choice.
class FinalConstellation extends StatelessWidget {
  final Participation round;
  final bool compact;
  const FinalConstellation(this.round, {super.key, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return stack([
      actions([
        tag('Final constellation', color: gold),
        copy(round.summary, color: mint, size: 14),
      ]),
      Semantics(
        label:
            '${round.summary}. ${round.missing.isEmpty ? 'All active teams in' : 'Waiting for teams ${round.missing.join(', ')}'}',
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(round.lit.join('.')),
            duration: Duration(milliseconds: still ? 0 : 860),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0, end: 1),
            builder: (context, v, _) => SizedBox(
              width: double.infinity,
              height: compact ? 98 : 136,
              child: CustomPaint(painter: _StarPath(round, v, false)),
            ),
          ),
        ),
      ),
      actions([
        chip(
          round.ready ? Icons.check_circle_outline : Icons.bubble_chart_rounded,
          round.ready
              ? 'All votes received'
              : 'Waiting for ${round.missing.join(', ')}',
          round.ready ? mint : ice,
        ),
        if (round.away.isNotEmpty)
          copy('Phone offline · team ${round.away.join(', ')}', size: 13),
      ]),
    ]);
  }
}

class _StarPath extends CustomPainter {
  final Participation round;
  final double v;
  final bool halo;
  _StarPath(this.round, this.v, this.halo);
  @override
  void paint(Canvas c, Size s) {
    final mid =
        s.center(Offset.zero) -
        (halo ? Offset(0, s.height * .075) : Offset.zero);
    final n = round.size;
    final points = <Offset>[];
    final radius = math.min(s.width * .445, s.height * .342) * (.44 + .56 * v);
    final angle = -math.pi * .87 + v * .35;
    for (int i = 0; i < n; i++) {
      final x = i / (n - 1);
      final a = math.pi * 2 * i / n + angle;
      final y = math.sin(i * 2.21 + .8) * .21 + .41;
      points.add(
        halo
            ? mid + Offset(math.cos(a), math.sin(a)) * radius
            : Offset(
                n == 2 ? s.width * (.17 + .66 * x) : 17 + x * (s.width - 34),
                s.height * (n == 2 ? 0.39 : y),
              ),
      );
    }
    if (!halo) {
      c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = ui.Gradient.radial(mid, s.width * .54, [
            const Color(0x211384cc),
            Colors.transparent,
          ]),
      );
      for (int i = 0; i < 55; i++) {
        c.drawCircle(
          Offset((i * .613 % 1) * s.width, (i * i * .317 % 1) * s.height),
          i % 8 == 0 ? 1 : .55,
          Paint()..color = const Color(0x6eb6c5e0),
        );
      }
    }
    final path = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (int i = 1; i <= n; i++) {
      if (i == n && !halo) break;
      final yes = round.lit.contains(i) && round.lit.contains(i % n + 1);
      final a = points[i - 1], b = points[i % n];
      if (halo) {
        final orbit = Rect.fromCircle(center: mid, radius: radius);
        final start = angle + 2 * math.pi * (i - 1) / n;
        c.drawArc(
          orbit,
          start,
          2 * math.pi / n,
          false,
          path..color = const Color(0x58a1c6fc),
        );
        if (round.lit.contains(i)) {
          c.drawArc(
            orbit,
            start,
            v * 2 * math.pi / n,
            false,
            path..color = gold.withValues(alpha: .72),
          );
        }
        continue;
      }
      if (n == 2) {
        // The two stars light the wings of the Firefly mark.
        final hub = Offset(mid.dx, s.height * .43);
        for (int j = 0; j < 2; j++) {
          final lit = round.lit.contains(j + 1);
          final side = j == 0 ? -1.0 : 1.0;
          final wing = points[j];
          final tip = hub + Offset(side * s.width * .22, s.height * .26);
          final upper = hub + Offset(side * s.width * .19, -s.height * .31);
          final inner = hub + Offset(side * s.width * .07, -s.height * .19);
          final wingPath = Path()
            ..moveTo(hub.dx, hub.dy)
            ..lineTo(inner.dx, inner.dy)
            ..lineTo(upper.dx, upper.dy)
            ..lineTo(wing.dx, wing.dy)
            ..lineTo(hub.dx, hub.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(wing.dx, wing.dy);
          final color = lit ? gold : ice;
          c.drawPath(
            wingPath,
            path..color = color.withValues(alpha: lit ? 0.35 + v * .48 : .29),
          );
          for (final pin in [upper, inner, tip]) {
            c.drawCircle(
              pin,
              2,
              Paint()..color = color.withValues(alpha: lit ? 1 : .45),
            );
          }
        }
        c.drawCircle(
          hub,
          16,
          Paint()
            ..shader = ui.Gradient.radial(hub, 16, [
              round.ready ? gold : ice,
              Colors.transparent,
            ]),
        );
        c.drawCircle(hub, 3, Paint()..color = paper);
        continue;
      }
      c.drawLine(a, b, path..color = const Color(0x35a1c6fc));
      if (yes) {
        c.drawLine(
          a,
          Offset.lerp(a, b, v)!,
          path..color = gold.withValues(alpha: .8),
        );
      }
    }
    for (int i = 0; i < n; i++) {
      final p = points[i], lit = round.lit.contains(i + 1);
      final col = lit
          ? gold
          : round.away.contains(i + 1)
          ? muted
          : ice;
      if (lit) {
        final r = 14 + v * 11;
        c.drawCircle(
          p,
          r,
          Paint()
            ..shader = ui.Gradient.radial(p, r, [
              gold.withValues(alpha: .64),
              Colors.transparent,
            ]),
        );
        if (!halo) {
          c.drawCircle(
            p,
            6 + v * 20,
            path..color = gold.withValues(alpha: 1 - v),
          );
        }
        final star = Path();
        for (int k = 0; k < 8; k++) {
          final t = k * math.pi / 4;
          final q =
              p +
              Offset(math.cos(t), math.sin(t)) *
                  (k.isEven ? 9 : 3) *
                  (.5 + v * .65);
          if (k == 0) {
            star.moveTo(q.dx, q.dy);
          } else {
            star.lineTo(q.dx, q.dy);
          }
        }
        c.drawPath(star, Paint()..color = paper);
      } else {
        c.drawCircle(p, 5, path..color = col.withValues(alpha: .65));
        c.drawCircle(p, 1.5, Paint()..color = col);
      }
      if (!halo) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: face(12, color: col, weight: 760),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, p + Offset(-tp.width / 2, 13));
        tp.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_StarPath old) => old.round != round || old.v != v;
}

Future<void> endClass(BuildContext context, Flight app) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: title('End this class?', size: 24),
      content: const Text(
        'This deletes the live room, including reports, votes and the summary. Everyone will return home.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Keep class open'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('End and delete'),
        ),
      ],
    ),
  );
  if (yes == true) await app.closeRoom();
}

Widget endButton(BuildContext context, Flight app) => TextButton.icon(
  icon: const Icon(Icons.stop_circle_outlined),
  label: const Text('End class'),
  onPressed: () => endClass(context, app),
);

class Intervention extends StatelessWidget {
  final Flight app;
  final Json plan;
  const Intervention(this.app, this.plan, {super.key});
  @override
  Widget build(BuildContext context) {
    final revision = app.room['rev'];
    return box(
      stack([
        tag('Flight director  /  Built-in watch', color: gold),
        small,
        title(
          plan['team'] == null
              ? 'Check a reading'
              : 'Check on Team ${plan['team']}',
          size: 24,
        ),
        small,
        copy(plan['observation'], color: paper),
        small,
        for (final String text in plan['steps']) copy(text, size: 14),
        gap,
        actions([
          action(plan['button'], () async {
            if (plan['team'] != null) {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: title(
                    'Is Team ${plan['team']} unavailable?',
                    size: 23,
                  ),
                  content: Text(
                    'This replaces their unfinished tickets and excuses their vote. Accepted results stay in the room.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Confirm transfer'),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
            }
            await app.send(
              'approve',
              [
                revision,
                plan['intent'],
                plan['topic'],
                plan['teams'].join(','),
                approvalStamp(plan),
              ].join('|'),
            );
          }, icon: Icons.task_alt),
          if (plan['team'] != null)
            TextButton(
              onPressed: () => app.send('wait', ''),
              child: const Text('Give them 90 s'),
            ),
        ]),
      ]),
      border: gold.withValues(alpha: .58),
      color: const Color(0xff1c263b),
    );
  }
}

Future<void> recordPrediction(BuildContext context, Flight app) async {
  final r = Participation(app.room);
  final offline = (app.room['offlineVotes'] as List?) ?? [];
  int? team;
  int? pick;
  final result = await showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, update) => AlertDialog(
        title: title('Record a prediction', size: 23),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 430,
            child: stack([
              copy(
                'Ask the team for their planet. A vote from their phone takes priority.',
              ),
              small,
              actions([
                for (int i = 1; i <= r.size; i++)
                  if (!r.lit.contains(i) || offline.contains(i))
                    ChoiceChip(
                      selected: team == i,
                      onSelected: (_) => update(() {
                        team = i;
                        pick = null;
                      }),
                      label: Text('Team $i'),
                    ),
              ]),
              PlanetRow(
                choice: pick,
                clues: false,
                pick: (i) => update(() => pick = i),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: team == null || pick == null
                ? null
                : () => Navigator.pop(c, '$team.$pick'),
            child: const Text('Light star'),
          ),
        ],
      ),
    ),
  );
  if (result != null) await app.send('record', result);
}
