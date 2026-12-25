/// Ground device instructions in explicit classroom labels, never unrelated
/// numbers in the same sentence (ages, seconds, repetitions, group size).
abstract final class TeamSpeech {
  // Normalize ordinals only next to a team noun. A second observation,
  // for example, must never mark the second team's phone as missing.
  static const _ordinals = [
    'first|पहल[ाीे]',
    'second|दूसर[ाीे]',
    'third|तीसर[ाीे]',
    'fourth|चौथ[ाीे]',
    'fifth|पा[ँं]?चव[ाीे]',
    'sixth|छठ[ाीे]',
    'seventh|सातव[ाीे]',
    'eighth|आठव[ाीे]',
    'ninth|नौव[ाीे]',
    'tenth|दसव[ाीे]',
  ];
  static const _unit = r'(?:team|group|टीम|ग्रुप|समूह)';
  static const _start = r'(^|[\s,;:!?।(])';
  static const _end = r'(?=$|[\s,.!?;:।)])';
  static final _ordinalWords = _ordinals.map((o) => '($o)').join('|');
  static final _ordinalTeam = RegExp(
    '$_start(?:$_ordinalWords)\\s+$_unit$_end',
    caseSensitive: false,
  );
  static final _spokenTwo = RegExp(
    '$_start$_unit\\s+(?:टू|टु)$_end',
    caseSensitive: false,
  );

  static String normalizeTeams(String input) {
    return input
        .replaceAllMapped(_ordinalTeam, (match) {
          for (var i = 0; i < _ordinals.length; i++) {
            if (match[i + 2] != null) return '${match[1]}Team ${i + 1}';
          }
          return match[0]!;
        })
        .replaceAllMapped(_spokenTwo, (m) => '${m[1]}Team 2');
  }

  static const hindi = [
    'शून्य',
    'एक',
    'दो',
    'तीन',
    'चार',
    'पाँच',
    'छह',
    'सात',
    'आठ',
    'नौ',
    'दस',
  ];
  static const english = [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
  ];
  static const spoken = [
    'ज़ीरो',
    'वन',
    'टू',
    'थ्री',
    'फोर',
    'फाइव',
    'सिक्स',
    'सेवन',
    'एट',
    'नाइन',
    'टेन',
  ];
  static const aliases = {
    'पांच': 5,
    'छः': 6,
    'छे': 6,
    'टु': 2,
    'दोनों': -1,
    'do': 2,
    'ek': 1,
    'teen': 3,
    'chaar': 4,
    'paanch': 5,
  };
  static const label =
      r'(?:teams?|groups?|टीम(?:ों)?|ग्रुप|समूह)(?:\s*(?:number|no\.?|नं\.?|नंबर|नम्बर|#))?';
  static final _token = RegExp(
    r'[०-९0-9]+|[a-z]+|[\u0900-\u0963\u0970-\u097f]+|[,;&।.!?]',
    caseSensitive: false,
  );
  static final _noun = RegExp(r'^(?:teams?|groups?|टीम(?:ों)?|ग्रुप|समूह)$');
  static final _digits = RegExp('[०-९]');
  static int? _number(String word) {
    final digits = word.replaceAllMapped(
      _digits,
      (m) => (m[0]!.codeUnitAt(0) - 0x966).toString(),
    );
    if (RegExp(r'^[0-9]+$').hasMatch(digits)) return int.tryParse(digits) ?? -1;
    for (final list in [hindi, english, spoken]) {
      if (list.contains(word)) return list.indexOf(word);
    }
    return aliases[word];
  }

  static List<int> numbers(String input) {
    final tokens = _token
        .allMatches(normalizeTeams(input).toLowerCase())
        .map((m) => m[0]!)
        .toList();
    final out = <int>{};
    bool expectId = false, afterId = false;
    for (final word in tokens) {
      if (_noun.hasMatch(word)) {
        expectId = true;
        afterId = false;
        continue;
      }
      if (expectId &&
          const ['नंबर', 'नम्बर', 'नं', 'number', 'no'].contains(word)) {
        continue;
      }
      if (afterId && const ['and', 'और', 'एवं', ',', '&'].contains(word)) {
        expectId = true;
        afterId = false;
        continue;
      }
      final n = _number(word);
      if (expectId && n != null) {
        out.add(n);
        expectId = false;
        afterId = true;
      } else {
        if (afterId && n != null) out.add(-1);
        expectId = false;
        afterId = false;
      }
    }
    return out.toList();
  }

  static final device = RegExp(
    r'phone|device|offline|power|battery|lost|recover|reassign|restore|back online|फोन|फ़ोन|मोबाइल|डिवाइस|उपकरण|ऑफलाइन|ऑफ़लाइन|बैटरी|खराब|ख़राब|बंद|बन्द|वापस',
    caseSensitive: false,
  );

  static bool needsTeam(String text, int count) {
    final ids = numbers(text);
    return ids.any((id) => id < 1 || id > count) ||
        (ids.isEmpty && device.hasMatch(text));
  }

  /// Only run after the teacher explicitly selects a team. Preserve the
  /// original transcript separately so the teacher can compare both.
  static String specify(String raw, int team) {
    final hi = RegExp(r'[\u0900-\u097f]').hasMatch(raw);
    final name = hi ? 'टीम $team' : 'Team $team';
    final first = RegExp(
      '^\\s*(?:$label\\s*)?(?:[०-९0-9]+|(?:तीन|तीस)\\s+दो|बत्तीस|thirty[ -]two)(?=\\s|[.,।]|\$)',
      caseSensitive: false,
    );
    final text = raw.trim();
    if (first.hasMatch(text)) return text.replaceFirst(first, name);
    return '$name · $text';
  }
}
