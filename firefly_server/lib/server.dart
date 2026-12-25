import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod_cloud_storage/serverpod_cloud_storage.dart';

import 'src/cache_busting.dart';
import 'src/flight_endpoint.dart';
import 'src/generated/serverpod.dart';
import 'src/generated/protocol.dart' show Mission;
import 'src/web/routes/app_config_route.dart';

/// The starting point of the Serverpod server.
void run(List<String> args) async {
  // Initialize Serverpod. The generated Serverpod class is already connected
  // with your project's generated code.
  final pod = Serverpod(args);

  // Serve all files in the web/static relative directory under /web.
  // These are used by the default web page.
  pod.webServer.addRoute(
    StaticRoute.withCacheBusting(cacheBustingConfig),
    cacheBustingConfig.mountPrefix,
  );

  // Setup the app config route.
  // We build this configuration based on the servers api url and serve it to
  // the flutter app.
  pod.webServer.addRoute(
    AppConfigRoute(apiConfig: pod.config.apiServer),
    '/assets/assets/config.json',
  );

  // Checks if the flutter web app has been built and serves it if it has.
  final appDir = Directory(Uri(path: 'web/app').toFilePath());
  if (appDir.existsSync()) {
    for (final name in [
      'main.dart.js',
      'flutter_bootstrap.js',
      'canvaskit/canvaskit.js',
      'canvaskit/canvaskit.wasm',
      'canvaskit/chromium/canvaskit.js',
      'canvaskit/chromium/canvaskit.wasm',
    ]) {
      final file = File('${appDir.path}/$name');
      if (file.existsSync() && File('${file.path}.gz').existsSync()) {
        pod.webServer.addRoute(_BundleRoute(file), '/$name');
      }
    }
    // Serve the flutter web app under /.
    pod.webServer.addRoute(
      FlutterRoute(
        appDir,
        // If building the Flutter app with WASM, set the below parameter to
        // true and add the --wasm flag to the flutter build command.
        enableWasmHeaders: false,
      ),
      '/',
    );
  } else {
    // If the flutter web app has not been built, serve the build app page.
    final defaultRoute = StaticRoute.file(
      File(
        Uri(path: 'web/pages/build_flutter_app.html').toFilePath(),
      ),
    );

    pod.webServer.addMiddleware(
      FallbackMiddleware(
        fallback: defaultRoute,
        on: (response) => response.statusCode == 404,
      ).call,
      '/',
    );

    pod.webServer.addRoute(
      defaultRoute,
      '/**',
    );
  }

  // Configure cloud storage.
  // This setup works with Serverpod Cloud without extra configuration.
  // If you want to use a custom provider for cloud storage, replace these
  // with your preferred provider.
  pod.addCloudStorage(
    await ServerpodCloudProvider.private(
      fallback: () => DatabaseCloudStorage('private'),
    ),
  );
  pod.addCloudStorage(
    await ServerpodCloudProvider.public(
      fallback: () => DatabaseCloudStorage('public'),
    ),
  );

  // Start the server.
  await pod.start();
  var scanning = false;
  final monitor = Timer.periodic(const Duration(seconds: 5), (_) async {
    if (scanning) return;
    scanning = true;
    try {
      final session = await pod.createSession();
      try {
        await patrolRooms(session);
      } finally {
        await session.close();
      }
    } catch (_) {
      stderr.writeln('Classroom watch deferred.');
    } finally {
      scanning = false;
    }
  });
  var cleaning = false;
  Future<void> sweep() async {
    if (cleaning) return;
    cleaning = true;
    try {
      final session = await pod.createSession();
      try {
        await Mission.db.deleteWhere(
          session,
          where: (m) => m.expires < DateTime.now().toUtc(),
        );
      } finally {
        await session.close();
      }
    } catch (_) {
      stderr.writeln('Expired room cleanup deferred.');
    } finally {
      cleaning = false;
    }
  }

  unawaited(sweep());
  final timer = Timer.periodic(
    const Duration(minutes: 15),
    (_) => unawaited(sweep()),
  );
  pod.experimental.shutdownTasks.addTask('expired-firefly-rooms', () async {
    timer.cancel();
    monitor.cancel();
  });
}

/// Only serve known Flutter build outputs, with a plain HTTP fallback.
class _BundleRoute extends Route {
  final File file;
  _BundleRoute(this.file);
  @override
  Future<Result> handleCall(Session session, Request request) async {
    final values = request.headers['accept-encoding'] ?? const <String>[];
    final compressed = values.expand((v) => v.split(',')).any((part) {
      final tokens = part.trim().toLowerCase().split(';');
      if (tokens.first.trim() != 'gzip') return false;
      return tokens
          .skip(1)
          .every(
            (q) => (double.tryParse(q.trim().replaceFirst('q=', '')) ?? 0) > 0,
          );
    });
    final asset = compressed ? File('${file.path}.gz') : file;
    final type = file.path.endsWith('.wasm')
        ? const MimeType('application', 'wasm')
        : MimeType.javascript;
    return Response.ok(
      headers: Headers.fromMap({
        if (compressed) 'content-encoding': ['gzip'],
        'vary': ['Accept-Encoding'],
        'cache-control': [
          file.path.contains('canvaskit')
              ? 'public, max-age=86400'
              : 'public, max-age=0, must-revalidate',
        ],
        'etag': [
          '"${asset.lastModifiedSync().millisecondsSinceEpoch}-${await asset.length()}"',
        ],
      }),
      body: Body(
        open: () => asset.openRead().map(
          (chunk) => chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
        ),
        contentLength: await asset.length(),
        bodyType: BodyType(mimeType: type),
      ),
    );
  }
}
