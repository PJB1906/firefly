part of 'main.dart';

Future<void> showDirector(
  BuildContext context,
  Flight app, {
  String initial = '',
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (c) => DirectorDesk(app, initial: initial),
);

class DirectorDesk extends StatefulWidget {
  final Flight app;
  final String initial;
  const DirectorDesk(this.app, {super.key, this.initial = ''});
  @override
  State<DirectorDesk> createState() => _DirectorDeskState();
}

class _DirectorDeskState extends State<DirectorDesk>
    with WidgetsBindingObserver {
  final prompt = TextEditingController();
  final recorder = AudioRecorder();
  Flight get app => widget.app;
  late final code = app.code;
  late final keyToken = app.room['key'] as String;
  bool get hasVoice => app.room['providers']?['voice'] == true;
  bool get hasModel => app.room['providers']?['router'] == true;
  bool get hasClaude => app.room['providers']?['claude'] == true;
  String provider = 'local';
  bool get free => provider == 'free';
  bool get complex => Brief.parse(
    prompt.text.trim(),
    count,
  ).complexRecovery(prompt.text.trim());
  bool recording = false, stopping = false;
  late String language = app.hindi ? 'hi' : 'both';
  String? heard;
  int get count => app.room['teams'];
  bool get unclear =>
      !app.solo && heard != null && TeamSpeech.needsTeam(prompt.text, count);
  int seconds = 0;
  Timer? countdown;
  StreamSubscription<Uint8List>? mic;
  final samples = BytesBuilder(copy: true);
  Uint8List? clip;
  String? error, busy;
  Json? plan;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    prompt.text = widget.initial;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    countdown?.cancel();
    mic?.cancel();
    recorder.dispose();
    prompt.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (recording &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      unawaited(finish());
    }
  }

  void edit(String text) {
    setState(() {
      heard = null;
      prompt.text = text;
      error = null;
      plan = null;
    });
  }

  Future<void> begin() async {
    setState(() {
      error = null;
      plan = null;
      busy = 'Checking microphone access';
    });
    try {
      if (!await recorder.hasPermission()) {
        throw const FormatException(
          'Allow microphone access or type your request.',
        );
      }
      if (!mounted) return;
      samples.clear();
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      if (!mounted) {
        await recorder.stop();
        return;
      }
      mic = stream.listen(
        (chunk) {
          final left = 288000 - samples.length;
          if (left > 0) {
            samples.add(chunk.length > left ? chunk.sublist(0, left) : chunk);
          }
          if (samples.length >= 288000 && recording) unawaited(finish());
        },
        onError: (_) {
          if (recording) unawaited(finish());
        },
      );
      setState(() {
        recording = true;
        seconds = 0;
      });
      countdown = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => seconds = t.tick);
        if (t.tick >= 9) unawaited(finish());
      });
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'No microphone available here. Try typing instead.';
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> finish() async {
    if (stopping || !recording) return;
    stopping = true;
    countdown?.cancel();
    try {
      await recorder.stop();
      await mic?.cancel();
      mic = null;
      clip = samples.takeBytes();
      if (clip!.length < 6400) {
        clip = null;
        error = 'That recording was too short. Try again.';
      }
    } catch (_) {
      clip = null;
      error = 'Recording failed. Try typing instead.';
    } finally {
      if (mounted) {
        setState(() {
          recording = false;
          stopping = false;
        });
      }
    }
  }

  Future<void> request(String name) async {
    final text = prompt.text.trim();
    if (name == 'consult' && text.isEmpty) {
      setState(() => error = 'Enter a request or choose one below.');
      return;
    }
    FocusScope.of(context).unfocus();
    final current = plan;
    final payload = switch (name) {
      'approve' => [
        current!['rev'],
        current['intent'],
        current['topic'],
        (current['teams'] as List).join(','),
        approvalStamp(current),
      ].join('|'),
      'transcribe' => '$language:${base64Encode(clip!)}',
      _ => '$provider:$text',
    };
    setState(() {
      busy = switch (name) {
        'approve' => 'Checking the current room',
        'transcribe' => 'Gnani is listening to your clip',
        _ => switch (provider) {
          'local' => 'Comparing observations',
          'free' => 'Inspecting the room with OpenRouter',
          _ => 'Inspecting the room with Claude',
        },
      };
      if (name == 'consult' && provider == 'claude') {
        provider = 'local';
      }
      error = null;
    });
    try {
      final raw =
          await (name == 'approve'
                  ? app.dispatch(name, payload)
                  : client.flight.command(code, keyToken, name, payload))
              .timeout(const Duration(seconds: 23));
      if (!mounted) return;
      final response = app._parse(raw);
      if (name == 'transcribe') {
        clip = null;
        heard = response['transcript'];
        prompt.text = heard!;
        plan = null;
      } else if (name == 'approve') {
        app._apply(raw);
        Navigator.pop(context);
      } else {
        plan = response;
      }
    } on FormatException catch (e) {
      error = e.message;
      if (name == 'approve') plan = null;
    } catch (_) {
      error =
          'The connection was interrupted. Refresh the room before trying again.';
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Widget steps(Json p) {
    final changes = (p['steps'] as List).cast<String>();
    final tool = switch (p['inspection']) {
      'inspect_load' => 'Team workload',
      'inspect_evidence' => 'Lab coverage',
      'inspect_votes' => 'Vote comparison',
      _ => 'Evidence and workload',
    };
    return stack([
      actions([
        tag(p['engine'], color: mint),
        chip(Icons.fact_check_outlined, tool, ice),
      ]),
      if (p['fallback'] != null) ...[
        small,
        copy(p['fallback'], color: gold, size: 13),
      ],
      gap,
      FieldSheet(
        stack([
          expeditionTag('Flight plan'),
          gap,
          title(p['title'], size: 32),
          small,
          copy(p['diagnosis']),
        ], align: CrossAxisAlignment.stretch),
      ),
      small,
      if (p['options'] != null) routes(p),
      tracePanel(p),
      gap,
      for (final (i, line) in changes.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: ice.withValues(alpha: .12),
                child: Text(
                  '${i + 1}',
                  style: face(14, color: ice, weight: 750),
                ),
              ),
              space,
              Expanded(child: copy(line, color: paper, size: 16)),
            ],
          ),
        ),
      if (p['why'] != null) ...[small, copy(p['why'], size: 14)],
      if (p['button'] != null) ...[
        gap,
        action(
          p['button'],
          () => request('approve'),
          icon: Icons.check_circle_outline,
          wide: true,
        ),
      ],
      Center(
        child: TextButton.icon(
          onPressed: () => setState(() => plan = null),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Revise request'),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final examples = [
      if (!app.solo) 'Team 2 lost its phone',
      if (!app.solo && count >= 6 && hasClaude)
        'Teams 2 and 4 offline. Protect team 6. 45 seconds left.',
      if (app.tasks.any((t) => t['status'] == 'review')) 'Retry failed trials',
      if ((app.room['away'] as List? ?? []).isNotEmpty)
        'Restore team ${app.room['away'][0]}',
      'What should we do next?',
      'Quiz me on moons',
      'Check understanding',
    ];
    return PopScope(
      canPop: !recording && busy == null,
      child: Dialog(
        backgroundColor: ink,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: line),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(23),
            child: stack([
              Row(
                children: [
                  const SizedBox.square(
                    dimension: 44,
                    child: CustomPaint(painter: Mark()),
                  ),
                  space,
                  Expanded(
                    child: stack([
                      tag('Firefly', color: gold),
                      title('Flight director', size: 25),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: recording || busy != null
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              gap,
              RadioTrace(active: recording || busy != null),
              gap,
              if (error != null) ...[copy(error!, color: gold), gap],
              if (busy != null) ...[
                const LinearProgressIndicator(color: ice),
                gap,
                copy(busy!),
                gap,
              ] else if (plan != null)
                steps(plan!)
              else if (recording) ...[
                const SizedBox(height: 12),
                Center(child: title('0:0$seconds  /  0:09', color: gold)),
                gap,
                LinearProgressIndicator(value: seconds / 9, color: gold),
                gap,
                copy(
                  'Recording on this device. You can discard the clip before sending.',
                ),
                gap,
                action(
                  'Stop recording',
                  finish,
                  wide: true,
                  icon: Icons.stop_circle_outlined,
                ),
              ] else if (clip != null) ...[
                tag(
                  'Review · ${(clip!.length / 32000).toStringAsFixed(1)} seconds',
                ),
                gap,
                copy(
                  'Send this clip to Gnani for transcription? Only use your own voice. Leave out names and personal details.',
                ),
                gap,
                action(
                  'Transcribe with Gnani',
                  () => request('transcribe'),
                  icon: Icons.graphic_eq,
                  wide: true,
                ),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => clip = null),
                    child: const Text('Discard clip'),
                  ),
                ),
              ] else ...[
                copy(
                  app.room['advice']['diagnosis'] ??
                      app.room['advice']['message'],
                  color: paper,
                ),
                gap,
                TextField(
                  controller: prompt,
                  onChanged: (_) {
                    setState(() => error = null);
                  },
                  maxLength: 200,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Your instruction',
                    hintText: app.solo
                        ? 'Which clue would help most?'
                        : 'Teams 2 and 4 lost their phones',
                  ),
                ),
                if (heard != null && !app.solo) ...[
                  if (heard != prompt.text) copy('Heard · $heard', size: 13),
                  if (unclear) ...[
                    tag('Team unclear · टीम चुनें', color: gold),
                    small,
                    copy(
                      'Select the team you meant or edit the instruction. No work will move until you approve.',
                      size: 14,
                    ),
                    small,
                    actions([
                      for (int i = 1; i <= count; i++)
                        ActionChip(
                          label: Text('Team $i'),
                          onPressed: () => setState(() {
                            error = null;
                            prompt.text = TeamSpeech.specify(prompt.text, i);
                          }),
                        ),
                    ]),
                  ] else if (TeamSpeech.numbers(prompt.text).isNotEmpty)
                    chip(
                      Icons.verified_outlined,
                      'Check team · ${TeamSpeech.numbers(prompt.text).join(', ')}',
                      mint,
                    ),
                  small,
                ],
                if (hasVoice) ...[
                  if (heard == null) ...[
                    actions([
                      for (final option in const {
                        'both': 'Auto',
                        'hi': 'हिन्दी',
                        'en': 'English',
                      }.entries)
                        ChoiceChip(
                          label: Text(
                            option.value,
                            style: face(
                              13,
                              color: provider == option.key ? ink : paper,
                              weight: 650,
                            ),
                          ),
                          selectedColor: ice,
                          checkmarkColor: ink,
                          selected: language == option.key,
                          onSelected: (_) =>
                              setState(() => language = option.key),
                        ),
                    ]),
                  ],
                  TextButton.icon(
                    onPressed: begin,
                    icon: const Icon(Icons.mic_none_rounded),
                    label: const Text('Record with Gnani · 9 s'),
                  ),
                  copy(
                    'Say the team number clearly. Check it before asking for a plan.',
                    size: 13,
                  ),
                ] else
                  copy(
                    'Gnani voice is unavailable. Typed instructions are active.',
                    size: 13,
                  ),
                gap,
                actions([
                  for (final s in examples)
                    ActionChip(label: Text(s), onPressed: () => edit(s)),
                ]),
                gap,
                if (hasClaude) ...[
                  tag('Review with', color: ice),
                  small,
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      for (final option in {
                        'local': 'Built-in',
                        if (hasModel) 'free': 'OpenRouter · free',
                        'claude': 'Claude · auto',
                      }.entries)
                        ChoiceChip(
                          label: Text(option.value),
                          selected: provider == option.key,
                          onSelected: (_) =>
                              setState(() => provider = option.key),
                        ),
                    ],
                  ),
                  small,
                  copy(switch (provider) {
                    'local' => 'No external model request.',
                    'free' =>
                      'Sends this instruction and limited class statistics to OpenRouter.',
                    _ =>
                      '${complex ? "Sonnet for a complex handoff" : "Haiku for routine requests"}. One call at most. Two per room, six shared daily. Sends text and class statistics. Leave out names.',
                  }, size: 13),
                  gap,
                ] else if (hasModel) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: copy('Use OpenRouter · free models', color: paper),
                    value: free,
                    onChanged: (v) =>
                        setState(() => provider = v ? 'free' : 'local'),
                  ),
                  copy(
                    free
                        ? 'Sends this instruction and limited class statistics to OpenRouter. Leave out private details.'
                        : 'The built-in planner uses this room’s evidence. No external model request.',
                    size: 13,
                  ),
                  gap,
                ] else ...[
                  tag('Built-in planner', color: mint),
                  gap,
                ],
                action(
                  switch (provider) {
                    'claude' =>
                      complex
                          ? 'Review with Sonnet · 1 paid call'
                          : 'Review with Haiku · 1 paid call',
                    _ => 'Review plan',
                  },
                  unclear ? null : () => request('consult'),
                  icon: Icons.auto_awesome_outlined,
                  wide: true,
                ),
              ],
            ], align: CrossAxisAlignment.stretch),
          ),
        ),
      ),
    );
  }
}

/// The key is the server's question ID. Only a new card requests scrolling.
/// A reply, hint, or unrelated room revision must preserve the reader's place.
class QuestionAnchor extends StatefulWidget {
  final bool active;
  final Widget child;
  const QuestionAnchor({
    required super.key,
    required this.active,
    required this.child,
  });

  static void reveal(BuildContext context) {
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    final card = context.findRenderObject();
    if (viewport is! RenderBox ||
        card is! RenderBox ||
        !card.hasSize ||
        !viewport.hasSize) {
      return;
    }
    final top = card.localToGlobal(Offset.zero, ancestor: viewport).dy;
    if (top >= 0 && top + card.size.height <= viewport.size.height) return;
    unawaited(
      Scrollable.ensureVisible(
        context,
        alignment: .05,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  State<QuestionAnchor> createState() => _QuestionAnchorState();
}

class _QuestionAnchorState extends State<QuestionAnchor> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) QuestionAnchor.reveal(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class Checkpoint extends StatelessWidget {
  final Flight app;
  const Checkpoint(this.app, {super.key});
  @override
  Widget build(BuildContext context) {
    final Json c = app.room['check'];
    final canAnswer = app.solo || app.role > 0;
    return box(
      stack([
        tag(
          c['auto'] == true ? 'Director · Vote check' : 'Director challenge',
          color: mint,
        ),
        if (c['resolved'] == true) ...[
          small,
          chip(Icons.verified_outlined, 'Votes now fit both clues', mint),
        ],
        small,
        title(c['question'], size: 21),
        gap,
        if (canAnswer) ...[
          if (c['own'] != true)
            actions([
              for (int i = 0; i < 2; i++)
                action(
                  c['options'][i],
                  () => app.send('respond', '${c['id']}.$i'),
                  secondary: true,
                ),
            ]),
          if (c['own'] != null) ...[
            small,
            copy(
              c['own']
                  ? 'Correct · ${c['hint']}'
                  : 'Hint · ${c['hint']} Try again.',
              color: c['own'] ? mint : gold,
            ),
          ],
        ] else ...[
          actions([
            chip(
              Icons.groups_outlined,
              c['responses'] == 1 ? '1 reply' : '${c['responses']} replies',
              ice,
            ),
            chip(Icons.check_circle_outline, '${c['correct']} correct', mint),
            chip(Icons.trending_up, '${c['recovered']} improved', gold),
          ]),
          small,
          copy(
            'Teams get a hint when they miss. An improved score counts a corrected response.',
            size: 13,
          ),
        ],
      ]),
      border: mint.withValues(alpha: .43),
    );
  }
}
