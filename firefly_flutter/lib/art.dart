part of 'main.dart';

const worldColors = [
  Color(0xffcfbdae),
  Color(0xffffc56d),
  ice,
  Color(0xffff956f),
];

class Globe extends StatefulWidget {
  final World world;
  final double size;
  final bool turn;
  const Globe(this.world, this.size, {this.turn = false, super.key});
  @override
  State<Globe> createState() => _GlobeState();
}

class _GlobeState extends State<Globe> with SingleTickerProviderStateMixin {
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 35),
  );
  ui.Image? texture;
  ImageStream? stream;
  late final listener = ImageStreamListener((image, sync) {
    final previous = texture;
    setState(() => texture = image.image);
    previous?.dispose();
  });
  void load() {
    stream?.removeListener(listener);
    stream = AssetImage(
      'assets/${widget.world.name}.jpg',
    ).resolve(createLocalImageConfiguration(context))..addListener(listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (stream == null) load();
    if (widget.turn && !MediaQuery.disableAnimationsOf(context)) {
      spin.repeat();
    } else {
      spin.stop();
    }
  }

  @override
  void didUpdateWidget(Globe old) {
    super.didUpdateWidget(old);
    if (widget.world != old.world) load();
  }

  @override
  void dispose() {
    spin.dispose();
    stream?.removeListener(listener);
    texture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _Sphere(texture, worldColors[widget.world.index], spin),
      ),
    ),
  );
}

class _Sphere extends CustomPainter {
  final ui.Image? texture;
  final Color glow;
  final Animation<double> spin;
  _Sphere(this.texture, this.glow, this.spin) : super(repaint: spin);
  @override
  void paint(Canvas c, Size s) {
    final r = s.width * .438, center = s.center(Offset.zero);
    c.translate(center.dx, center.dy);
    c.drawCircle(
      Offset.zero,
      r * 1.17,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r * 1.17,
          [glow.withValues(alpha: .65), Colors.transparent],
          [.8, 1],
        ),
    );
    final img = texture;
    c.save();
    c.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    c.drawColor(glow, BlendMode.srcOver);
    if (img != null) {
      // Project an equirectangular map onto a sphere with latitude strips.
      final n = r < 55 ? 14 : 38;
      final points = <Offset>[], uv = <Offset>[];
      for (int row = 0; row < n; row++) {
        for (int col = 0; col <= n; col++) {
          final angle = (col / n - .5) * math.pi;
          for (int side = 0; side < 2; side++) {
            final v = (row + side) / n;
            final lat = (v - .5) * math.pi;
            points.add(
              Offset(r * math.cos(lat) * math.sin(angle), r * math.sin(lat)),
            );
            uv.add(
              Offset(
                (.55 + angle / (2 * math.pi) + spin.value) * img.width,
                v * img.height,
              ),
            );
          }
        }
        if (row < n - 1) {
          points.add(points.last);
          uv.add(uv.last);
          final v = (row + 1) / n;
          final lat = (v - .5) * math.pi;
          points.add(Offset(-r * math.cos(lat), r * math.sin(lat)));
          uv.add(Offset((.3 + spin.value) * img.width, v * img.height));
        }
      }
      final mesh = ui.Vertices(
        ui.VertexMode.triangleStrip,
        points,
        textureCoordinates: uv,
      );
      final shader = ui.ImageShader(
        img,
        TileMode.repeated,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
      c.drawVertices(mesh, BlendMode.modulate, Paint()..shader = shader);
      mesh.dispose();
      shader.dispose();
    }
    c.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-r * .59, -r * .64),
          r * 1.72,
          [
            const Color(0x50fff1bc),
            Colors.transparent,
            const Color(0x50051020),
            const Color(0xf5020614),
          ],
          [0, .26, .56, .88],
        ),
    );
    c.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r,
          [Colors.transparent, glow.withValues(alpha: .42)],
          [.91, 1],
        ),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_Sphere old) => old.texture != texture || old.glow != glow;
}

class PlanetRow extends StatelessWidget {
  final Evidence? evidence;
  final int? choice;
  final ValueChanged<int>? pick;
  final bool clues;
  const PlanetRow({
    this.evidence,
    this.choice,
    this.pick,
    this.clues = true,
    super.key,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, limits) {
      final size = math.min(94.0, limits.maxWidth * .184);
      return Row(
        children: [
          for (final w in worlds)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Semantics(
                  button: pick != null,
                  selected: choice == w.index,
                  child: InkWell(
                    onTap: pick == null ? null : () => pick!(w.index),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                        vertical: 11,
                        horizontal: 1,
                      ),
                      decoration: BoxDecoration(
                        color: choice == w.index
                            ? gold.withValues(alpha: .1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: choice == w.index ? gold : Colors.transparent,
                        ),
                      ),
                      child: stack([
                        AnimatedOpacity(
                          opacity: evidence?.possible.contains(w) == false
                              ? 0.25
                              : 1,
                          duration: const Duration(milliseconds: 450),
                          child: Globe(w, size),
                        ),
                        small,
                        FittedBox(
                          child: Text(
                            w.label,
                            style: face(
                              14,
                              color: choice == w.index ? gold : paper,
                              weight: 670,
                            ),
                          ),
                        ),
                        if (clues) ...[
                          const SizedBox(height: 4),
                          FittedBox(
                            child: copy(
                              '${w.reading}s · ${w.hasMoon ? 'Moon' : 'None'}',
                              size: 12,
                            ),
                          ),
                        ],
                        if (evidence != null) ...[
                          small,
                          Icon(
                            evidence!.possible.contains(w)
                                ? Icons.check_circle_outline
                                : Icons.close_rounded,
                            color: evidence!.possible.contains(w)
                                ? mint
                                : muted,
                            size: 17,
                          ),
                        ],
                      ], align: CrossAxisAlignment.center),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class Constellation extends StatelessWidget {
  final List<Json> tasks;
  const Constellation(this.tasks, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 134,
    width: double.infinity,
    child: TweenAnimationBuilder<double>(
      key: ValueKey(tasks.where((t) => t['status'] == 'accepted').length),
      duration: const Duration(milliseconds: 570),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (_, v, child) => CustomPaint(painter: _StarChart(tasks, v)),
    ),
  );
}

class _StarChart extends CustomPainter {
  final List<Json> tasks;
  final double progress;
  _StarChart(this.tasks, this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.center(Offset.zero);
    final brush = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final factor in [.57, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: s,
          width: size.width * .88 * factor,
          height: 98 * factor,
        ),
        brush,
      );
    }
    canvas.drawCircle(s, 5, Paint()..color = gold);
    canvas.drawCircle(
      s,
      32,
      Paint()
        ..shader = ui.Gradient.radial(s, 32, [
          gold.withValues(alpha: .55),
          Colors.transparent,
        ]),
    );
    for (final t in tasks) {
      final angle = 2 * math.pi * (t['id'] - 1) / tasks.length;
      final ok = t['status'] == 'accepted';
      final point =
          s +
          Offset(.44 * size.width * math.cos(angle), 49 * math.sin(angle)) *
              (ok ? 1 - .43 * progress : 1);
      final col = ok
          ? gold
          : t['kind'] == 'gravity'
          ? ice
          : lilac;
      if (ok) {
        canvas.drawLine(s, point, Paint()..color = gold.withValues(alpha: .55));
      }
      canvas.drawCircle(
        point,
        17,
        Paint()
          ..shader = ui.Gradient.radial(point, 17, [
            col.withValues(alpha: .67),
            Colors.transparent,
          ]),
      );
      canvas.drawCircle(point, 4, Paint()..color = col);
    }
  }

  @override
  bool shouldRepaint(_StarChart old) =>
      progress != old.progress || tasks != old.tasks;
}
