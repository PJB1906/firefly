import 'team_speech.dart';

/// Structured constraints shared by voice, typed requests and manual drills.
/// Unknown numbers must never silently select a different team.
class Brief {
  final List<int> failed;
  final int? protect, seconds;
  final String? clarification;
  const Brief(this.failed, this.protect, this.seconds, this.clarification);

  /// A routine review never escalates because of a timeout or model response.
  /// More than one failed team, or both a protected team and a deadline,
  /// constitute a compound recovery.
  bool complexRecovery(String input) =>
      clarification == null &&
      failure.hasMatch(input.toLowerCase()) &&
      (failed.length > 1 ||
          (failed.length == 1 && protect != null && seconds != null));
  static final failure = RegExp(
    r'lost|offline|died|dead|broken|switched off|phone is off|not working|फोन नहीं चल|फ़ोन नहीं चल|काम नहीं कर|बन्द|बंद|ख़राब|फोन खो|डिस्कनेक्ट|phone failed|device failed|missing phone|battery|recover|reassign|disconnect|unavailable|down|खराब|ऑफ़?लाइन|बैटरी|\b(?:band|kharab|gaya|fail|off)\b',
  );
  static final back = RegExp(
    r'back online|returned|restore|फिर से जुड़|वापस|wapas',
  );
  static Brief parse(String text, int count) {
    final s = TeamSpeech.normalizeTeams(text.toLowerCase()).replaceAllMapped(
      RegExp('[०-९]'),
      (m) => (m[0]!.codeUnitAt(0) - 0x966).toString(),
    );
    final ids = TeamSpeech.numbers(s);
    const ask = Brief(
      [],
      null,
      null,
      'Please clarify which team lost its device and which team to protect. No changes made.',
    );
    if (ids.any((n) => n < 1 || n > count))
      return Brief(
        [],
        null,
        null,
        'Confirm a team from 1 to $count before requesting a handoff.',
      );
    if (RegExp(
          r"\b(?:not (?:offline|lost|down|broken|dead|disconnected)|never|neither|or|maybe|don.t|do not|ya|nahi[n]?)\b|या |बंद नहीं|खराब नहीं|न करें",
        ).hasMatch(s) &&
        failure.hasMatch(s))
      return ask;
    if (failure.hasMatch(s) && back.hasMatch(s)) return ask;
    final deadlines = RegExp(
      r'(\d+|one|एक|a|half a|two|दो)\s*(seconds?|secs?|minutes?|mins?|सेकंड|सेकण्ड|मिनट)\b(?=\s|[.,!?]|$)|(\d+|एक|दो)\s*(सेकंड|मिनट)',
    ).allMatches(s).toList();
    int? duration;
    if (deadlines.length > 1) return ask;
    if (deadlines.isNotEmpty) {
      final m = deadlines.first, v = m[1] ?? m[3]!, u = m[2] ?? m[4]!;
      final number = int.tryParse(v) ?? (['two', 'दो'].contains(v) ? 2 : 1);
      duration = s.contains('less than a minute')
          ? 59
          : v == 'half a'
          ? 30
          : number * (u.startsWith('m') || u == 'मिनट' ? 60 : 1);
      if (duration > 3600 || duration < 1) return ask;
    }
    final guard = RegExp(
      r'protect|spare|avoid|busy|struggling|overloaded|व्यस्त|बचाओ|बचाएँ|सुरक्षित|bachao|bachaao|extra work',
    );
    final protected = <int>{}, lost = <int>{};
    for (final part in s.split(
      RegExp(r'[.;!।\n]|,(?!\s*\d)|\s+(?:but|while|लेकिन|magar)\s+'),
    )) {
      final teams = TeamSpeech.numbers(part);
      if (guard.hasMatch(part)) {
        if (teams.length == 1 && !failure.hasMatch(part)) {
          protected.add(teams.single);
          continue;
        }
        final i = guard.firstMatch(part)!.start;
        final left = TeamSpeech.numbers(part.substring(0, i)),
            right = TeamSpeech.numbers(part.substring(i));
        if (failure.hasMatch(part.substring(0, i)) &&
            right.length == 1 &&
            left.isNotEmpty) {
          protected.add(right.single);
          lost.addAll(left);
        } else if (failure.hasMatch(part.substring(i)) &&
            left.length == 1 &&
            right.isNotEmpty) {
          protected.add(left.single);
          lost.addAll(right);
        } else {
          return ask;
        }
      }
    }
    if (protected.length > 1 || lost.any(protected.contains)) return ask;
    final affected = ids.where((i) => !protected.contains(i)).toList();
    if (failure.hasMatch(s) && affected.isEmpty) return ask;
    return Brief(affected, protected.firstOrNull, duration, null);
  }
}
