import 'package:firefly_core/firefly_core.dart';

/// Re-evaluated on every room change. Uses only accepted evidence and
/// learner actions. A correct guess alone never completes the objective.
class Learning {
  final Json data;
  final Evidence evidence;
  Learning(this.data) : evidence = Evidence(data['tasks']);
  Json get votes => data['votes'];
  bool matches(int vote) =>
      evidence.ready &&
      worlds[vote].reading == evidence.seconds &&
      worlds[vote].hasMoon == evidence.moon;
  bool flipSky(int id) => (id + (data['teams'] as int)).isEven;
  bool transfer(int vote, int answer, int id) {
    final w = worlds[vote], other = worlds[answer];
    return (other.hasMoon != w.hasMoon) == flipSky(id) &&
        (other.reading == w.reading) == flipSky(id);
  }

  bool verified(String id) =>
      votes[id] != null &&
      data['proof']?[id] == votes[id] &&
      matches(votes[id]);
  int get count => data['teams'];
  String get summary {
    if (!evidence.ready) {
      return '${evidence.accepted.length} / $count reports · collect both clues';
    }
    final done = votes.keys.where(verified).length;
    final conflicts = votes.values.where((n) => !matches(n)).length;
    final waiting = count - votes.length;
    final peers = votes.keys
        .where((k) => !verified(k) && (data['tries']?[k] ?? 0) >= 2)
        .length;
    final task = peers > 0
        ? 'Pair $peers with a peer'
        : conflicts > 0
        ? 'Recheck $conflicts predictions'
        : waiting > 0
        ? 'Invite $waiting more teams'
        : done < count
        ? 'Test a changed clue'
        : 'Objective met';
    return '$done / $count comparisons verified · $task';
  }

  List<Json> instructions(int role) {
    if (!evidence.ready) return [];
    final peers = votes.keys.where(verified).toList()..sort();
    return [
      for (int id = 1; id <= count; id++)
        if (role == 0 || role == id || data['desks']?['$id'] == role)
          for (final k in ['$id'])
            for (final attempts in [(data['tries']?[k] ?? 0) as int])
              {
                'id': id,
                'state': votes[k] == null
                    ? 'vote'
                    : !matches(votes[k])
                    ? 'review'
                    : verified(k)
                    ? 'verified'
                    : attempts >= 2
                    ? 'peer'
                    : attempts == 1
                    ? 'hint'
                    : 'compare',
                if (votes[k] != null && matches(votes[k]) && !verified(k)) ...{
                  'sky': flipSky(id),
                  if (attempts >= 2) 'partner': peers.firstOrNull ?? 'teacher',
                },
              },
    ];
  }
}
