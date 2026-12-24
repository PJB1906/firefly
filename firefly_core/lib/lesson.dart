import 'dart:math';

/// Small multinomial naive Bayes classifier. Examples are authored here, never
/// collected from students. Equal priors and add-one smoothing, no API keys.
enum FocusArea {
  gravity('Gravity & precision', [
    'compare mass and gravity with a pendulum',
    'time five swings and measure the period',
    'explain weight length timing and force',
    'compare weaker gravity at different masses',
    'round clock measurements and discuss precision',
    'swing time gravity pendulum mass',
    'गुरुत्व लोलक समय द्रव्यमान',
  ], 'Compare timers with different masses. Does a heavier bob swing faster?'),
  orbit('Orbital evidence', [
    'observe moons and satellite motion',
    'survey the sky for missing moons',
    'use orbit frames to check moving objects',
    'search sectors for a natural satellite',
    'detect motion against fixed stars',
    'explain when no moon is visible in a sector',
    'चंद्रमा तारे उपग्रह कक्षा',
  ], 'Ask each sector for a trace. Can one empty frame rule out every moon?'),
  reasoning(
    'Scientific reasoning',
    [
      'predict a planet and defend the claim',
      'combine evidence to find the mystery planet',
      'test a hypothesis and justify a conclusion',
      'work together to compare independent clues',
      'identify the planet from two observations',
      'which evidence rules out the other world',
      'ग्रह प्रमाण अनुमान खोज',
    ],
    'Ask for two candidates after the first clue. Which observation could break the tie?',
  );

  const FocusArea(this.label, this.examples, this.prompt);
  final String label, prompt;
  final List<String> examples;
}

class GoalModel {
  static final shared = GoalModel();
  final _freq = <FocusArea, Map<String, int>>{};
  final _total = <FocusArea, int>{};
  final _vocab = <String>{};
  Iterable<String> _words(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^a-z\u0900-\u097f]+'))
      .where(
        (w) =>
            w.length > 2 &&
            !const [
              'the',
              'for',
              'and',
              'with',
              'from',
              'how',
              'are',
              'can',
              'one',
            ].contains(w),
      );
  GoalModel() {
    for (final f in FocusArea.values) {
      final bag = _freq[f] = <String, int>{};
      for (final word in _words(f.examples.join(' '))) {
        bag[word] = (bag[word] ?? 0) + 1;
        _vocab.add(word);
      }
      _total[f] = bag.values.reduce((a, b) => a + b);
    }
  }
  FocusArea infer(String goal) {
    final tokens = _words(goal).where(_vocab.contains).toList();
    if (tokens.isEmpty) return FocusArea.reasoning;
    double score(FocusArea f) => tokens.fold(
      0.0,
      (sum, w) =>
          sum + log(((_freq[f]![w] ?? 0) + 1) / (_total[f]! + _vocab.length)),
    );
    return FocusArea.values.reduce((a, b) => score(a) > score(b) ? a : b);
  }
}
