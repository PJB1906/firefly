import 'dart:convert';
import 'dart:math';
import 'lesson.dart';
export 'lesson.dart';
export 'team_speech.dart';
export 'brief.dart';
part 'expedition.dart';

typedef Json = Map<String, dynamic>;

/// Bind a review to its observed availability and exact proposed allocation.
String approvalStamp(Json p) =>
    "${p['signalKey'] ?? ''}:${(p['moves'] as List? ?? []).map((m) => "${m['id']}>${m['owner']}").join(',')}${p['constraint'] == null ? '' : '~${p["constraint"]}'}";

enum World {
  mercury(
    'Mercury',
    3.7,
    0,
    'The first rock from the Sun. Its craters preserve billions of years of impacts.',
  ),
  venus(
    'Venus',
    8.9,
    0,
    'A blanket of dense clouds traps heat on the hottest planet in our solar system.',
  ),
  earth(
    'Earth',
    9.8,
    1,
    'The only world we know with living oceans. Its single moon helps shape the tides.',
  ),
  mars(
    'Mars',
    3.7,
    2,
    'Iron minerals tint the surface red. Two small moons, Phobos and Deimos, circle overhead.',
  );

  const World(this.label, this.gravity, this.moons, this.fact);
  final String label, fact;
  final double gravity;
  final int moons;
  bool get hasMoon => moons > 0;
  double get duration => 5 * 2 * pi * sqrt(.25 / gravity);
  int get reading => duration.round();
}

const worlds = World.values;
String token([int length = 24]) {
  final random = Random.secure();
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return List.generate(
    length,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
}

/// Only a complete survey can rule out a moon.
class Evidence {
  final List<Json> tasks;
  Evidence(Iterable<dynamic> tasks) : tasks = tasks.cast<Json>().toList();
  List<Json> get accepted =>
      tasks.where((a) => a['status'] == 'accepted').toList();
  int? get seconds =>
      accepted.where((a) => a['kind'] == 'gravity').firstOrNull?['reading'];
  int get sectors => tasks.where((a) => a['kind'] == 'orbit').length;
  int get covered => accepted.where((a) => a['kind'] == 'orbit').length;
  bool? get moon {
    if (accepted.any((a) => a['kind'] == 'orbit' && a['reading'] == 1))
      return true;
    return sectors > 0 && covered == sectors ? false : null;
  }

  List<World> get possible => worlds
      .where(
        (w) =>
            (seconds == null || w.reading == seconds) &&
            (moon == null || w.hasMoon == moon),
      )
      .toList();
  bool get ready =>
      possible.length == 1 && tasks.every((a) => a['status'] != 'review');
  String get clockLabel =>
      seconds == null ? 'Awaiting timer' : '$seconds s · 5 swings';
  String get orbitLabel => moon == null
      ? (sectors == 1 ? 'Awaiting sky survey' : '$covered of $sectors sectors')
      : moon!
      ? 'Moon detected'
      : 'No moon detected';
}

/// Participation is independent of scientific certainty. Missing devices
/// never hold a class hostage. An absent team can still vote via the host.
class Participation {
  final Set<int> lit, away;
  final int size;
  Participation(Json room)
    : size = room['teams'],
      away = Set<int>.from(room['away'] ?? []),
      lit = room['lit'] != null
          ? Set<int>.from(room['lit'])
          : (room['votes'] as Json).keys
                .map(int.parse)
                .where((i) => i > 0)
                .toSet();
  List<int> get missing => [
    for (int i = 1; i <= size; i++)
      if (!lit.contains(i)) i,
  ];
  bool get ready => missing.isEmpty && lit.isNotEmpty;
  String get summary => '${lit.length} / $size stars lit';
}

/// Class packets carry a check digit for accidental transcription errors.
/// Assignment nonces are verified against the host's server-side room.
class Packet {
  static String _check(String s) {
    int n = 0;
    for (final byte in utf8.encode(s)) {
      n = (n * 31 + byte) % 65521;
    }
    return n.toRadixString(36);
  }

  static String pack(String type, List<Object> values) {
    final data = ['FF1', type, ...values].join('.');
    return '$data.${_check(data)}';
  }

  static List<String> parse(String text, String type, int size) {
    if (text.length > 320) throw const FormatException('Packet is too long');
    final p = text.trim().split('.');
    if (p.length != size + 3 ||
        p.first != 'FF1' ||
        p[1] != type ||
        p.last != _check(p.take(p.length - 1).join('.'))) {
      throw const FormatException('Check the code and scan again');
    }
    return p.sublist(2, p.length - 1);
  }

  static String assignment(String code, Json t, int signal, int members) =>
      pack('A', [
        code,
        t['id'],
        t['owner'],
        t['attempt'],
        t['nonce'],
        t['kind'] == 'gravity' ? 'G' : 'O',
        signal,
        members,
      ]);
  static Json decode(String source) {
    final p = parse(source, 'A', 8);
    final data = <String, dynamic>{
      'code': p[0],
      'id': int.parse(p[1]),
      'owner': int.parse(p[2]),
      'attempt': int.parse(p[3]),
      'nonce': p[4],
      'kind': p[5] == 'G' ? 'gravity' : 'orbit',
      'signal': int.parse(p[6]),
      'members': int.parse(p[7]),
      'ticket': source,
    };
    if (!['G', 'O'].contains(p[5]) ||
        !(p[5] == 'G' ? [5, 8] : [0, 1]).contains(data['signal']) ||
        data['members'] < 1 ||
        data['members'] > 100 ||
        data['id'] < 1 ||
        data['id'] > 10)
      throw const FormatException('Invalid lab');
    return data;
  }

  static String report(Json a, int reading, List<int> votes) => pack('R', [
    a['code'],
    a['id'],
    a['owner'],
    a['attempt'],
    a['nonce'],
    reading,
    votes.join('-'),
  ]);
}

List<Json> assign(int teams, int students) => List.generate(
  teams,
  (i) => <String, dynamic>{
    'id': i + 1,
    'owner': i + 1,
    'kind': i.isEven ? 'gravity' : 'orbit',
    'attempt': 1,
    'status': 'waiting',
    'nonce': token(9),
    'members': students ~/ teams + (i < students % teams ? 1 : 0),
  },
);

/// The planner operates only on observable state. Entropy is computed over
/// surviving worlds, including the probability of an empty partial sector.
class Director {
  final Evidence evidence;
  final FocusArea focus;
  Director(this.evidence, {this.focus = FocusArea.reasoning});
  double _gain(Json t) {
    final hypotheses = evidence.possible;
    if (hypotheses.length < 2) return 0;
    final unseen = max(1, evidence.sectors - evidence.covered);
    final p = t['kind'] == 'gravity'
        ? hypotheses.where((w) => w.reading == 5).length / hypotheses.length
        : hypotheses.where((w) => w.hasMoon).length /
              (hypotheses.length * unseen);
    double h(double x) => x == 0 ? 0 : -x * log(x) / ln2;
    final uncertainty = t['kind'] == 'orbit'
        ? hypotheses.where((w) => w.hasMoon).length /
              hypotheses.length *
              (h(1 / unseen) + h(1 - 1 / unseen))
        : 0;
    return h(p) + h(1 - p) - uncertainty;
  }

  Json plan({int? lost, List<int> exclude = const []}) {
    final actions = evidence.tasks
        .where(
          (t) => t['status'] != 'accepted' && (lost == null || t['id'] == lost),
        )
        .toList();
    double priority(Json t) {
      final gain = _gain(t);
      return gain +
          (t['status'] == 'review' ? 3 : 0) +
          (gain > 0 && t['kind'] == focus.name ? 1 : 0);
    }

    actions.sort((a, b) {
      final rank = priority(b).compareTo(priority(a));
      return rank != 0 ? rank : (a['id'] as int).compareTo(b['id']);
    });
    if (evidence.ready && lost == null)
      return {
        'action': 'claim',
        'message':
            'Two independent clues agree. Lock your prediction to uncover the planet.',
      };
    if (actions.isEmpty)
      return {'action': 'wait', 'message': 'Check the latest readings.'};
    final task = actions.first;
    final t = task['owner'];
    final lab = task['kind'] == 'gravity'
        ? 'five-swing timing'
        : 'sector ${task['id'] ~/ 2}';
    final review = task['status'] == 'review';
    int owner = t;
    if (lost != null) {
      final choices = evidence.tasks
          .map((r) => r['id'] as int)
          .where((n) => n != t && !exclude.contains(n))
          .toList();
      if (choices.isEmpty)
        return {
          'action': 'wait',
          'message': 'Restore a team before moving this task.',
        };
      int load(int n) => evidence.tasks
          .where((r) => r['owner'] == n && r['status'] != 'accepted')
          .length;
      choices.sort((a, b) {
        final difference = load(a).compareTo(load(b));
        return difference == 0 ? a.compareTo(b) : difference;
      });
      owner = choices.first;
    }
    final action = lost != null
        ? 'reassign'
        : review
        ? 'repeat'
        : 'observe';
    return {
      'action': action,
      'task': task['id'],
      'owner': owner,
      'attempt': task['attempt'],
      'message': switch (action) {
        'reassign' =>
          'Move $lab to team $owner. Existing observations will still count.',
        'repeat' => '${task['issue']} Ask team $t to repeat the $lab check.',
        _ =>
          '${evidence.possible.length} worlds still fit. Collect $lab from team $t next.',
      },
    };
  }
}
