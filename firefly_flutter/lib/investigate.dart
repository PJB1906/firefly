part of 'main.dart';

class Investigation extends StatelessWidget {
  final Flight app;
  const Investigation(this.app, {super.key});
  Future<void> compose(BuildContext context) async {
    final previous = await Local.read('teacher-case');
    if (!context.mounted) return;
    final labels = [
      app.tr('Observation question', 'प्रश्न'),
      app.tr('Supported answer', 'सही उत्तर'),
      app.tr('Alternative', 'दूसरा विकल्प'),
      app.tr('Evidence hint', 'संकेत'),
    ];
    final fields = [
      for (int i = 0; i < 4; i++)
        TextEditingController(text: previous is List ? previous[i] : ''),
    ];
    bool valid() =>
        fields.every((t) => t.text.trim().isNotEmpty) &&
        fields[1].text.trim() != fields[2].text.trim();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(app.tr('Create an investigation', 'नया प्रयोग')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                copy(
                  app.tr(
                    'One question per class. No personal details. The last template stays on this device.',
                    'एक प्रश्न। निजी जानकारी न दें। पिछला प्रश्न इस डिवाइस पर रहेगा।',
                  ),
                  size: 13,
                ),
                for (int i = 0; i < 4; i++)
                  TextField(
                    controller: fields[i],
                    decoration: InputDecoration(labelText: labels[i]),
                    maxLength: 160,
                    onChanged: (_) => update(() {}),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(app.tr('Cancel', 'रद्द करें')),
            ),
            TextButton(
              onPressed: valid()
                  ? () => Navigator.pop(ctx, [
                      for (final f in fields) f.text.trim(),
                    ])
                  : null,
              child: Text(app.tr('Publish to teams', 'टीमों को भेजें')),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await Local.save('teacher-case', result);
    if (context.mounted) await app.send('publishCase', jsonEncode(result));
  }

  @override
  Widget build(BuildContext context) {
    final task = app.room['case'] as Json?;
    if (task == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => compose(context),
          icon: const Icon(Icons.add, size: 16),
          label: Text(app.tr('Create an investigation', 'नया प्रयोग')),
        ),
      );
    }
    final own = task['own'];
    final tries = own?['tries'] ?? 0;
    return box(
      stack([
        tag(app.tr('Teacher investigation', 'शिक्षक का प्रश्न'), color: mint),
        small,
        copy(task['question'], color: paper),
        if (app.role == 0) ...[
          copy(
            '${task["count"]} responses · ${task["verified"]} verified',
            color: ice,
          ),
          if (task['review'].isNotEmpty)
            copy(
              'Discuss with teams ${task["review"].join(", ")}',
              color: gold,
            ),
        ] else if (own?['ok'] == true)
          copy(app.tr('Answer verified', 'सही उत्तर'), color: mint)
        else ...[
          if (tries > 0) copy(task['hint'], color: gold),
          if (tries < 2)
            for (int i = 0; i < 2; i++)
              TextButton(
                onPressed: () =>
                    app.send('caseVote', '${task["id"]}.$tries.$i'),
                child: Text(task['choices'][i]),
              )
          else
            copy(
              app.tr(
                'Discuss the evidence with your teacher.',
                'शिक्षक के साथ चर्चा करें।',
              ),
            ),
        ],
      ]),
    );
  }
}
