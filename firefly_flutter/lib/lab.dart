part of 'main.dart';

class Lab extends StatefulWidget {
  final Flight app;
  const Lab(this.app, {super.key});
  @override
  State<Lab> createState() => _LabState();
}

class _LabState extends State<Lab>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Flight get app => widget.app;
  late final Json job = app.job!;
  late final bool gravity = job['kind'] == 'gravity';
  late final int signal = job['signal'];
  late final AnimationController clock;
  final votes = [0, 0, 0, 0];
  int frame = 0;
  bool started = false;
  double angle = -1;
  int get total => votes.reduce((a, b) => a + b);
  bool get complete => gravity ? clock.isCompleted : frame == 2;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    clock = AnimationController(
      vsync: this,
      duration: Duration(seconds: gravity ? signal : 1),
    );
    clock.addStatusListener((s) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && clock.isAnimating) {
      clock.stop();
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clock.dispose();
    super.dispose();
  }

  Future<void> submit(int reading) async {
    final packet = Packet.report(job, reading, votes);
    if (app.manual) {
      await Local.save('lastReturn', packet);
      if (mounted) {
        await displayCode(
          context,
          'Team ${job['owner']} · Result',
          packet,
          'Show this code to your teacher. Saved on this device.',
        );
      }
      if (mounted) app.go('offline');
    } else {
      await app.collect(packet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = app.tr;
    final color = gravity ? gold : ice;
    return Scene(
      app,
      Split(
        stack([
          tag(
            app.manual
                ? 'Offline · Team ${job['owner']}'
                : app.solo
                ? 'Solo mission   /   ${gravity ? '01' : '02'} of 02'
                : 'Team ${job['owner']}   /   Trial ${job['attempt']}',
            color: color,
          ),
          small,
          title(
            gravity
                ? tr('Gravity lab', 'गुरुत्व प्रयोग')
                : tr('Orbit lab', 'कक्षा प्रयोग'),
            size: 43,
          ),
          small,
          gap,
          box(
            stack([
              Row(
                children: [
                  tag(
                    gravity
                        ? '${25 + 25 * (job['id'] as int)} g  ·  5°'
                        : tr(
                            'Sector ${job['id'] ~/ 2}',
                            'क्षेत्र ${job['id'] ~/ 2}',
                          ),
                    color: color,
                  ),
                  const Spacer(),
                  copy(
                    gravity
                        ? '25 cm'
                        : tr(
                            'Frame ${frame + 1} / 3',
                            'चित्र ${frame + 1} / 3',
                          ),
                  ),
                ],
              ),
              if (gravity) ...[
                GestureDetector(
                  onHorizontalDragUpdate: started
                      ? null
                      : (d) => setState(
                          () => angle = (angle + d.delta.dx / 50).clamp(-1, 1),
                        ),
                  onHorizontalDragEnd: started ? null : (_) => run(),
                  child: AnimatedBuilder(
                    animation: clock,
                    builder: (ctx, _) => SizedBox(
                      height: 220,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _Pendulum(
                          clock.value,
                          angle,
                          MediaQuery.disableAnimationsOf(ctx),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: clock,
                  builder: (ctx, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      title(
                        '${(clock.value * signal).floor()} s',
                        size: 33,
                        color: ice,
                      ),
                      copy('${(clock.value * 5).floor()} / 5 swings'),
                    ],
                  ),
                ),
                small,
                copy(
                  tr(
                    'Motion enlarged for visibility.',
                    'गति को बड़ा करके दिखाया गया है।',
                  ),
                  size: 12,
                ),
                gap,
              ] else ...[
                SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: frame.toDouble()),
                    duration: Duration(
                      milliseconds: MediaQuery.disableAnimationsOf(context)
                          ? 0
                          : 530,
                    ),
                    builder: (_, v, child) =>
                        CustomPaint(painter: _Scope(v, signal == 1, job['id'])),
                  ),
                ),
                Center(
                  child: copy(
                    '${signal == 1 ? [28, 50, 72][frame] : 28}% horizontal · 42% vertical',
                    size: 13,
                  ),
                ),
                gap,
              ],
            ], align: CrossAxisAlignment.stretch),
            color: const Color(0x85061b22),
          ),
        ]),
        stack([
          FieldSheet(
            stack([
              expeditionTag(
                gravity ? tr('Operator', 'संचालक') : tr('Observer', 'प्रेक्षक'),
              ),
              gap,
              title(
                gravity
                    ? tr('Time five swings', 'पाँच दोलन मापें')
                    : tr('What moved?', 'क्या बदला?'),
                size: 30,
              ),
              small,
              copy(
                gravity
                    ? tr(
                        'Time five full swings of a 25 cm pendulum. The clock rounds to whole seconds.',
                        '25 सेमी के लोलक के पाँच दोलनों का समय देखें। घड़ी पूरे सेकंड दिखाती है।',
                      )
                    : tr(
                        'Compare three frames. Look for a point of light that moves against the fixed stars.',
                        'तीनों चित्रों में देखें कि क्या कोई बिंदु तारों के बीच चल रहा है।',
                      ),
              ),

              gap,
              if (gravity) ...[
                AnimatedBuilder(
                  animation: clock,
                  builder: (_, _) => LinearProgressIndicator(
                    value: clock.value,
                    color: ink,
                    backgroundColor: const Color(0x33243632),
                  ),
                ),
                gap,
                if (!complete)
                  action(
                    !started
                        ? tr('Release pendulum', 'लोलक छोड़ें')
                        : clock.isAnimating
                        ? tr('Pause', 'रोकें')
                        : tr('Resume', 'जारी रखें'),
                    run,
                    icon: clock.isAnimating
                        ? Icons.pause
                        : Icons.play_arrow_rounded,
                    tint: color,
                    wide: true,
                  ),
              ] else ...[
                actions([
                  IconButton(
                    tooltip: 'Previous exposure',
                    onPressed: frame > 0 ? () => setState(() => frame--) : null,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  if (!complete)
                    action(
                      tr('Next frame', 'अगला चित्र'),
                      () => setState(() => frame++),
                      icon: Icons.arrow_forward,
                      tint: lilac,
                    ),
                  if (complete) tag('Survey complete', color: mint),
                ]),
              ],
              if (complete) ...[
                gap,
                if (gravity)
                  action(
                    tr('Send reading · $signal s', 'समय भेजें · $signal सेकंड'),
                    () => submit(signal),
                    icon: Icons.arrow_forward,
                    wide: true,
                  )
                else
                  actions([
                    action(
                      tr('Moving object', 'चलती वस्तु'),
                      () => submit(1),
                      icon: Icons.motion_photos_on,
                    ),
                    action(
                      tr('No movement', 'स्थिर'),
                      () => submit(0),
                      secondary: true,
                    ),
                  ]),
                TextButton.icon(
                  onPressed: () => setState(() {
                    clock.reset();
                    frame = 0;
                    started = false;
                  }),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Repeat observation'),
                ),
              ],
            ], align: CrossAxisAlignment.stretch),
          ),
          gap,
          box(
            stack([
              tag(tr('Field guide', 'ग्रह सूची'), color: gold),
              small,
              title(tr('Which world fits?', 'कौन सा ग्रह?'), size: 25),
              small,
              copy(
                tr(
                  'Compare the clock and moon clues. Tap a world to add a prediction.',
                  'समय और उपग्रह की तुलना करें। अनुमान दर्ज करने के लिए ग्रह चुनें।',
                ),
              ),
              PlanetRow(
                choice: votes.indexWhere((v) => v > 0),
                pick: (index) => setState(() {
                  if (total >= job['members']) votes.fillRange(0, 4, 0);
                  votes[index]++;
                }),
              ),
              if (total > 0)
                copy(
                  [
                    for (final w in worlds)
                      if (votes[w.index] > 0) '${w.label} × ${votes[w.index]}',
                  ].join('    '),
                  color: paper,
                ),
              Row(
                children: [
                  Expanded(
                    child: copy(
                      '$total of ${job['members']} predictions',
                      size: 13,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => votes.fillRange(0, 4, 0)),
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const Divider(color: line),
              small,
              copy(
                gravity
                    ? 'A longer swing suggests weaker gravity. The same length lets us compare measurements.'
                    : 'A moving trace indicates a moon. An empty sector only rules out a moon after the whole sky is covered.',
                size: 14,
              ),
            ]),
          ),
          if (!app.manual || !complete) ...[
            small,
            TextButton.icon(
              onPressed: () => submit(-1),
              icon: const Icon(Icons.report_outlined),
              label: const Text('Report an incomplete capture'),
            ),
          ],
        ]),
      ),
      limit: 1070,
    );
  }

  void run() {
    setState(() {
      if (!started) {
        started = true;
        angle = angle >= 0 ? 1 : -1;
      }
      if (clock.isAnimating) {
        clock.stop();
      } else {
        clock.forward();
      }
    });
  }
}

class _Pendulum extends CustomPainter {
  final double t, angle;
  final bool reduce;
  _Pendulum(this.t, this.angle, this.reduce);
  @override
  void paint(Canvas c, Size s) {
    final pivot = Offset(s.width / 2, 26);
    final len = math.min(156.0, s.width * .55);
    Offset at(double theta) =>
        pivot + Offset(math.sin(theta), math.cos(theta)) * len;
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    for (int i = -10; i <= 10; i++) {
      final dir = at(i * .065);
      c.drawLine(dir, dir + (dir - pivot) * (i % 5 == 0 ? .07 : .035), stroke);
    }
    for (final a in [-.62, 0.0, .62]) {
      c.drawLine(pivot, at(a), stroke);
    }
    c.drawArc(
      Rect.fromCircle(center: pivot, radius: len),
      math.pi / 2 - .65,
      1.30,
      false,
      stroke..strokeWidth = 2,
    );
    final point = at(angle * .62 * (reduce ? 1 : math.cos(10 * math.pi * t)));
    c.drawLine(
      pivot,
      point,
      Paint()
        ..color = gold
        ..strokeWidth = 2,
    );
    c.drawCircle(pivot, 6, Paint()..color = paper);
    c.drawCircle(
      point,
      42,
      Paint()
        ..shader = ui.Gradient.radial(point, 42, [
          flare.withValues(alpha: .32),
          Colors.transparent,
        ]),
    );
    drawWorld(c, point, 19);
  }

  @override
  bool shouldRepaint(_Pendulum old) =>
      old.t != t || old.angle != angle || old.reduce != reduce;
}

class _Scope extends CustomPainter {
  final double frame;
  final bool detected;
  final int seed;
  _Scope(this.frame, this.detected, this.seed);
  @override
  void paint(Canvas canvas, Size s) {
    final center = s.center(Offset.zero);
    final radius = math.min(s.width / 2, 101.0);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = line;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(center, radius, [
          const Color(0xff10353c),
          ink,
        ]),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    final rand = math.Random(seed);
    for (int i = 0; i < 128; i++) {
      final p =
          center +
          Offset(rand.nextDouble() * 2 - 1, rand.nextDouble() * 2 - 1) * radius;
      canvas.drawCircle(
        p,
        rand.nextDouble() * 1.45,
        Paint()..color = paper.withValues(alpha: rand.nextDouble() * .82 + .16),
      );
    }
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * i / 3, stroke);
    }
    for (final axis in [Offset(radius, 0), Offset(0, radius)]) {
      canvas.drawLine(center - axis, center + axis, stroke);
    }
    final point =
        center + Offset(((detected ? frame : 0) - 1) * .44, -.16) * radius;
    canvas.drawCircle(
      point,
      22,
      Paint()
        ..shader = ui.Gradient.radial(point, 22, [
          gold.withValues(alpha: .7),
          Colors.transparent,
        ]),
    );
    canvas.drawCircle(point, 4, Paint()..color = gold);
    canvas.drawCircle(point, 10, stroke..color = gold);
    canvas.restore();
    canvas.drawCircle(
      center,
      radius,
      stroke
        ..color = lilac
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_Scope old) =>
      old.frame != frame || old.detected != detected || seed != old.seed;
}
