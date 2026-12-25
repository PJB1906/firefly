part of 'main.dart';

const flare = Color(0xffff8847),
    stock = Color(0xffffedcd),
    rust = Color(0xff963810);
bool onStock(BuildContext c) =>
    c.dependOnInheritedWidgetOfExactType<_Stock>() != null;
Color printTone(BuildContext c, Color original) {
  if (!onStock(c)) return original;
  if (original == paper) return ink;
  if (original == muted) return const Color(0xff365153);
  if (original == gold || original == flare || original == coral) return rust;
  return const Color(0xff105b55);
}

class _Stock extends InheritedWidget {
  const _Stock({required super.child});
  @override
  bool updateShouldNotify(_Stock old) => false;
}

class FieldSheet extends StatelessWidget {
  final Widget child;
  const FieldSheet(this.child, {super.key});
  @override
  Widget build(BuildContext context) => _Stock(
    child: Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.light(
          primary: rust,
          onSurface: ink,
          surface: stock,
          onSurfaceVariant: ink,
        ),
        dividerColor: const Color(0x44203c42),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0x1104171d),
          labelStyle: TextStyle(color: ink),
          counterStyle: TextStyle(color: ink),
          border: OutlineInputBorder(),
        ),
        textTheme: Theme.of(
          context,
        ).textTheme.apply(bodyColor: ink, displayColor: ink),
        iconTheme: const IconThemeData(color: ink),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: rust),
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: stock,
          borderRadius: BorderRadius.circular(5),
          image: const DecorationImage(
            image: AssetImage('assets/grain.webp'),
            repeat: ImageRepeat.repeat,
            fit: BoxFit.none,
            opacity: .075,
          ),
        ),
        child: CustomPaint(
          foregroundPainter: const _Perforations(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width < 600 ? 18 : 25,
              vertical: 24,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _Perforations extends CustomPainter {
  const _Perforations();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = ink.withValues(alpha: .7);
    for (double x = 7; x < s.width - 4; x += 11) {
      c.drawCircle(Offset(x, 6), 1.65, p);
      c.drawCircle(Offset(x, s.height - 6), 1.65, p);
    }
  }

  @override
  bool shouldRepaint(_Perforations old) => false;
}

Widget expeditionTag(String text) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Transform(
      transform: Matrix4.skewX(-.42),
      child: Row(
        children: [
          for (int i = 0; i < 3; i++)
            Container(
              width: 6,
              height: 12,
              color: flare,
              margin: const EdgeInsets.only(left: 4),
            ),
        ],
      ),
    ),
    space,
    Flexible(child: tag(text, color: gold)),
  ],
);

class ExpeditionSky extends StatelessWidget {
  const ExpeditionSky({super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: const _Dust(),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/grain.webp'),
            repeat: ImageRepeat.repeat,
            fit: BoxFit.none,
            opacity: .055,
          ),
        ),
      ),
    ),
  );
}

class _Dust extends CustomPainter {
  const _Dust();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-.38, .1),
        radius: .74,
        colors: [Color(0xff0e3438), ink],
      ).createShader(Offset.zero & s);
    c.drawRect(Offset.zero & s, p);
    final rnd = math.Random(34);
    p.shader = null;
    for (int i = 0; i < 150; i++) {
      p.color = paper.withValues(alpha: .08 + rnd.nextDouble() * .35);
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        rnd.nextDouble() * 1.25,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Dust old) => false;
}

void drawWorld(Canvas c, Offset mid, double r) {
  c.save();
  c.translate(mid.dx, mid.dy);
  c.rotate(-.34);
  final disk = Rect.fromCircle(center: Offset.zero, radius: r);
  c.clipPath(Path()..addOval(disk));
  c.drawColor(flare, BlendMode.srcOver);
  final paint = Paint()..style = PaintingStyle.stroke;
  for (int i = 0; i < 35; i++) {
    final y = r * (i / 17 - 1), bend = r * .13 * math.sin(i / 5);
    paint
      ..strokeWidth = r * (i % 3 + 1) / 50
      ..color = [
        const Color(0xffd54c27),
        const Color(0xffffb751),
        const Color(0xffeb6738),
      ][i % 3];
    c.drawPath(
      Path()
        ..moveTo(-r, y)
        ..cubicTo(-r * .32, y + bend, r * .38, y - bend, r, y - r * .03),
      paint,
    );
  }
  c.drawRect(
    disk,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-.3, -.5),
        radius: .88,
        colors: [Color(0x55ffdf9e), Colors.transparent, Color(0xcc311927)],
        stops: [0, .4, 1],
      ).createShader(disk),
  );
  c.restore();
}

class RadioTrace extends StatefulWidget {
  final bool active;
  const RadioTrace({super.key, this.active = false});
  @override
  State<RadioTrace> createState() => _RadioTrace();
}

class _RadioTrace extends State<RadioTrace>
    with SingleTickerProviderStateMixin {
  late final wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      wave.stop();
    } else if (!wave.isAnimating) {
      wave.repeat();
    }
  }

  @override
  void dispose() {
    wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size(double.infinity, widget.active ? 68 : 38),
      painter: _Radio(wave, widget.active),
    ),
  );
}

class _Radio extends CustomPainter {
  final Animation<double> wave;
  final bool active;
  _Radio(this.wave, this.active) : super(repaint: wave);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = flare;
    for (double x = 2; x < s.width; x += 6) {
      final angle = wave.value * math.pi * 2;
      final h =
          1 +
          s.height *
              .42 *
              math.sin(x / s.width * math.pi) *
              (math.sin(x * .4 + angle) *
                      math.cos(x * .06 + (active ? 2 : 1) * angle))
                  .abs();
      c.drawLine(Offset(x, s.height / 2 - h), Offset(x, s.height / 2 + h), p);
    }
  }

  @override
  bool shouldRepaint(_Radio old) => old.active != active;
}

class SampleRack extends StatelessWidget {
  final Json samples;
  final String? odd;
  const SampleRack(this.samples, this.odd, {super.key});
  @override
  Widget build(BuildContext c) => Row(
    children: [
      for (int i = 1; i <= 6; i++)
        Expanded(
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: samples.containsKey('$i') ? 1 : 0),
                duration: MediaQuery.disableAnimationsOf(c)
                    ? Duration.zero
                    : const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (_, level, _) => Container(
                  width: 29,
                  height: 64,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    border: Border.all(color: muted),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                  ),
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: level * 38,
                    decoration: BoxDecoration(
                      color: odd == '$i' ? flare : mint,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(13),
                      ),
                    ),
                  ),
                ),
              ),
              small,
              copy('T$i', size: 13, color: odd == '$i' ? flare : paper),
            ],
          ),
        ),
    ],
  );
}
