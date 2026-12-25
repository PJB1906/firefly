part of 'main.dart';

class JudgeEntry extends StatelessWidget {
  final Flight a;
  const JudgeEntry(this.a, {super.key});
  @override
  Widget build(BuildContext context) => Scene(
    a,
    stack([
      expeditionTag('Firefly  /  Judge Mode'),
      gap,
      title('Can you rescue a science class?', size: 36),
      gap,
      copy(
        'A phone fails halfway through the experiment. Keep the evidence and decide who takes over.',
        size: 18,
        color: paper,
      ),
      gap,
      Split(
        FieldSheet(
          stack([
            tag('01    /    One screen'),
            small,
            title('Rescue two teams', size: 25),
            small,
            copy(
              'Play both sides of a live room. A simulated phone failure will test your rescue plan.',
            ),
            small,
            action(
              'Start guided challenge',
              () => a.go('showcase'),
              icon: Icons.play_arrow_rounded,
            ),
            const Divider(color: line, height: 25),
            tag('Free play    /    Six teams'),
            small,
            title('Break my classroom', size: 23),
            small,
            copy(
              'Choose the failures. Protect a busy team. See how the Director changes the plan.',
            ),
            small,
            action(
              'Launch challenge',
              () => a.mission('challenge'),
              secondary: true,
              icon: Icons.bolt,
            ),
          ]),
        ),
        box(
          stack([
            tag(
              a.tr(
                '02   /   THE 50-STUDENT CHALLENGE',
                '02   /   50 विद्यार्थियों की चुनौती',
              ),
            ),
            small,
            title(
              a.tr('Give the judge a phone', 'जज को एक फ़ोन दें'),
              size: 24,
            ),
            copy(
              a.tr(
                'Invite a judge by QR. They can interrupt their own signal. Run the other teams as simulations.',
                'QR से जुड़ें और अपना सिग्नल रोकें। बाकी टीमों का सिमुलेशन चलाएँ।',
              ),
            ),
            small,
            action(
              a.tr('Host 10 teams', '10 टीमें शुरू करें'),
              () => a.mission('arena'),
              icon: Icons.hub_outlined,
            ),
            const Divider(color: line, height: 24),
            tag('03    /    TWO OR MORE DEVICES'),
            small,
            title('Try a real disconnection', size: 25),
            small,
            copy(
              'Host on this screen. Join Team 1 from a second device. Enable Autopilot, take the student offline for 25 seconds, then reconnect before approving.',
            ),
            gap,
            actions([
              action('Host live', () => a.mission('live'), secondary: true),
              action('Join a team', () => a.go('join'), secondary: true),
            ]),
          ]),
        ),
      ),
      gap,
      actions([
        action('Simulate two failures', a.blackout, secondary: true),
        action('Offline lab', () => a.go('offline'), secondary: true),
        action('The Last Drop', () => a.mission('water'), secondary: true),
      ]),
      TextButton(
        onPressed: () => a.go('home'),
        child: const Text('Explore all missions'),
      ),
    ]),
    limit: 1140,
  );
}

Widget progressGuide(int stage, VoidCallback reset) => box(
  stack([
    actions([
      tag('JUDGE MODE  /  ${stage + 1} OF 5'),
      TextButton(onPressed: reset, child: const Text('Reset challenge')),
    ]),
    ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: (stage + 1) / 5,
        color: mint,
        minHeight: 6,
      ),
    ),
    small,
    copy(
      const [
        'Join · two connected roles',
        'Experiment · release the pendulum and send the reading',
        'Disruption · Team 2 lost its phone. Review the automatic plan.',
        'Recover · complete the remaining sky survey',
        'Discover · both teams vote, change a clue and unlock the reveal',
      ][stage],
      color: paper,
    ),
  ]),
  pad: 14,
);

class CrewLab extends StatelessWidget {
  final Flight a;
  const CrewLab(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final roles = a.room['roles'] as Json? ?? {};
    final tr = a.tr;
    final total = roles.values.cast<int>().fold<int>(0, (s, n) => s + n);
    return box(
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: tag(tr('Crew relay', 'टीम की बारी'), color: mint),
        subtitle: copy(
          '$total / ${5 * a.tasks.length} · ${tr("role checks", "भूमिका अभ्यास")}',
        ),
        children: [
          copy(
            tr(
              'Pass the phone after each check. These count activities, not individual students. The teacher can record a group response here.',
              'हर प्रश्न के बाद फ़ोन अगले साथी को दें। गिनती गतिविधियों की है। शिक्षक भी उत्तर दर्ज कर सकते हैं।',
            ),
          ),
          for (final task in a.tasks)
            if (a.role == 0 ||
                a.role == task['id'] ||
                a.room['desks']?['${task['id']}'] == a.role) ...[
              small,
              role(task, roles[task['id'].toString()] ?? 0),
            ],
        ],
      ),
      pad: 14,
    );
  }

  Widget role(Json task, int step) {
    final id = task['id'], g = task['kind'] == 'gravity', tr = a.tr;
    final names = [
      tr('Operator', 'संचालक'),
      tr('Observer', 'पर्यवेक्षक'),
      tr('Recorder', 'लेखक'),
      tr('Skeptic', 'समीक्षक'),
      tr('Explainer', 'वक्ता'),
    ];
    if (step == 5) {
      return copy(
        'T$id · ✓ ${tr("All five checks complete", "पाँचों अभ्यास पूर्ण")}',
        color: mint,
      );
    }
    if (task['status'] != 'accepted') {
      return copy(
        'T$id · ${tr("Waiting for a verified reading", "माप की प्रतीक्षा")}',
      );
    }
    final questions = [
      tr(
        'Show your partner how to repeat the trial. Which control do you use?',
        'प्रयोग कैसे शुरू हुआ?',
      ),
      tr(
        g
            ? 'Point to the pendulum measurement that matters.'
            : 'Point to a fixed star. What do you compare with it?',
        'इस प्रयोग में क्या देखें?',
      ),
      tr('Which reading did the team record?', 'टीम का माप चुनें।'),
      tr(
        'A teammate says this one reading proves our planet. Is that reliable?',
        'क्या एक संकेत से हमेशा ग्रह तय हो सकता है?',
      ),
      tr(
        'Explain why we need another clue. What could separate the remaining worlds?',
        'दूसरा समूह क्या जाँचे?',
      ),
    ];
    final choices = <Map<int, String>>[
      {
        0: g ? tr('Release', 'छोड़ें') : tr('Advance frame', 'अगला चित्र'),
        1: tr('Vote', 'मत दें'),
      },
      {
        0: tr('Motion against stars', 'तारों के सापेक्ष गति'),
        1: tr('Swing time', 'दोलन का समय'),
      },
      if (g)
        {5: '5 s', 8: '8 s'}
      else
        {0: tr('Still', 'स्थिर'), 1: tr('Moving', 'गतिशील')},
      {
        0: tr('Yes, a single test proves it', 'हाँ, एक जाँच पर्याप्त है'),
        1: tr('No, two worlds can fit one clue', 'नहीं, दो ग्रह संभव हैं'),
      },
      {
        1: g
            ? tr('Repeat the same rounded time', 'वही समय फिर से लें')
            : tr('Repeat the same sky frame', 'वही आकाश चित्र फिर से देखें'),
        0: g
            ? tr('Moon movement', 'चाँद की गति')
            : tr('Swing time', 'दोलन का समय'),
      },
    ];
    return box(
      stack([
        tag('T$id  /  ${names[step]}  ·  ${step + 1}/5'),
        small,
        copy(questions[step], color: paper),
        small,
        if (step == 2 && g)
          NumericAnswer(
            tr('Record seconds', 'सेकंड दर्ज करें'),
            (n) => a.send('role', '$id.$step.$n'),
          )
        else
          actions([
            for (final e in choices[step].entries)
              action(
                e.value,
                a.busy ? null : () => a.send('role', '$id.$step.${e.key}'),
                secondary: true,
              ),
          ]),
      ]),
      pad: 12,
    );
  }
}

Widget timeline(Flight a) {
  final events = (a.room['events'] as List? ?? []).cast<Json>();
  String lineFor(Json e) => "+${e['s']}s   ·   R${e['r']}   ${e['text']}";
  return box(
    ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: tag('Mission replay'),
      subtitle: copy('${events.length} recorded changes · latest first'),
      children: [
        TextButton.icon(
          icon: const Icon(Icons.copy),
          onPressed: () async {
            await Clipboard.setData(
              ClipboardData(
                text: [
                  'Firefly · anonymous mission timeline',
                  ...events.map(lineFor),
                ].join('\n'),
              ),
            );
            notice('Timeline copied');
          },
          label: const Text('Copy anonymous summary'),
        ),
        Impact(a.room),
        for (final item in (a.room['alternatives'] as List? ?? []).reversed)
          WhatIf(item),
        for (final e in events.reversed)
          ListTile(
            dense: true,
            leading: const Icon(Icons.timeline, color: ice),
            title: copy(lineFor(e), color: paper),
          ),
      ],
    ),
    pad: 14,
  );
}

class Theatre extends ConsumerWidget {
  const Theatre({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(flight);
    if (a.room['tasks'] == null) return const SizedBox.shrink();
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: stack([
            actions([
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
              tag('FIREFLY    /    MISSION THEATRE'),
            ]),
            gap,
            Galaxy(a, large: true),
            gap,
            title(
              a.room['planet'] != null
                  ? 'Landfall complete'
                  : a.room['advice']['message'],
              size: 26,
            ),
            if ((a.room['tracking'] as List? ?? []).isNotEmpty)
              copy(a.room['tracking'][0]['status'], size: 20, color: mint),
          ]),
        ),
      ),
    );
  }
}
