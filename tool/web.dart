import 'dart:io';

Future<void> main() async {
  final source = Directory('firefly_flutter/build/web');
  final dest = Directory('firefly_server/web/app');
  if (!Directory('firefly_server/web').existsSync()) {
    throw StateError('Run from the Firefly workspace root.');
  }
  final build = await Process.start(
    'flutter',
    [
      'build',
      'web',
      '--no-web-resources-cdn',
      '--no-wasm-dry-run',
      '--no-web-content-hash',
    ],
    workingDirectory: 'firefly_flutter',
    runInShell: Platform.isWindows,
    mode: ProcessStartMode.inheritStdio,
  );
  if (await build.exitCode != 0) {
    throw StateError('Flutter web build failed.');
  }
  for (final file
      in source
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()) {
    final out = File(dest.path + file.path.substring(source.path.length));
    out.parent.createSync(recursive: true);
    file.copySync(out.path);
    if (file.path.endsWith('.wasm') || file.path.endsWith('.js')) {
      final compressed = gzip.encode(file.readAsBytesSync());
      File('${out.path}.gz').writeAsBytesSync(compressed);
    }
  }
  stdout.writeln('Web client ready in ${dest.path}.');
}
