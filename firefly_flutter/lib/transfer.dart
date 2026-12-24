part of 'main.dart';

Future<void> displayCode(
  BuildContext context,
  String heading,
  String data,
  String help,
) => showDialog<void>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: Text(heading, style: face(24, display: true, weight: 700)),
    backgroundColor: panel,
    content: SizedBox(
      width: 350,
      child: SingleChildScrollView(
        child: stack([
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: QrImageView(data: data, backgroundColor: Colors.white),
            ),
          ),
          gap,
          copy(help),
          gap,
          SelectableText(data, style: face(13, color: ice)),
        ]),
      ),
    ),
    actions: [
      TextButton.icon(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: data));
          notice('Copied');
        },
        icon: const Icon(Icons.copy),
        label: const Text('Copy'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Done'),
      ),
    ],
  ),
);

Future<String?> readCode(BuildContext context, String label) =>
    showDialog<String>(context: context, builder: (ctx) => Reader(label));

class Reader extends StatefulWidget {
  final String label;
  const Reader(this.label, {super.key});
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  final input = TextEditingController();
  bool camera = false, finished = false;
  void finish(String? text) {
    if (finished || text == null || text.trim().isEmpty) return;
    finished = true;
    Navigator.pop(context, text.trim());
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: title(widget.label, size: 24),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: stack([
          if (camera)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 1,
                child: MobileScanner(
                  errorBuilder: (c, e) => Center(
                    child: copy(
                      'Camera unavailable. Paste the full packet below.',
                    ),
                  ),
                  onDetect: (capture) =>
                      finish(capture.barcodes.firstOrNull?.rawValue),
                ),
              ),
            )
          else ...[
            copy(
              'The camera reads the QR on the other screen. Images stay on this device.',
            ),
            gap,
            action(
              'Open camera',
              () => setState(() => camera = true),
              icon: Icons.qr_code_scanner,
              wide: true,
            ),
          ],
          gap,
          TextField(
            controller: input,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Or paste the full packet',
            ),
            onSubmitted: finish,
          ),
        ]),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => finish(input.text),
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
