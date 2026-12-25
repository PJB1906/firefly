part of 'main.dart';

class Local {
  static Database? db;
  static late SharedPreferences prefs;
  static Future<void> open() async {
    prefs = await SharedPreferences.getInstance();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      db = await openDatabase(
        'firefly.db',
        version: 1,
        onCreate: (d, _) =>
            d.execute('CREATE TABLE cache (id TEXT PRIMARY KEY, content TEXT)'),
      );
    }
  }

  static Future<void> save(String key, Object? value) async {
    final str = jsonEncode(value);
    if (db != null) {
      await db!.insert('cache', {
        'id': key,
        'content': str,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await prefs.setString(key, str);
    }
  }

  static Future<dynamic> read(String key) async {
    final str = db == null
        ? prefs.getString(key)
        : (await db!.query(
                'cache',
                where: 'id=?',
                whereArgs: [key],
              )).firstOrNull?['content']
              as String?;
    return str == null ? null : jsonDecode(str);
  }
}

class Flight extends ChangeNotifier {
  String page = 'home';
  Json room = {};
  Json? job;
  bool busy = false;
  bool hindi = Local.prefs.getBool('hindi') ?? false;
  bool bright = Local.prefs.getBool('bright') ?? false;
  bool disconnected = false;
  bool manual = false;
  bool saved = false;
  StreamSubscription<String>? subscription;
  Timer? reconnect;
  int generation = 0;
  List<String> queue = [];
  Flight() {
    unawaited(_startup());
  }
  BlackoutRun? drill;
  CommandLink? link;
  CommandLink? _webLobby;
  Timer? _lobbyExpiry;

  // TLS and the first stream handshake can outlast a fast code entry.
  // Warm only the initial browser lobby. This carries no room credentials.
  void _prepareWebLobby() {
    _webLobby = CommandLink(client, '', '');
    _lobbyExpiry = Timer(const Duration(seconds: 30), _releaseWebLobby);
  }

  void _releaseWebLobby() {
    _lobbyExpiry?.cancel();
    _webLobby?.close();
    _webLobby = null;
  }

  CommandLink takeLobby() {
    _lobbyExpiry?.cancel();
    final lobby = _webLobby;
    _webLobby = null;
    return lobby ?? CommandLink(client, '', '');
  }

  Future<String> dispatch(String name, Object value) =>
      link?.send(name, value) ??
      client.flight.command(code, room['key'], name, value.toString());
  Future<void> _startup() async {
    if (kIsWeb &&
        !Uri.base.queryParameters.containsKey('view') &&
        !Uri.base.queryParameters.containsKey('demo')) {
      _prepareWebLobby();
    }
    saved = await Local.read('room') != null;
    notifyListeners();
    final demo = Uri.base.queryParameters['demo'];
    if (RegExp(
      r'^[A-Z2-9]{7}$',
    ).hasMatch(Uri.base.queryParameters['join'] ?? '')) {
      go('join');
      return;
    }
    if (demo == 'arena') {
      await mission('arena');
      return;
    }
    if (demo == 'challenge') {
      await mission('challenge');
      return;
    }
    if (demo == 'judge') {
      go('judge');
      return;
    }
    if (demo == 'live' || demo == 'water' || demo == 'hybrid') {
      await mission(demo!);
      return;
    }
    if (Uri.base.queryParameters['demo'] == 'blackout') {
      await blackout();
      return;
    }
    if (Uri.base.queryParameters['demo'] == '1') {
      go('showcase');
      return;
    }
    final view = Uri.base.queryParameters['view']?.split('.');
    if (view != null && view.length == 2) {
      await protect(
        () async => enter(
          await client.flight.command(view.first, view.last, 'snapshot', ''),
        ),
      );
    }
  }

  String tr(String en, String hi) => hindi ? hi : en;
  void language() {
    hindi = !hindi;
    Local.prefs.setBool('hindi', hindi);
    notifyListeners();
  }

  void contrast() {
    bright = !bright;
    Local.prefs.setBool('bright', bright);
    notifyListeners();
  }

  void go(String value) {
    if (value != 'join') _releaseWebLobby();
    page = value;
    notifyListeners();
  }

  void back() {
    if (page == 'lab') {
      go(manual ? 'offline' : 'board');
      return;
    }
    if (page == 'board' && drill != null) {
      unawaited(closeRoom());
      return;
    }
    if (page == 'board') {
      _stop();
    }
    go('home');
  }

  int get role => room['role'] ?? 0;
  bool get solo => room['solo'] == true;
  List<Json> get tasks => (room['tasks'] as List? ?? []).cast<Json>();
  String get code => room['code'];
  Timer? beacon;
  Set<int> quiet = {};
  bool signalUnknown = false;
  Future<void> mission(String mode) => launch(
    teams: mode == 'arena' ? 10 : 6,
    count: mode == 'arena' ? 50 : 30,
    single: false,
    goal: mode == 'challenge' || mode == 'arena'
        ? 'Judge Blackout'
        : mode == 'water'
        ? 'The Last Drop'
        : mode == 'hybrid'
        ? 'Hybrid Blackout'
        : 'Live Blackout',
  );
  void beacons() {
    if (solo || drill != null || room['water'] != null) return;
    final gen = generation;
    Future<void> tick() async {
      try {
        final value = _parse(
          await client.flight
              .command(code, room['key'], 'pulse', '')
              .timeout(const Duration(seconds: 4)),
        );
        if (gen != generation) return;
        final next = Set<int>.from(value['quiet']);
        if (signalUnknown || !setEquals(next, quiet)) {
          quiet = next;
          signalUnknown = false;
          notifyListeners();
        }
      } catch (_) {
        if (gen == generation && !signalUnknown) {
          signalUnknown = true;
          notifyListeners();
        }
      }
    }

    unawaited(tick());
    beacon = Timer.periodic(const Duration(seconds: 6), (_) => tick());
  }

  void _stop() {
    beacon?.cancel();
    quiet = {};
    signalUnknown = false;
    generation++;
    reconnect?.cancel();
    subscription?.cancel();
    subscription = null;
    link?.close();
    link = null;
  }

  @override
  void dispose() {
    _releaseWebLobby();
    _stop();
    super.dispose();
  }

  Future<void> protect(Future<void> Function() task) async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      await task().timeout(const Duration(seconds: 25));
    } on FormatException catch (e) {
      notice(e.message);
    } catch (e) {
      notice('Connection interrupted. Check your network and retry.');
      debugPrint('Request failed: ${e.runtimeType}');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Json _parse(String body) {
    final json = jsonDecode(body) as Json;
    if (json['error'] != null) throw FormatException(json['error']);
    return json;
  }

  Future<void> enter(String raw) async {
    final next = _parse(raw);
    _stop();
    manual = false;
    room = next;
    queue = List<String>.from(await Local.read('outbox-$code') ?? []);
    disconnected = false;
    if (role >= 0 && drill == null) {
      saved = true;
      await Local.save('room', room);
    }
    go('board');
    _listen();
    beacons();
  }

  Future<void> blackout() => protect(() async {
    final raw = await client.flight.launch(
      6,
      30,
      -1,
      false,
      'Mission Blackout · simulation',
    );
    _parse(raw);
    drill = BlackoutRun();
    await enter(raw);
  });

  Future<void> launch({
    int teams = 2,
    int count = 2,
    int target = -1,
    bool single = true,
    bool briefing = false,
    String goal = 'Find our planet',
  }) => protect(() async {
    await enter(
      await client.flight
          .launch(teams, count, target, single, goal)
          .timeout(const Duration(seconds: 18)),
    );
    if (single && !briefing) openLab(tasks.first);
  });
  Future<void> join(String pin, int team, CommandLink entry) =>
      protect(() async {
        final id = 'member-$pin-$team';
        final key = await Local.read(id) ?? token();
        await Local.save(id, key);
        final response = entry.ready
            ? await entry.send('join', '$pin.$team.$key')
            : await client.flight.join(pin, team, key);
        await enter(response);
      });
  Future<void> resume() => protect(() async {
    final cache = await Local.read('room');
    if (cache == null) return;
    await enter(jsonEncode(cache));
    await refresh();
  });
  void openLab(Json task, {bool offline = false}) {
    job = Packet.decode(task['ticket']);
    manual = offline;
    go('lab');
  }

  void _listen() {
    final current = generation;
    link?.close();
    if (role >= 0) link = CommandLink(client, code, room['key']);
    subscription?.cancel();
    reconnect?.cancel();
    void lost() {
      if (current != generation) return;
      disconnected = true;
      notifyListeners();
      reconnect?.cancel();
      reconnect = Timer(const Duration(seconds: 4), () => refresh());
    }

    subscription = client.flight
        .watch(code, room['key'], room['rev'])
        .listen(
          (raw) {
            if (current != generation) return;
            try {
              _apply(raw);
            } on FormatException catch (e) {
              _ended(e.message);
            }
          },
          onError: (_) => lost(),
          onDone: lost,
          cancelOnError: true,
        );
  }

  void _ended(String message) {
    _stop();
    if (role >= 0 && drill == null) {
      saved = false;
      unawaited(Local.save('room', null));
      unawaited(Local.save('outbox-$code', []));
    }
    drill?.timer.stop();
    drill = null;
    go('home');
    notice(message);
  }

  Future<void> closeRoom() => protect(() async {
    final current = generation;
    _parse(await client.flight.command(code, room['key'], 'close', ''));
    if (current == generation) _ended('Class ended. Room deleted.');
  });

  void _apply(String raw) {
    final next = _parse(raw);
    if (next['code'] != room['code'] || next['rev'] < room['rev']) return;
    // The command response and the push can race. Paint one frame per
    // revision, except time-driven intervention updates and reconnects.
    if (!disconnected &&
        next['rev'] == room['rev'] &&
        next['intervention']?['title'] == room['intervention']?['title']) {
      return;
    }
    disconnected = false;
    room = next;
    drill?.observe(tasks);
    final current = generation;
    if (role >= 0 && drill == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (current == generation && identical(room, next)) {
          unawaited(Local.save('room', next));
        }
      });
    }
    if (room['planet'] != null && !manual && page == 'lab') page = 'board';
    notifyListeners();
  }

  Future<void> refresh() async {
    final current = generation;
    try {
      final raw = await client.flight
          .command(code, room['key'], 'snapshot', '')
          .timeout(const Duration(seconds: 6));
      if (generation != current) return;
      _apply(raw);
      _listen();
      if (queue.isNotEmpty) await flush();
    } on FormatException catch (e) {
      if (generation == current) {
        _ended(e.message);
      }
    } catch (_) {
      if (current == generation) {
        disconnected = true;
        reconnect?.cancel();
        reconnect = Timer(const Duration(seconds: 6), refresh);
        notifyListeners();
      }
    }
  }

  Future<void> send(String action, Object payload) => protect(() async {
    final current = generation;
    final raw = await dispatch(
      action,
      payload,
    ).timeout(const Duration(seconds: 12));
    if (current == generation) _apply(raw);
  });
  bool flushing = false;
  Future<void> flush() async {
    if (flushing) return;
    flushing = true;
    final current = generation;
    try {
      while (queue.isNotEmpty && current == generation) {
        final packet = queue.first;
        try {
          final result = await dispatch(
            'report',
            packet,
          ).timeout(const Duration(seconds: 5));
          if (current != generation) return;
          _apply(result);
          notice('Team ${Packet.parse(packet, 'R', 7)[2]} · received');
        } on FormatException catch (e) {
          await Local.save('rejected-$code', packet);
          notice(e.message);
        } catch (_) {
          if (current == generation) {
            disconnected = true;
            reconnect?.cancel();
            reconnect = Timer(const Duration(seconds: 5), refresh);
            notice('Saved on device. Waiting for connection.');
          }
          break;
        }
        queue.remove(packet);
        await Local.save('outbox-$code', queue);
      }
    } finally {
      flushing = false;
      notifyListeners();
    }
  }

  Future<void> collect(String packet) => protect(() async {
    final p = Packet.parse(packet, 'R', 7);
    if (p.first != code) throw const FormatException('Wrong room.');
    if (role == 0) previewPackets(room, [...queue, packet]);
    if (!queue.contains(packet)) queue.add(packet);
    await Local.save('outbox-$code', queue);
    if (!disconnected) {
      await flush();
    } else {
      notice('Saved offline. Waiting for Serverpod verification.');
      unawaited(refresh());
    }
    go('board');
  });
}
