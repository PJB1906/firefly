part of 'main.dart';

/// Pack the uppercase part separately so a normal result fits version 3
/// with medium error correction. The original mixed-case checksum and
/// every byte returned by a scanner stay compatible with older classrooms.
QrCode classroomCode(String data) {
  final split = data.lastIndexOf('.') + 1;
  if (data.startsWith('FF1.') &&
      split >= 20 &&
      split <= 52 &&
      RegExp(r'^[A-Z0-9.\-]+$').hasMatch(data.substring(0, split)) &&
      RegExp(r'^[0-9a-z]{1,4}$').hasMatch(data.substring(split))) {
    return QrCode(3, QrErrorCorrectLevel.M)
      ..addAlphaNumeric(data.substring(0, split))
      ..addData(data.substring(split));
  }
  return QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M);
}

/// Each module occupies a whole number of physical pixels, including when
/// Android uses a fractional device pixel ratio. Leave four white modules
/// around all edges. Never lay text, a logo or controls over that margin.
class _CodePainter extends CustomPainter {
  final QrImage image;
  final double scale;
  _CodePainter(this.image, this.scale);

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final pixels = (size.shortestSide * scale / (n + 8)).floor();
    final step = pixels / scale;
    final inset =
        ((size.shortestSide * scale - n * pixels) / 2).floor() / scale;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = Colors.white;
    canvas.drawRect(Offset.zero & size, paint);
    paint.color = Colors.black;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (!image.isDark(y, x)) continue;
        canvas.drawRect(
          Rect.fromLTWH(inset + step * x, inset + step * y, step, step),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CodePainter old) =>
      old.image != image || old.scale != scale;
}

Future<void> displayCode(
  BuildContext context,
  String heading,
  String data,
  String help,
) {
  final image = QrImage(classroomCode(data));
  final result = data.startsWith('FF1.R.');
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: ink,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide =
                bounds.maxWidth >= 680 && bounds.maxWidth > bounds.maxHeight;
            final side = wide
                ? math.min(bounds.maxHeight - 24, bounds.maxWidth * .56)
                : math.min(
                    bounds.maxWidth,
                    math.max(180.0, bounds.maxHeight - 260),
                  );
            final qr = Semantics(
              label: 'QR code · $heading',
              image: true,
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('classroom-qr'),
                  size: Size.square(side.clamp(1.0, 650.0)),
                  painter: _CodePainter(
                    image,
                    MediaQuery.devicePixelRatioOf(ctx),
                  ),
                ),
              ),
            );
            final header = stack([
              tag(
                'Firefly   /   ${result ? "Return reading" : "Classroom"}',
                color: ice,
              ),
              small,
              title(heading, size: 25),
            ]);
            final details = stack([
              copy(help, color: paper, size: 16),
              small,
              copy(
                result
                    ? 'Face the webcam. Fit the white square inside the guides and hold still.'
                    : 'Keep the entire white square in view.',
                size: 14,
              ),
              gap,
              actions([
                action(
                  'Done',
                  () => Navigator.pop(ctx),
                  icon: Icons.check_rounded,
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: data));
                    notice('Copied');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                ),
              ]),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: copy(
                  data.startsWith('FF1.') ? 'Show packet' : 'Show link',
                  color: ice,
                ),
                children: [SelectableText(data, style: face(14, color: paper))],
              ),
            ], align: CrossAxisAlignment.stretch);
            final info = Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: stack([
                if (wide) ...[header, gap],
                details,
              ], align: CrossAxisAlignment.stretch),
            );
            if (wide) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      space,
                      qr,
                      space,
                      Flexible(child: SingleChildScrollView(child: info)),
                    ],
                  ),
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: stack([
                    gap,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SizedBox(width: double.infinity, child: header),
                    ),
                    gap,
                    qr,
                    gap,
                    info,
                    gap,
                  ], align: CrossAxisAlignment.center),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Validate a scan before closing the camera. The server still verifies
/// the room revision, active ticket and reading when collecting a result.
String? scanIssue(String raw, {String? resultRoom}) {
  final data = raw.trim();
  if (data.isEmpty) return 'Scan or paste the complete code.';
  try {
    if (resultRoom != null) {
      if (!data.startsWith('FF1.R.')) {
        return 'Show the result code from the student phone.';
      }
      final parts = Packet.parse(data, 'R', 7);
      if (parts.first != resultRoom) {
        return 'That result belongs to another class.';
      }
      if (parts[6].split('-').length != 4 ||
          [
            parts[1],
            parts[2],
            parts[3],
            parts[5],
            ...parts[6].split('-'),
          ].any((s) => int.tryParse(s) == null)) {
        return 'Check the result code and try again.';
      }
    } else if (data.startsWith('FF1.S.')) {
      final parts = Packet.parse(data, 'S', 2);
      if (!worlds.asMap().containsKey(int.tryParse(parts[1]))) {
        return 'Invalid class summary.';
      }
    } else if (data.startsWith('FF1.A.')) {
      Packet.decode(data);
    } else {
      return 'Show a Firefly assignment or summary.';
    }
    return null;
  } on FormatException {
    return 'Incomplete code. Keep all four edges in view.';
  }
}

Future<String?> readCode(
  BuildContext context,
  String label, {
  String? resultRoom,
}) => showDialog<String>(
  context: context,
  builder: (ctx) => Reader(label, resultRoom: resultRoom),
);

class Reader extends StatefulWidget {
  final String label;
  final String? resultRoom;
  const Reader(this.label, {super.key, this.resultRoom});
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> with WidgetsBindingObserver {
  final input = TextEditingController();
  MobileScannerController? scanner;
  bool finished = false;
  String? issue;
  Timer? advice;
  bool guidance = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void camera(bool enable) {
    FocusScope.of(context).unfocus();
    advice?.cancel();
    final previous = scanner;
    setState(() {
      issue = null;
      guidance = false;
      scanner = enable
          ? MobileScannerController(
              formats: const [BarcodeFormat.qrCode],
              detectionTimeoutMs: 160,
              cameraResolution: kIsWeb ? null : const Size(1280, 720),
              autoZoom:
                  !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
            )
          : null;
    });
    if (previous != null) unawaited(previous.dispose());
    if (enable) {
      advice = Timer(const Duration(seconds: 6), () {
        if (mounted && !finished) setState(() => guidance = true);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (scanner != null &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      camera(false);
    }
  }

  void process(Iterable<String> candidates) {
    if (!mounted || finished) return;
    String? problem;
    for (final value in candidates) {
      final text = value.trim();
      final error = scanIssue(text, resultRoom: widget.resultRoom);
      if (error == null) {
        finished = true;
        advice?.cancel();
        Navigator.pop(context, text);
        return;
      }
      problem ??= error;
    }
    if (problem != null && issue != problem) setState(() => issue = problem);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    advice?.cancel();
    unawaited(scanner?.dispose());
    input.dispose();
    super.dispose();
  }

  Widget preview(MobileScannerController controller) {
    final edge = math.min(400.0, MediaQuery.sizeOf(context).height * .48);
    return stack([
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: edge),
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    key: ObjectKey(controller),
                    controller: controller,
                    tapToFocus: !kIsWeb,
                    errorBuilder: (c, e) => Center(
                      child: copy(
                        'Camera unavailable. Check permissions or use the packet instead.',
                      ),
                    ),
                    onDetect: (capture) {
                      if (scanner == controller) {
                        process(
                          capture.barcodes
                              .map((b) => b.rawValue)
                              .whereType<String>(),
                        );
                      }
                    },
                  ),
                  IgnorePointer(
                    child: Center(
                      child: FractionallySizedBox(
                        widthFactor: .62,
                        heightFactor: .62,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: mint, width: 2),
                            borderRadius: BorderRadius.circular(16),
                          ),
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
      small,
      copy(
        guidance
            ? 'Try moving slowly closer or farther away. Tilt the screen slightly to avoid glare.'
            : 'Fit all four white edges inside the square and hold still.',
        color: paper,
        size: 14,
      ),
      actions([
        TextButton.icon(
          onPressed: () => camera(false),
          icon: const Icon(Icons.keyboard_rounded),
          label: const Text('Use text'),
        ),
        if (guidance)
          TextButton.icon(
            onPressed: () => camera(true),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Restart camera'),
          ),
      ]),
    ], align: CrossAxisAlignment.stretch);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    title: title(widget.label, size: 24),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: stack([
          if (scanner case final MobileScannerController controller)
            preview(controller)
          else ...[
            copy(
              'The camera reads the QR on the other screen. Images stay on this device.',
            ),
            gap,
            action(
              'Open camera',
              () => camera(true),
              icon: Icons.qr_code_scanner,
              wide: true,
            ),
            gap,
            TextField(
              controller: input,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Or paste the full packet',
              ),
              onSubmitted: (value) => process([value]),
            ),
          ],
          if (issue != null) ...[
            small,
            Semantics(liveRegion: true, child: copy(issue!, color: gold)),
          ],
        ], align: CrossAxisAlignment.stretch),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      if (scanner == null)
        FilledButton(
          onPressed: () => process([input.text]),
          child: const Text('Use packet'),
        ),
    ],
  );
}

class Transfer extends StatefulWidget {
  final Flight app;
  const Transfer(this.app, {super.key});
  @override
  State<Transfer> createState() => _TransferState();
}

class _TransferState extends State<Transfer> {
  String? last, result;
  String? summary;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    last = await Local.read('assignment');
    result = await Local.read('lastReturn');
    if (mounted) setState(() {});
  }

  Future<void> scan() async {
    final text = await readCode(context, 'Scan your assignment');
    if (text == null) return;
    try {
      if (text.startsWith('FF1.S.')) {
        final data = Packet.parse(text, 'S', 2);
        final world = worlds[int.parse(data[1])];
        setState(
          () => summary =
              '${data.first} · ${world.label} · ${world.reading} seconds · ${world.moons} moons',
        );
        return;
      }
      Packet.decode(text);
      await Local.save('assignment', text);
      widget.app.openLab({'ticket': text}, offline: true);
    } catch (_) {
      notice('Please scan a valid assignment or summary.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scene(
      app,
      box(
        stack([
          const Icon(Icons.qr_code_scanner_rounded, size: 40, color: gold),
          gap,
          title(app.tr('Offline lab', 'ऑफ़लाइन प्रयोग')),
          small,
          copy(
            app.tr(
              'Scan a team assignment from your teacher. Run the instrument here, then show your result code.',
              'शिक्षक से कोड स्कैन करें। प्रयोग करें और परिणाम का कोड दिखाएँ।',
            ),
          ),
          gap,
          action(
            'Scan assignment or summary',
            scan,
            icon: Icons.camera_alt_outlined,
            wide: true,
          ),
          if (summary != null) ...[gap, copy(summary!, color: gold)],
          if (last != null) ...[
            gap,
            action(
              'Resume last assignment',
              () => app.openLab({'ticket': last}, offline: true),
              wide: true,
              secondary: true,
            ),
          ],
          if (result != null) ...[
            gap,
            action(
              'Show saved result',
              () => displayCode(
                context,
                'Last result',
                result!,
                'Room ${result!.split('.')[2]} · show your teacher',
              ),
              wide: true,
              secondary: true,
            ),
          ],
          gap,
          copy(
            kIsWeb
                ? 'For a cold start without internet, install the Android build before class.'
                : 'The instruments and QR reader work in airplane mode.',
            size: 13,
          ),
        ]),
        pad: 26,
      ),
      limit: 490,
    );
  }
}
