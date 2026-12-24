import 'dart:async';
import 'package:firefly_client/firefly_client.dart';

/// Multiplex acknowledgements independently of public room updates.
/// A dropped acknowledgement is ambiguous, so we never replay a write here.
class CommandLink {
  final Client client;
  final String code, key;
  final _out = StreamController<String>();
  final _pending = <int, Completer<String>>{};
  late final StreamSubscription<String> _in;
  bool ready = false;
  int seq = 0;
  CommandLink(this.client, this.code, this.key) {
    _in = client.flight
        .relay(code, key, _out.stream)
        .listen(
          (s) {
            if (s == 'ready') {
              ready = true;
              return;
            }
            final sep = s.indexOf('|');
            if (sep < 1) return;
            _pending
                .remove(int.tryParse(s.substring(0, sep)))
                ?.complete(s.substring(sep + 1));
          },
          onDone: _lost,
          onError: (Object e) => _lost(),
          cancelOnError: true,
        );
  }
  Future<String> send(String action, Object value) {
    if (!ready) {
      return client.flight.command(code, key, action, value.toString());
    }
    final id = ++seq;
    final result = _pending[id] = Completer<String>();
    _out.add('$id|$action|$value');
    return result.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () {
        _pending.remove(id);
        ready = false;
        throw TimeoutException('Classroom acknowledgement timed out.');
      },
    );
  }

  void _lost() {
    ready = false;
    for (final c in _pending.values) {
      c.completeError(StateError('Classroom link interrupted'));
    }
    _pending.clear();
  }

  void close() {
    _lost();
    unawaited(_out.close());
    unawaited(_in.cancel());
  }
}
