part of 'main.dart';

class Landfall extends StatefulWidget {
  final World world;
  final VoidCallback done;
  final Participation? round;
  const Landfall(this.world, this.done, {super.key, this.round});
  @override
  State<Landfall> createState() => _LandfallState();
}

class _LandfallState extends State<Landfall>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3950),
  );
  @override
  void initState() {
    super.initState();
    clock.forward().whenComplete(() {
      if (mounted) widget.done();
    });
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    final size = math.min(window.width * .8, window.height * .63);
    final tint = worldColors[widget.world.index];
    return ColoredBox(
      color: ink,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ExpeditionSky(),
          CustomPaint(painter: _Arrival(clock, tint)),
          AnimatedBuilder(
            animation: clock,
            child: widget.world == World.earth
                ? Image.asset(
                    'assets/homecoming.webp',
                    fit: BoxFit.cover,
                    width: window.width * 1.12,
                    height: window.height * 1.1,
                    alignment: const Alignment(.98, -.3),
                  )
                : Globe(widget.world, size, turn: true),
            builder: (_, globe) {
              final t = clock.value;
              final v = const Interval(
                .06,
                .62,
                curve: Curves.easeOutCubic,
              ).transform(t);
              final text = const Interval(
                .35,
                .65,
                curve: Curves.easeOutCubic,
              ).transform(t);
              return Opacity(
                opacity: 1 - const Interval(.89, 1).transform(t),
                child: Stack(
                  children: [
                    Align(
                      alignment: const Alignment(0, -.35),
                      child: Transform.scale(
                        scale: .09 + .85 * v + .08 * t,
                        child: Opacity(opacity: v, child: globe),
                      ),
                    ),
                    if (widget.world == World.earth)
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.transparent,
                                ink,
                              ],
                              stops: [0, .49, 1],
                            ),
                          ),
                        ),
                      ),
                    if (widget.round != null)
                      IgnorePointer(
                        child: CustomPaint(
                          size: window,
                          painter: _StarPath(widget.round!, v, true),
                        ),
                      ),
                    Align(
                      alignment: const Alignment(0, .73),
                      child: Opacity(
                        opacity: text,
                        child: Transform.translate(
                          offset: Offset(0, 28 * (1 - text)),
                          child: stack([
                            tag('Coordinates recovered', color: gold),
                            small,
                            title(
                              widget.world.label,
                              size: math.min(92, window.shortestSide * .15),
                            ),
                          ], align: CrossAxisAlignment.center),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton.icon(
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: widget.done,
                  label: const Text('Skip animation'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Arrival extends CustomPainter {
  final Animation<double> clock;
  final Color tint;
  _Arrival(this.clock, this.tint) : super(repaint: clock);
  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * .5, size.height * .44);
    final rand = math.Random(17);
    final t = clock.value;
    final speed =
        1 - const Interval(.12, .64, curve: Curves.easeOutCubic).transform(t);
    final brush = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 285; i++) {
      final a = rand.nextDouble() * math.pi * 2;
      final r = (rand.nextDouble() + t * (.25 + speed * .55)) % 1;
      final vector = Offset.fromDirection(a, r * r * size.longestSide);
      brush
        ..color = (i % 6 == 0 ? gold : paper).withValues(
          alpha: rand.nextDouble() * .78,
        )
        ..strokeWidth = .3 + rand.nextDouble() * 1.6;
      canvas.drawLine(
        origin + vector,
        origin + vector * (1.002 + .18 * speed),
        brush,
      );
    }
    final radius =
        size.shortestSide * (.03 + .75 * Curves.easeOutCubic.transform(t));
    canvas.drawCircle(
      origin,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(origin, radius, [
          tint.withValues(alpha: .62),
          Colors.transparent,
        ]),
    );
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      arc.color = tint.withValues(alpha: .32 * (1 - t));
      canvas.drawCircle(origin, radius * (.64 + i * .095), arc);
    }
  }

  @override
  bool shouldRepaint(_Arrival old) => clock != old.clock;
}
