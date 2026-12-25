part of 'main.dart';

const ink = Color(0xff04171d),
    panel = Color(0xff0a272c),
    paper = Color(0xfffff1d5),
    muted = Color(0xffb4c9c4),
    gold = Color(0xffffb459),
    ice = Color(0xff91daca),
    lilac = Color(0xffd2bcff),
    mint = Color(0xff7cd9bb),
    line = Color(0x40b4dbca);
const gap = SizedBox(height: 16),
    small = SizedBox(height: 8),
    space = SizedBox(width: 12);
TextStyle face(
  double size, {
  Color color = paper,
  bool display = false,
  int weight = 500,
  double? height,
  double? tracking,
}) => TextStyle(
  fontFamily: display ? 'Bricolage' : 'DM Sans',
  fontFamilyFallback: const ['Hindi'],
  fontSize: size,
  color: color,
  height: height ?? (display ? 1.08 : 1.38),
  letterSpacing: tracking ?? (display ? -size * .012 : 0),
  fontVariations: [ui.FontVariation('wght', weight.toDouble())],
);
Widget title(String text, {double size = 35, Color color = paper}) => Builder(
  builder: (c) => Text(
    text,
    style: face(size, display: true, weight: 790, color: printTone(c, color)),
  ),
);
Widget copy(String text, {Color color = muted, double size = 15}) => Builder(
  builder: (c) => Text(text, style: face(size, color: printTone(c, color))),
);
Widget tag(String text, {Color color = gold}) => Builder(
  builder: (c) => Text(
    text.toUpperCase(),
    style: face(11.5, color: printTone(c, color), weight: 760, tracking: 1.55),
  ),
);
Widget box(
  Widget child, {
  Color? color,
  Color border = line,
  double pad = 16,
}) => Container(
  padding: EdgeInsets.all(pad),
  decoration: BoxDecoration(
    color: color ?? panel.withValues(alpha: .9),
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: border),
  ),
  child: child,
);
Widget stack(
  List<Widget> children, {
  CrossAxisAlignment align = CrossAxisAlignment.start,
}) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: align,
  children: children,
);
Widget action(
  String label,
  VoidCallback? run, {
  IconData? icon,
  bool secondary = false,
  Color tint = flare,
  bool wide = false,
}) {
  return Builder(
    builder: (c) {
      final printed = onStock(c);
      final button = FilledButton.icon(
        onPressed: run,
        icon: icon == null ? null : Icon(icon, size: 17),
        label: Text(
          label,
          textAlign: TextAlign.center,
          style: face(
            13.5,
            weight: 680,
            color: run == null
                ? muted
                : printed
                ? (secondary ? ink : paper)
                : secondary
                ? paper
                : ink,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: printed
              ? (secondary ? const Color(0x11041b20) : ink)
              : secondary
              ? const Color(0x6610343b)
              : tint,
          foregroundColor: printed
              ? (secondary ? ink : paper)
              : secondary
              ? paper
              : ink,
          disabledBackgroundColor: panel,
          side: secondary
              ? BorderSide(color: printed ? const Color(0x55041b20) : line)
              : null,
          minimumSize: Size(wide ? double.infinity : 0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        ),
      );
      return MotionTarget(enabled: run != null, child: button);
    },
  );
}

Widget actions(List<Widget> children) => Wrap(
  spacing: 8,
  runSpacing: 4,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: children,
);

class Header extends StatelessWidget {
  final Flight app;
  final bool home;
  final Widget? navigation;
  const Header(this.app, {super.key, this.home = false, this.navigation});
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Row(
      children: [
        if (!home)
          IconButton(
            onPressed: app.back,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        if (home || w > 470) ...[
          const SizedBox.square(
            dimension: 36,
            child: CustomPaint(painter: Mark()),
          ),
          const SizedBox(width: 10),
          title('Firefly', size: 27),
        ],
        const Spacer(),
        if (navigation != null) ...[
          Flexible(flex: 4, child: navigation!),
          const Spacer(),
        ],
        if (app.saved && home && w >= 610)
          TextButton.icon(
            onPressed: app.resume,
            icon: const Icon(Icons.history),
            label: const Text('Resume'),
          ),
        if (home || app.page == 'lab' || app.page == 'offline')
          TextButton(
            onPressed: app.language,
            child: Text(
              app.hindi ? 'EN' : 'हिन्दी',
              style: face(16, weight: 650),
            ),
          ),
        IconButton(
          onPressed: app.contrast,
          tooltip: app.bright ? 'Night mode' : 'High contrast',
          icon: Icon(
            app.bright ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            color: paper,
            size: 22,
          ),
        ),
        IconButton(
          tooltip: 'Mission guide',
          onPressed: () => guide(context, app),
          icon: const Icon(Icons.help_outline_rounded, size: 23),
        ),
      ],
    );
  }
}

void guide(BuildContext context, Flight app) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: panel,
      title: title('Mission guide', size: 28),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: stack([
            tag('Gravity lab'),
            small,
            copy(
              app.tr(
                'Release a 25 cm pendulum. Five swings take 8 seconds on Mercury and Mars, or 5 on Earth and Venus. Our simulated clock rounds to whole seconds.',
                '25 सेमी का लोलक छोड़ें। पाँच दोलन बुध और मंगल पर 8 सेकंड और पृथ्वी और शुक्र पर 5 सेकंड लेते हैं।',
              ),
            ),
            gap,
            tag('Orbit lab', color: lilac),
            small,
            copy(
              app.tr(
                'Compare three exposures. A moving object means a moon. Only Earth and Mars have moons. Check every sector before ruling them out.',
                'तीन चित्र देखें। चलती हुई वस्तु उपग्रह का संकेत है। केवल पृथ्वी और मंगल के उपग्रह हैं। सभी क्षेत्रों की जाँच करें।',
              ),
            ),
            gap,
            tag('Classroom', color: gold),
            small,
            copy(
              'Host a class, share your room code and assign one team per device. Keep the teacher online. Offline teams can scan a QR in the installed Android app, then show the result to the teacher.',
            ),
            gap,
            tag('Final constellation', color: gold),
            small,
            copy(
              'Vote privately after both clues are in. Each team lights one star. Teachers can record offline votes, confirm an early reveal or end the room. Use the two-screen demo to try both roles.',
            ),
            gap,
            copy(
              'The mission uses an ideal pendulum and a simulated moon survey. An empty sector alone cannot rule out a moon.',
            ),
            gap,
            actions([
              for (final link in {
                'Watch demo': '/releases/latest/download/Firefly-Demo.mp4',
                'Get Android app':
                    '/releases/latest/download/Firefly-Android.apk',
                'Project & credits': '#readme',
              }.entries)
                TextButton.icon(
                  onPressed: () async {
                    final url = Uri.parse(
                      link.key == 'Watch demo'
                          ? 'https://pjb1906.github.io/firefly/'
                          : 'https://github.com/PJB1906/firefly${link.value}',
                    );
                    if (!await launchUrl(
                      url,
                      mode: LaunchMode.externalApplication,
                    )) {
                      notice('Open the Firefly release on GitHub.');
                    }
                  },
                  label: Text(link.key),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                ),
            ]),
          ]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

class Scene extends StatelessWidget {
  final Flight app;
  final Widget child;
  final double limit;
  final Widget? navigation;
  const Scene(
    this.app,
    this.child, {
    super.key,
    this.navigation,
    this.limit = 1120,
  });
  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 680;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!app.bright) ...[
          const ExpeditionSky(),
          if (!narrow && app.page != 'board' && app.page != 'showcase')
            const Motes(),
        ],
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: narrow ? 10 : 34,
                  vertical: 9,
                ),
                child: Header(app, navigation: navigation),
              ),
              const Divider(height: 1, color: line),
              if (app.page == 'board' &&
                  (app.disconnected || app.queue.isNotEmpty))
                Material(
                  color: panel,
                  child: ListTile(
                    leading: const Icon(Icons.cloud_off),
                    title: Text('${app.queue.length} pending · Reconnecting'),
                    trailing: TextButton(
                      onPressed: app.refresh,
                      child: const Text('Retry'),
                    ),
                  ),
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (ctx, c) => SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: narrow ? 16 : 32,
                      vertical: 18,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: limit,
                          minHeight: math.max(0, c.maxHeight - 36),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [child],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class Split extends StatelessWidget {
  final Widget left, right;
  const Split(this.left, this.right, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxWidth < 810
        ? stack([left, gap, right], align: CrossAxisAlignment.stretch)
        : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 6, child: left),
              const SizedBox(width: 28),
              Expanded(flex: 5, child: right),
            ],
          ),
  );
}

class Mark extends CustomPainter {
  const Mark();
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 40);
    c.translate(20, 19);
    c.rotate(.48);
    final light = Paint()..color = gold;
    c.drawCircle(
      const Offset(0, 10),
      15,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(0, 10), 15, [
          gold.withValues(alpha: .55),
          Colors.transparent,
        ]),
    );
    for (final sign in [-1, 1]) {
      c.save();
      c.scale(sign.toDouble(), 1);
      c.drawPath(
        Path()
          ..moveTo(3, 2)
          ..cubicTo(4, -17, 23, -21, 17, -8)
          ..quadraticBezierTo(14, -2, 3, 2),
        Paint()..color = paper,
      );
      c.drawPath(
        Path()
          ..moveTo(5, 4)
          ..quadraticBezierTo(18, -3, 17, 6)
          ..quadraticBezierTo(16, 11, 5, 4),
        light,
      );
      c.restore();
    }
    c.drawCircle(const Offset(0, -7), 3.2, light);
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, 9), width: 7, height: 15),
      light,
    );
  }

  @override
  bool shouldRepaint(Mark old) => false;
}

class Motes extends StatefulWidget {
  const Motes({super.key});
  @override
  State<Motes> createState() => _MotesState();
}

class _MotesState extends State<Motes> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();
  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? const SizedBox.shrink()
      : IgnorePointer(
          child: RepaintBoundary(child: CustomPaint(painter: _Lights(clock))),
        );
}

class _Lights extends CustomPainter {
  final Animation<double> clock;
  _Lights(this.clock) : super(repaint: clock);
  @override
  void paint(Canvas c, Size s) {
    final rnd = math.Random(8);
    for (int i = 0; i < 64; i++) {
      final phase = rnd.nextDouble() * math.pi * 2;
      final time = clock.value * math.pi * 2 + phase;
      final p = Offset(
        s.width * rnd.nextDouble() + math.cos(time) * 24,
        s.height * (1 - math.pow(rnd.nextDouble(), 2) * .84) +
            math.sin(time * 2) * 28,
      );
      final a = .52 + .44 * math.sin(time * 3);
      final r = rnd.nextDouble() * 1.9 + .45;
      c.drawCircle(
        p,
        r * 5,
        Paint()
          ..shader = ui.Gradient.radial(p, r * 5, [
            gold.withValues(alpha: a * .48),
            Colors.transparent,
          ]),
      );
      c.drawCircle(p, r, Paint()..color = gold.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(_Lights old) => false;
}

// Keep hit bounds and the child's gesture recognizers unchanged.
class MotionTarget extends StatefulWidget {
  const MotionTarget({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<MotionTarget> createState() => _MotionTargetState();
}

class _MotionTargetState extends State<MotionTarget> {
  bool hover = false, down = false;
  void release(PointerEvent _) {
    if (down) setState(() => down = false);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !MediaQuery.disableAnimationsOf(context);
    final pressed = active && down;
    final lift = active && hover && !down;
    final duration = Duration(milliseconds: active ? (pressed ? 75 : 180) : 0);
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() {
        hover = false;
        down = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => down = true),
        onPointerUp: release,
        onPointerCancel: release,
        child: AnimatedSlide(
          offset: Offset(0, lift ? -.028 : 0),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedScale(
            scale: pressed ? 0.975 : 1,
            duration: duration,
            curve: Curves.easeOutCubic,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// Animate only the incoming view. Retaining an outgoing classroom would
// leave it subscribed to the next room's mutable state.
class MissionEntrance extends StatelessWidget {
  const MissionEntrance({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1.0 : 0.0, end: 1.0),
      duration: Duration(milliseconds: still ? 0 : 300),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, t, view) => Opacity(
        opacity: still ? 1 : .35 + .65 * t,
        child: Transform.translate(
          offset: Offset(0, still ? 0 : 14 * (1 - t)),
          child: view,
        ),
      ),
    );
  }
}
