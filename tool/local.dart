import 'dart:io';
import 'dart:math';

void main() {
  final file = File('firefly_server/config/passwords.yaml');
  if (!file.parent.existsSync()) {
    throw StateError('Run from the Firefly workspace root.');
  }
  if (file.existsSync()) {
    stdout.writeln('Using existing local configuration.');
    return;
  }
  final rng = Random.secure();
  String secret() => List.generate(
    32,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  file.createSync(exclusive: true);
  file.writeAsStringSync(
    'development:\n  database: "${secret()}"\n'
    '  serviceSecret: "${secret()}"\ntest:\n  database: "${secret()}"\n',
  );
  stdout.writeln('Created local development and test credentials.');
}
