part of 'main.dart';

typedef SendAction = Future<void> Function(String, Object);

class Objective extends StatelessWidget {
  final Json r;
  final int role;
  final SendAction send;
  final bool hindi;
  const Objective(
    this.r,
    this.role,
    this.send, {
    this.hindi = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final desks = r['desks'] as Json? ?? {};
    final host = role == 0;
    final missions = (r['missions'] as List? ?? []).cast<Json>();
    final round = Participation(r);
    return box(
      stack([
        tag(
          host
              ? (hindi
                    ? 'फ़्लाइट डायरेक्टर 6.0   /   लक्ष्य'
                    : 'Flight Director 6.0   /   Learning goal')
              : (hindi
                    ? 'साझा फ़ोन   /   हर टीम की बारी'
                    : 'Crew desk   /   No team left behind'),
          color: mint,
        ),
        small,
        copy(r['objective'] ?? 'Collect the clues', color: paper),
        if (!host && !hindi) guidance(r, role),
        if (host) ...[
          small,
          copy(
            (hindi
                ? 'दोनों संकेत मिलाएँ और फिर एक बदले हुए संकेत से नतीजा निकालें।'
                : 'Goal · use both clues, then solve a changed case. The teacher decides when to reveal.'),
          ),
          for (final i in round.away)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: copy(
                'Team $i  →  ${desks["$i"] == null ? "Teacher desk" : "Device ${desks["$i"]}"}',
                color: gold,
              ),
              subtitle: copy(
                hindi ? 'साझा फ़ोन बदलें' : 'Change sharing access',
              ),
              children: [
                actions([
                  for (final id in [
                    0,
                    ...(r['joined'] as List).cast<String>().map(int.parse),
                  ])
                    if (id == 0 || !round.away.contains(id))
                      TextButton(
                        onPressed: () => send('desk', "${r['rev']}.$i.$id"),
                        child: Text(id == 0 ? 'Teacher' : 'Device $id'),
                      ),
                ]),
              ],
            ),
        ],
        for (final m in missions)
          if (m['state'] != 'vote' || !host && m['id'] != role)
            CaseCard(
              r,
              m,
              role,
              send,
              hindi: hindi,
              key: ValueKey("${m['id']}.${m['state']}.${r['rev']}"),
            ),
      ]),
      pad: 16,
      border: mint.withValues(alpha: .32),
    );
  }
}

class CaseCard extends StatelessWidget {
  final Json r, m;
  final int role;
  final SendAction send;
  final bool hindi;
  const CaseCard(
    this.r,
    this.m,
    this.role,
    this.send, {
    this.hindi = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final id = m['id'], shared = role != 0 && role != id, state = m['state'];
    final label = hindi
        ? 'टीम $id${shared ? " · फ़ोन दें" : ""}'
        : 'Team $id${shared ? " · pass the phone" : ""}';
    if (state == 'verified') {
      return copy(
        (hindi ? '✓ $label · तुलना सही है' : '✓ $label · comparison verified'),
        color: mint,
      );
    }
    if (state == 'review' && !shared) {
      return copy(
        '$label · check your prediction against both observations. Revise on the original device or ask the teacher.',
        color: gold,
      );
    }
    if (state == 'vote' || state == 'review') {
      return stack([
        const Divider(color: line),
        title(label, size: 20),
        if (state == 'review')
          copy(
            (hindi
                ? 'एक संकेत मेल नहीं खाता। दोनों माप देखें और फिर कोशिश करें।'
                : 'One clue disagrees. Check both observations and try again.'),
            color: gold,
          ),
        copy(
          (hindi
              ? 'खुद चुनें। भेजने से पहले टीम $id से पूछें।'
              : 'Choose independently. Confirm with Team $id before sending.'),
        ),
        PlanetRow(
          clues: false,
          pick: (v) async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text('Team $id · ${worlds[v].label}?'),
                content: Text(
                  hindi
                      ? 'इस टीम का अनुमान दर्ज करें?'
                      : 'Submit this group’s own prediction?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(hindi ? 'वापस' : 'Back'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(hindi ? 'अनुमान भेजें' : 'Send prediction'),
                  ),
                ],
              ),
            );
            if (ok == true) await send('share', "${r['rev']}.$id.$v");
          },
        ),
      ]);
    }
    final sky = m['sky'] == true;
    final prompt = sky
        ? (hindi
              ? 'समय वही है। चाँद का नतीजा उलट दें। अब कौन सा ग्रह होगा?'
              : 'Same swing time. Reverse the moon observation. Which world fits now?')
        : (hindi
              ? 'चाँद का नतीजा वही है। पाँच और आठ सेकंड आपस में बदलें। अब कौन सा ग्रह होगा?'
              : 'Same moon observation. Swap five seconds and eight seconds. Which world fits now?');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      initiallyExpanded: role != 0,
      title: copy(
        '$label · ${state == "peer" ? "ask for help" : "change one clue"}',
        color: gold,
      ),
      children: [
        if (state == 'peer')
          copy(
            hindi
                ? 'जो संकेत नहीं बदला, उसे ${m["partner"] == "teacher" ? "शिक्षक" : "टीम ${m['partner']}"} को समझाएँ। फिर साथ में कोशिश करें।'
                : 'Explain the unchanged clue to ${m["partner"] == "teacher" ? "the teacher" : "Team ${m["partner"]}"}. Then try together.',
            color: mint,
          ),
        if (state != 'compare')
          copy(
            sky
                ? (hindi
                      ? 'एक ही समय वाले दो ग्रहों में से दूसरा चुनें।'
                      : 'Keep the two worlds with the original timing. Switch to the other one.')
                : (hindi
                      ? 'चाँद का नतीजा वही रखते हुए दोनों समय की तुलना करें।'
                      : 'Keep the moon result fixed. Compare the two clocks.'),
            color: ice,
          ),
        copy(prompt, color: paper),
        PlanetRow(
          clues: false,
          pick: (v) => send('explain', "$id.${r['rev']}.$v"),
        ),
      ],
    );
  }
}

/// Simulations operate only on the teacher's own judge room. Never disconnect
/// a client or replace a report from a joined team.
class Challenge extends StatelessWidget {
  final Flight a;
  const Challenge(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = a.room,
        flags = Set<int>.from(r['flags'] ?? []),
        away = Set<int>.from(r['away']);
    final pending = a.tasks
        .where((t) => t['status'] == 'waiting' && !away.contains(t['owner']))
        .toList();
    final bad = pending
        .where(
          (t) =>
              !r['joined'].contains(t['owner'].toString()) &&
              !flags.contains(t['owner']),
        )
        .firstOrNull;
    void control(Set<int> failed, int seconds, int protect) {
      a.send('control', "${r['rev']}|${failed.join(',')}|$protect|$seconds|1");
    }

    return stack([
      tag('Judge’s challenge   /   Live room', color: gold),
      small,
      title(
        r['arena'] == true
            ? a.tr('50 students · 10 phones', '50 विद्यार्थी · 10 फ़ोन')
            : 'Break my classroom',
        size: 22,
      ),
      if (r['arena'] == true) ...[
        copy(
          a.tr(
            'Invite by QR first. Flag any two devices, run the available teams, then approve a rescue and run again.',
            'पहले QR से जुड़ें। दो फ़ोन बंद करें, बाकी टीमें चलाएँ और फिर बचाव स्वीकार करें।',
          ),
          size: 13,
        ),
        small,
        actions([
          action(
            a.tr('Run unjoined teams', 'बाकी टीमें चलाएँ'),
            () => a.send('simulate', r['rev']),
            icon: Icons.play_arrow,
          ),
          copy(
            '${r['joined'].length} linked · ${r["simulatedCount"] ?? 0} simulated reports',
            size: 13,
            color: ice,
          ),
        ]),
        small,
      ],
      copy(
        'Flag a phone to simulate a failure. Tap again to restore it.',
      ),
      small,
      actions([
        for (int i = 1; i <= r['teams']; i++)
          MotionTarget(
            enabled: !away.contains(i),
            child: FilterChip(
              label: Text('Team $i'),
              selected: flags.contains(i),
              onSelected: away.contains(i)
                  ? null
                  : (on) {
                      final ids = {...flags};
                      if (on) {
                        ids.add(i);
                      } else {
                        ids.remove(i);
                      }
                      control(ids, -1, r['support']);
                    },
            ),
          ),
      ]),
      actions([
        TextButton(
          onPressed: () => control(flags, 45, r['support']),
          child: const Text('45 seconds left'),
        ),
        TextButton(
          onPressed: () => control({}, 0, 0),
          child: const Text('Clear constraints'),
        ),
        TextButton(
          onPressed: () => control(
            {
              for (int i = 1; i <= r['teams']; i++)
                if (!away.contains(i)) i,
            },
            -1,
            0,
          ),
          child: const Text('All phones fail'),
        ),
        if (bad != null)
          TextButton(
            onPressed: () {
              final j = Packet.decode(bad['ticket']);
              a.send(
                'report',
                Packet.report(j, j['signal'] == 0 ? 1 : 0, [0, 0, 0, 0]),
              );
            },
            child: Text('Simulate bad reading · T${bad["owner"]}'),
          ),
      ]),
      copy(
        '${flags.difference(away).length} flagged  ·  ${away.length} covered',
        color: ice,
      ),
    ]);
  }
}

class WhatIf extends StatelessWidget {
  final Json item;
  const WhatIf(this.item, {super.key});
  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: copy('What if?  ·  ${item["title"]}', color: gold),
    subtitle: copy('Historical simulation · no changes to this class'),
    children: [
      routes(item),
    ],
  );
}

class Watershed extends StatefulWidget {
  final Json samples;
  final List<String> sites, instruments;
  const Watershed(this.samples, this.sites, this.instruments, {super.key});
  @override
  State<Watershed> createState() => _Watershed();
}

class _Watershed extends State<Watershed> {
  int site = 0;
  @override
  Widget build(BuildContext context) {
    final readings = widget.samples.entries
        .where((e) => e.value == site)
        .map((e) => widget.instruments[int.parse(e.key) - 1])
        .toList();
    return box(
      stack([
        tag('Catchment   /   Simulated signals', color: mint),
        SizedBox(
          height: 115,
          child: CustomPaint(
            painter: _River(site),
            child: Row(
              children: [
                for (int i = 0; i < 3; i++)
                  Expanded(
                    child: Align(
                      alignment: Alignment(0, (i - 1) * .8),
                      child: IconButton.filled(
                        tooltip: widget.sites[i],
                        onPressed: () => setState(() => site = i),
                        style: IconButton.styleFrom(
                          backgroundColor: i == site ? gold : ice,
                        ),
                        icon: Icon(
                          [Icons.landscape, Icons.waves, Icons.water_drop][i],
                          color: ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions([
          for (int i = 0; i < 3; i++)
            ChoiceChip(
              label: Text(widget.sites[i]),
              selected: site == i,
              onSelected: (_) => setState(() => site = i),
            ),
        ]),
        small,
        copy(
          '${widget.sites[site]} · ${readings.length} / ${widget.samples.length} reports point here',
          color: paper,
        ),
        if (readings.isNotEmpty) copy(readings.join(' · ')),
        if (readings.length == 1 && widget.samples.length == 6)
          copy(
            'Only one instrument points here. Repeat it before drawing conclusions.',
            color: gold,
          ),
      ]),
    );
  }
}

class _River extends CustomPainter {
  final int site;
  _River(this.site);
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(0, 12)
      ..cubicTo(
        s.width * .37,
        2,
        s.width * .32,
        s.height * .53,
        s.width * .5,
        s.height * .5,
      )
      ..cubicTo(
        s.width * .74,
        s.height * .45,
        s.width * .6,
        s.height,
        s.width,
        s.height * .79,
      );
    for (final w in [28.0, 16.0, 5.0]) {
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = ice.withValues(alpha: w == 4 ? .75 : .12),
      );
    }
    for (int i = 0; i < 3; i++) {
      c.drawCircle(
        Offset((i + .5) * s.width / 3, s.height / 2 + (i - 1) * 27),
        i == site ? 33 : 26,
        Paint()..color = (i == site ? gold : ice).withValues(alpha: .18),
      );
    }
  }

  @override
  bool shouldRepaint(_River old) => old.site != site;
}

/// A cooperative second pass. Each verified observation remains available
/// for other teams to reason from, even if the collecting phone has gone.
class Fieldwork extends StatelessWidget {
  final Flight a;
  const Fieldwork(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final completed = List<int>.from(a.room['field'] ?? []);
    final tasks = a.tasks;
    final e = Evidence(tasks);
    final tr = a.tr;
    final done = completed.length == tasks.length;
    return box(
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: tag(tr('Science mosaic', 'विज्ञान पहेली'), color: mint),
        subtitle: copy(
          done
              ? tr('All investigations verified', 'सभी जाँचें सत्यापित')
              : '${completed.length} / ${tasks.length}  ·  ${tr("distinct investigations", "अलग-अलग जाँचें")}',
        ),
        children: [
          copy(
            tr(
              'Optional before reveal. Pool every report. Pass the phone to the named team for its own investigation.',
              'ग्रह बताने से पहले वैकल्पिक अभ्यास। सभी रिपोर्ट साझा करें और बताई गई टीम को फ़ोन दें।',
            ),
          ),
          small,
          actions([
            for (final t in tasks)
              chip(
                completed.contains(t['id'])
                    ? Icons.star
                    : Icons.circle_outlined,
                'T${t["id"]}',
                completed.contains(t['id']) ? gold : muted,
              ),
          ]),
          small,
          copy(
            '${e.clockLabel}   ·   ${e.covered} / ${e.sectors} ${tr("sky sectors", "आकाश क्षेत्र")}',
          ),
          for (final t in tasks)
            if (a.role == 0 ||
                a.role == t['id'] ||
                a.room['desks']?['${t["id"]}'] == a.role)
              Builder(
                builder: (context) {
                  final id = t['id'] as int,
                      item = fieldTask(e, id, hindi: a.hindi);
                  return ExpansionTile(
                    key: ValueKey('field-$id-${completed.contains(id)}'),
                    initiallyExpanded: a.role != 0 && !completed.contains(id),
                    tilePadding: EdgeInsets.zero,
                    leading: Icon(
                      completed.contains(id) ? Icons.verified : Icons.science,
                      color: completed.contains(id) ? mint : ice,
                    ),
                    title: copy('T$id   /   ${item.title}', color: paper),
                    children: [
                      copy(item.question),
                      small,
                      if (completed.contains(id))
                        copy('✓  ${item.answer}', color: mint)
                      else ...[
                        NumericAnswer(
                          tr('Send finding', 'उत्तर भेजें'),
                          (n) => a.send('field', "$id.${t['attempt']}.$n"),
                        ),
                        ExpansionTile(
                          title: copy(tr('Hint', 'संकेत')),
                          children: [copy(item.hint, color: ice)],
                        ),
                      ],
                    ],
                  );
                },
              ),
        ],
      ),
      pad: 14,
    );
  }
}

class NumericAnswer extends StatefulWidget {
  final String label;
  final ValueChanged<int> submit;
  const NumericAnswer(this.label, this.submit, {super.key});
  @override
  State<NumericAnswer> createState() => _NumericAnswer();
}

class _NumericAnswer extends State<NumericAnswer> {
  int? value;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(
        width: 115,
        child: TextField(
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: const InputDecoration(hintText: '123'),
          onChanged: (v) => setState(() => value = int.tryParse(v)),
        ),
      ),
      action(widget.label, value == null ? null : () => widget.submit(value!)),
    ],
  );
}
