part of 'main.dart';

class Lobby extends StatelessWidget {
  final Flight app;
  const Lobby(this.app, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (ctx, c) {
      final w = c.maxWidth, h = c.maxHeight;
      final phone = w < 730;
      final edge = phone ? 22.0 : math.max(46.0, w * .071);
      final fs = phone
          ? math.min(64.0, w * .15)
          : math.min(w * .079, math.min(126.0, h * .14));
      final tr = app.tr;
      final intro = stack([
        expeditionTag(tr('Mission 01', 'अभियान 01')),
        const SizedBox(height: 17),
        Text.rich(
          TextSpan(
            text: tr('Mystery', 'रहस्यमय'),
            children: [
              TextSpan(text: tr('\nPlanet', ' ग्रह')),
              const TextSpan(
                text: '✦',
                style: TextStyle(color: flare, fontSize: 32),
              ),
            ],
          ),
          style: face(
            fs,
            display: true,
            weight: 800,
            height: app.hindi ? 1.14 : .96,
            tracking: -fs * .011,
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: phone ? w : math.min(w * .42, 450),
          ),
          child: copy(
            tr(
              'Our lander lost its coordinates. Can your class identify the planet using gravity and the night sky?',
              'आपका यान कहाँ उतरा? गुरुत्व मापें और उपग्रह खोजकर ग्रह की पहचान करें।',
            ),
            size: phone ? 16 : 18,
            color: const Color(0xffdee5db),
          ),
        ),
        const SizedBox(height: 26),
        actions([
          action(
            tr('Rescue a classroom', 'कक्षा बचाएँ'),
            () => app.go('judge'),
            icon: Icons.play_arrow_rounded,
          ),
          action(
            tr('Host a class', 'कक्षा बनाएँ'),
            () => app.go('host'),
            icon: Icons.groups_2_rounded,
            secondary: true,
          ),
          action(
            tr('Join a team', 'टीम से जुड़ें'),
            () => app.go('join'),
            icon: Icons.hub_outlined,
            secondary: true,
          ),
        ]),
        small,
        TextButton.icon(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (c) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
                child: stack([
                  tag(tr('More missions', 'अन्य अभियान')),
                  gap,
                  for (final entry in <(String, VoidCallback)>[
                    ('Judge Mode', () => app.go('judge')),
                    ('Try the two-screen demo', () => app.go('showcase')),
                    ('Mission Blackout', app.blackout),
                    ('Live Blackout', () => app.mission('live')),
                    ('Hybrid Blackout', () => app.mission('hybrid')),
                    ('The Last Drop', () => app.mission('water')),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.$1),
                      trailing: const Icon(Icons.arrow_forward, size: 18),
                      onTap: () {
                        Navigator.pop(c);
                        entry.$2();
                      },
                    ),
                ]),
              ),
            ),
          ),
          icon: const Icon(Icons.grid_view_rounded, size: 15),
          label: Text(tr('More missions', 'अन्य अभियान')),
        ),
        if (phone && app.saved)
          TextButton.icon(
            onPressed: app.resume,
            icon: const Icon(Icons.history),
            label: const Text('Resume mission'),
          ),
      ]);
      Widget entry(
        IconData icon,
        Color color,
        String label,
        String subtitle,
        String page,
      ) => MotionTarget(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              if (page == 'single') {
                await app.launch();
              } else if (page == 'film') {
                final ok = await launchUrl(
                  Uri.parse(
                    'https://pjb1906.github.io/firefly/',
                  ),
                  mode: LaunchMode.externalApplication,
                );
                if (!ok) notice('Open the demo from the Firefly repository.');
              } else {
                app.go(page);
              }
            },
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: phone ? 12 : 18,
                vertical: phone ? 12 : 20,
              ),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 23),
                  ),
                  space,
                  Expanded(
                    child: stack([
                      Text(label, style: face(16, weight: 730)),
                      if (phone || w > 970) copy(subtitle, size: 13),
                    ]),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 19,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final choices = [
        entry(
          Icons.play_circle_outline_rounded,
          ice,
          tr('Watch the film', 'फ़िल्म देखें'),
          tr('Narrated tour · MP4', 'आवाज़ के साथ · MP4'),
          'film',
        ),
        entry(
          Icons.rocket_launch_outlined,
          lilac,
          tr('Start solo mission', 'अकेले खेलें'),
          tr('Explore on your own', 'अकेले खोजें'),
          'single',
        ),
        entry(
          Icons.qr_code_scanner_rounded,
          gold,
          tr('Offline lab', 'ऑफ़लाइन प्रयोग'),
          tr('Scan an assignment', 'असाइनमेंट स्कैन करें'),
          'offline',
        ),
      ];
      final doors = ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: phone ? 0 : 10,
            sigmaY: phone ? 0 : 10,
          ),
          child: box(
            phone
                ? stack([
                    choices[0],
                    const Divider(height: 1, color: line),
                    choices[1],
                    const Divider(height: 1, color: line),
                    choices[2],
                  ])
                : Row(
                    children: [
                      for (final e in choices) ...[
                        if (e != choices.first)
                          Container(width: 1, height: 40, color: line),
                        Expanded(child: e),
                      ],
                    ],
                  ),
            pad: 5,
            color: const Color(0xcb061b21),
          ),
        ),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          if (phone)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: math.min(h * .57, 460),
              child: Image.asset(
                'assets/expedition.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(.99, 0),
              ),
            )
          else
            Image.asset(
              'assets/expedition.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(.70, .22),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: phone
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x7004161c),
                        Colors.transparent,
                        ink,
                        ink,
                      ],
                      stops: [0, .17, math.min(.57, 450 / h), 1],
                    )
                  : const LinearGradient(
                      colors: [
                        Color(0x8403151b),
                        Color(0x2003151b),
                        Colors.transparent,
                      ],
                      stops: [0, .4, .7],
                    ),
            ),
          ),
          if (app.bright) const ColoredBox(color: Color(0x63000818)),
          if (!phone && !app.bright) const Motes(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, view) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: view.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      edge,
                      phone ? 12 : 24,
                      edge,
                      phone ? 24 : 32,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Header(app, home: true),
                        Padding(
                          padding: EdgeInsets.only(
                            top: phone ? math.min(255, h * .31) : 34,
                            bottom: phone ? 28 : 44,
                          ),
                          child: TweenAnimationBuilder<double>(
                            duration: Duration(
                              milliseconds:
                                  MediaQuery.disableAnimationsOf(context)
                                  ? 0
                                  : 740,
                            ),
                            curve: Curves.easeOutCubic,
                            tween: Tween(begin: 0, end: 1),
                            builder: (_, v, child) => Transform.translate(
                              offset: Offset(0, (1 - v) * 20),
                              child: Opacity(opacity: v, child: child),
                            ),
                            child: intro,
                          ),
                        ),
                        doors,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class Setup extends StatefulWidget {
  final Flight app;
  const Setup(this.app, {super.key});
  @override
  State<Setup> createState() => _SetupState();
}

class _SetupState extends State<Setup> {
  int teams = 2, count = 10, target = -1, minutes = 20;
  final goal = TextEditingController(
    text: 'Find the planet from gravity and moon observations.',
  );
  @override
  void dispose() {
    goal.dispose();
    super.dispose();
  }

  Widget stepper(
    String name,
    int current,
    int low,
    int high,
    ValueChanged<int> set,
  ) => Row(
    children: [
      Expanded(child: copy(name, color: paper)),
      IconButton(
        tooltip: 'Decrease $name',
        onPressed: current > low
            ? () => setState(() => set(current - 1))
            : null,
        icon: const Icon(Icons.remove_circle_outline),
      ),
      SizedBox(width: 43, child: Center(child: title('$current', size: 21))),
      IconButton(
        tooltip: 'Increase $name',
        onPressed: current < high
            ? () => setState(() => set(current + 1))
            : null,
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scene(
      app,
      Split(
        stack([
          tag('Teacher studio', color: gold),
          small,
          title('Host a class', size: 41),
          gap,
          box(
            stack([
              TextField(
                controller: goal,
                onChanged: (_) => setState(() {}),
                maxLength: 130,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Learning goal'),
              ),
              actions([
                for (final size in [10, 25, 50])
                  ChoiceChip(
                    label: Text('$size students'),
                    selected: count == size,
                    onSelected: (_) => setState(() {
                      count = size;
                      teams = size ~/ 5;
                    }),
                  ),
              ]),
              small,
              stepper('Students', count, teams, 100, (n) => count = n),
              stepper(
                'Team devices',
                teams,
                2,
                math.min(count, 10),
                (n) => teams = n,
              ),
              stepper('Minutes', minutes, 5, 60, (n) => minutes = n),
              gap,
              DropdownButtonFormField<int>(
                initialValue: -1,
                decoration: const InputDecoration(
                  labelText: 'Private destination',
                ),
                items: [
                  const DropdownMenuItem(value: -1, child: Text('Surprise me')),
                  for (final w in worlds)
                    DropdownMenuItem(value: w.index, child: Text(w.label)),
                ],
                onChanged: (n) => setState(() => target = n!),
              ),
            ]),
          ),
        ]),
        box(
          stack([
            const Icon(Icons.auto_awesome_rounded, size: 33, color: gold),
            gap,
            title('Flight director', size: 29),
            small,
            copy(
              '$count students · $teams teams · up to ${(count / teams).ceil()} per phone',
            ),
            gap,
            tag(GoalModel.shared.infer(goal.text).label, color: gold),
            small,
            copy(GoalModel.shared.infer(goal.text).prompt, color: paper),
            gap,
            for (final i in [0, 1])
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: box(
                  stack([
                    tag(
                      i == 0 ? 'Gravity lab' : 'Orbit lab',
                      color: i == 0 ? ice : lilac,
                    ),
                    small,
                    copy(
                      teams < i + 3
                          ? 'Team ${i + 1}'
                          : 'Teams ${[for (int n = i + 1; n <= teams; n += 2) n].join(', ')}',
                      color: paper,
                    ),
                    small,
                    copy(
                      i == 0
                          ? teams == 2
                                ? 'Time five complete swings.'
                                : 'Repeat the five-swing trial with different masses.'
                          : teams < 4
                          ? 'Survey the whole sky in three exposures.'
                          : 'Divide the sky into ${teams ~/ 2} sectors and compare exposures.',
                      size: 14,
                    ),
                  ]),
                  pad: 15,
                  color: ink,
                ),
              ),
            copy(
              '${(minutes * .6).floor()} min to explore · ${minutes - (minutes * .6).floor()} min to pool evidence and vote.',
            ),
            gap,
            action(
              'Launch classroom',
              () => app.launch(
                teams: teams,
                count: count,
                target: target,
                single: false,
                goal: '$minutes min · ${goal.text.trim()}',
              ),
              icon: Icons.rocket_launch_outlined,
              wide: true,
            ),
          ]),
        ),
      ),
      limit: 990,
    );
  }
}

class Join extends StatefulWidget {
  final Flight app;
  const Join(this.app, {super.key});
  @override
  State<Join> createState() => _JoinState();
}

class _JoinState extends State<Join> {
  int team = 1;
  late final CommandLink entry;
  @override
  void initState() {
    super.initState();
    entry = widget.app.takeLobby();
    final invite = Uri.base.queryParameters['join'] ?? '';
    if (RegExp(r'^[A-Z2-9]{7}$').hasMatch(invite)) code.text = invite;
  }

  final code = TextEditingController();
  @override
  void dispose() {
    entry.close();
    code.dispose();
    super.dispose();
  }

  void submit() {
    final pin = code.text.trim().toUpperCase();
    if (pin.length != 7) {
      notice('Enter the seven-character room code.');
      return;
    }
    widget.app.join(pin, team, entry);
  }

  @override
  Widget build(BuildContext context) => Scene(
    widget.app,
    FieldSheet(
      stack([
        expeditionTag('Classroom'),
        gap,
        title('Join a team'),
        small,
        copy(
          'Enter the code on the teacher’s board and select your assigned number.',
        ),
        gap,
        TextField(
          controller: code,
          maxLength: 7,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Room code'),
          onSubmitted: (_) => submit(),
        ),
        DropdownButtonFormField(
          initialValue: 1,
          decoration: const InputDecoration(labelText: 'Team number'),
          items: [
            for (int i = 1; i <= 10; i++)
              DropdownMenuItem(value: i, child: Text('Team $i')),
          ],
          onChanged: (n) => team = n!,
        ),
        gap,
        action('Join mission', submit, icon: Icons.arrow_forward, wide: true),
        small,
        TextButton.icon(
          onPressed: () => widget.app.go('offline'),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan an offline assignment'),
        ),
      ]),
    ),
    limit: 480,
  );
}
