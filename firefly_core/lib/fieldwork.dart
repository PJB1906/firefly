import 'firefly_core.dart' show Evidence;

/// Independent checks on the same two calibrated instruments. The inputs
/// come exclusively from accepted evidence. No hidden planet is required.
typedef FieldTask = ({String title, String question, String hint, int answer});

FieldTask fieldTask(Evidence e, int team, {bool hindi = false}) {
  final s = e.seconds!;
  final moon = e.moon!;
  final seen = e.accepted
      .where((t) => t['kind'] == 'orbit' && t['reading'] == 1)
      .length;
  final repeats = e.accepted.where((t) => t['kind'] == 'gravity').length;
  String t(String en, String hi) => hindi ? hi : en;
  return switch (team) {
    1 => (
      title: t('Period', 'आवर्तकाल'),
      question: t(
        'Five swings took $s seconds. Estimate one swing in milliseconds.',
        'पाँच दोलनों में $s सेकंड लगे। एक में कितने मिलीसेकंड लगे?',
      ),
      hint: t(
        'Multiply seconds by 1000, then divide by five.',
        'सेकंड को 1000 से गुणा करके पाँच से भाग दें।',
      ),
      answer: s * 200,
    ),
    2 => (
      title: t('Sky coverage', 'आकाश क्षेत्र'),
      question: t(
        'How many sky sectors have a verified report?',
        'कितने आकाश क्षेत्रों की जाँच हुई?',
      ),
      hint: t(
        'Count verified sky reports only.',
        'सिर्फ़ सत्यापित आकाश रिपोर्ट गिनें।',
      ),
      answer: e.covered,
    ),
    3 => (
      title: t('Repeatability', 'पुनरावृत्ति'),
      question: t(
        'How many verified timers support the rounded reading?',
        'कितनी घड़ियाँ इस माप की पुष्टि करती हैं?',
      ),
      hint: t(
        'Count accepted gravity reports.',
        'स्वीकृत गुरुत्व रिपोर्ट गिनें।',
      ),
      answer: repeats,
    ),
    4 => (
      title: t('Detection', 'पहचान'),
      question: t(
        'How many verified sectors show motion?',
        'कितने क्षेत्रों में गति दिखी?',
      ),
      hint: t('A stationary dot does not count.', 'स्थिर बिंदु न गिनें।'),
      answer: seen,
    ),
    5 => (
      title: t('Prediction', 'अनुमान'),
      question: t(
        'At the measured rate, estimate seconds for fifteen swings.',
        'इसी दर पर पंद्रह दोलनों में कितने सेकंड लगेंगे?',
      ),
      hint: t('Use three groups of five.', 'पाँच के तीन समूह।'),
      answer: 3 * s,
    ),
    6 => (
      title: t('Negative evidence', 'स्थिर संकेत'),
      question: t(
        'How many verified sky sectors showed no movement?',
        'कितने सत्यापित क्षेत्रों में गति नहीं थी?',
      ),
      hint: t(
        'Subtract moving sectors from verified sectors.',
        'सत्यापित क्षेत्रों से गतिशील क्षेत्र घटाएँ।',
      ),
      answer: e.covered - seen,
    ),
    7 => (
      title: t('Clock error', 'घड़ी की त्रुटि'),
      question: t(
        'A faulty clock reads 11 seconds. How many seconds too high?',
        'खराब घड़ी 11 सेकंड दिखाती है। यह कितने सेकंड अधिक है?',
      ),
      hint: t(
        'Subtract the class time from eleven.',
        '11 में से कक्षा का समय घटाएँ।',
      ),
      answer: 11 - s,
    ),
    8 => (
      title: t('Frame audit', 'चित्र जाँच'),
      question: t(
        'Three frames per verified sky sector. How many frames were checked?',
        'हर सत्यापित क्षेत्र में तीन चित्र हैं। कुल कितने चित्र जाँचे गए?',
      ),
      hint: t(
        'Multiply verified sectors by three.',
        'सत्यापित क्षेत्रों को तीन से गुणा करें।',
      ),
      answer: 3 * e.covered,
    ),
    9 => (
      title: t('Cross-check', 'मिलान'),
      question: t(
        'One vote says Mars. How many clues contradict that vote?',
        'एक मत मंगल के लिए है। कितने संकेत इससे मेल नहीं खाते?',
      ),
      hint: t(
        'Mars needs eight seconds and motion. Check each.',
        'मंगल के लिए आठ सेकंड और गति चाहिए।',
      ),
      answer: (s == 8 ? 0 : 1) + (moon ? 0 : 1),
    ),
    _ => (
      title: t('Mission control', 'अभियान नियंत्रण'),
      question: t(
        'How many assigned reports still need verification?',
        'कितनी रिपोर्टों की पुष्टि अभी बाकी है?',
      ),
      hint: t(
        'Subtract accepted reports from all assignments.',
        'कुल काम में से स्वीकृत रिपोर्टें घटाएँ।',
      ),
      answer: e.tasks.length - e.accepted.length,
    ),
  };
}
