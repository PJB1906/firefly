import 'dart:io';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:firefly/main.dart';

// Run from firefly_flutter using flutter test tool/icons.dart.
void main() {
  test('Render the same Firefly mark on every platform', () async {
    for (final entry in {
      'web/favicon.png': 48,
      for (final n in [192, 512]) ...{
        'web/icons/Icon-$n.png': n,
        'web/icons/Icon-maskable-$n.png': n,
      },
      for (final density in {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      }.entries)
        'android/app/src/main/res/mipmap-${density.key}/ic_launcher.png':
            density.value,
    }.entries) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final n = entry.value;
      canvas.drawColor(ink, BlendMode.src);
      canvas.translate(n * .16, n * .16);
      const Mark().paint(canvas, Size.square(n * .68));
      final picture = recorder.endRecording();
      final image = await picture.toImage(n, n);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      await File(entry.key).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }
  });
}
