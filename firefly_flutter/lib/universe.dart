part of 'main.dart';

const coral = Color(0xffff8979);

/// Both sides share a room revision. Only the right side may use the
/// server-approved moves, or the currently proposed set while reviewing.
class Universes extends StatelessWidget {
  final Json room;
  final Json? plan;
  final Set<int> failed;
  final bool compact;
  const Universes(
    this.room,
    this.plan,
    this.failed, {
    super.key,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) {
    final tasks = List<Json>.from(room['tasks']);
    final model = ParallelWorlds(
      tasks,
      failed,
      (plan?['moves'] as List? ?? []).cast<Json>(),
      protected: room['support'] ?? 0,
    );
    final n = tasks.length;
    Widget branch(bool rescue) {
      final col = rescue ? mint : coral;
      final total = rescue ? model.reachable.length : n - model.stranded.length;
      return Expanded(
        child: box(
          stack([
            tag(rescue ? 'With Firefly' : 'No sharing', color: col),
            small,
            TweenAnimationBuilder<double>(
              tween: Tween(end: total / n),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (_, value, child) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 5,
                  color: col,
                  backgroundColor: line,
                ),
              ),
            ),
            small,
            title('$total / $n', size: compact ? 23 : 30, color: col),
            copy('labs in reach', size: 13),
            if (!compact) ...[
              small,
              copy(
                '${rescue ? model.afterSeats : model.beforeSeats} student places',
                size: 13,
                color: paper,
              ),
            ],
            small,
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (int i = 1; i <= n; i++)
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          (rescue
                              ? model.reachable.contains(i)
                              : !model.stranded.contains(i))
                          ? col.withValues(alpha: .22)
                          : line,
                    ),
                    child: Text(
                      (rescue
                              ? !model.reachable.contains(i)
                              : model.stranded.contains(i))
                          ? '×'
                          : '$i',
                      style: face(13, color: paper),
                    ),
                  ),
              ],
            ),
          ]),
          color: ink.withValues(alpha: .68),
          pad: 11,
        ),
      );
    }

    return stack([
      tag('Parallel Universes', color: lilac),
      small,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [branch(false), space, branch(true)],
      ),
      small,
      copy(
        'Forecast · Same failures. Assumes working devices can share. ${model.kept.length} readings saved.',
        size: 12,
      ),
    ]);
  }
}

Widget guidance(Json r, int team) {
  final items = (r['guidance'] as List? ?? []).cast<Json>().where(
    (s) => s['team'] == team,
  );
  if (items.isEmpty) return const SizedBox.shrink();
  final s = items.first;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: copy(
      '${s["prompt"]}',
      color: s['key'] == 'mentor' ? lilac : ice,
      size: 14,
    ),
  );
}

class FlightPath extends StatelessWidget {
  final Json room;
  const FlightPath(this.room, {super.key});
  @override
  Widget build(BuildContext context) {
    final jobs = (room['guidance'] as List? ?? []).cast<Json>();
    final trail = (room['decisions'] as List? ?? []).cast<Json>();
    if (jobs.isEmpty) return const SizedBox.shrink();
    String who(Json m) => m['team'] == 0 ? 'Class' : 'T${m["team"]}';
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      dense: true,
      title: copy(
        'Teaching plan   /   ${who(jobs.first)} · ${jobs.first["reason"]}',
        size: 14,
        color: ice,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: stack([
            tag('Current priorities'),
            small,
            for (final item in jobs)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: copy(
                  '${who(item)}   ${item["prompt"]}',
                  size: 14,
                  color: paper,
                ),
              ),
            if (trail.isNotEmpty) ...[
              tag('Why the plan changed', color: mint),
              small,
              for (final item in trail.reversed.take(6))
                copy(
                  'R${item["revision"]}   ${who(item)} · ${item["reason"]}   /   ${item["verified"]} verified',
                  size: 13,
                ),
            ],
            small,
            copy(
              'Prompts update automatically. Transfers and reveals need teacher approval.',
              size: 12,
            ),
          ]),
        ),
      ],
    );
  }
}

/// Cached classroom operations run without a network call. They never
/// overwrite the authoritative room, issue tickets or unlock a reveal.
class FieldDesk extends StatelessWidget {
  final Flight app;
  const FieldDesk(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    List<Json> tasks = app.tasks;
    String? problem;
    try {
      tasks = previewPackets(app.room, app.queue);
    } on FormatException catch (e) {
      problem = e.message;
    }
    final e = Evidence(tasks);
    return box(
      stack([
        tag('Offline teacher desk', color: gold),
        small,
        title('${app.queue.length} awaiting sync', size: 22),
        copy(
          'Provisional · ${e.clockLabel}   /   ${e.orbitLabel}',
          color: paper,
        ),
        copy(
          problem ??
              'Use saved assignments. Scan results here. Serverpod checks each ticket on reconnection before the class can reveal.',
          size: 13,
        ),
        if (tasks.any((t) => t['status'] == 'review'))
          copy(
            'A reading needs review. Reconnect before issuing a new attempt.',
            color: gold,
          ),
        actions([
          for (final t in tasks)
            if (t['status'] == 'waiting' && t['ticket'] != null)
              TextButton.icon(
                icon: const Icon(Icons.qr_code, size: 16),
                label: Text('Lab ${t["id"]}'),
                onPressed: () => displayCode(
                  context,
                  'Team ${t["owner"]}',
                  t['ticket'],
                  'Scan with Offline lab',
                ),
              ),
          TextButton(onPressed: app.refresh, child: const Text('Sync now')),
        ]),
      ]),
      border: gold.withValues(alpha: .38),
    );
  }
}
