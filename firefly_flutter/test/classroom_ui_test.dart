import 'package:firefly/main.dart';
import 'package:firefly_core/firefly_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  test('Handoff status requires confirmed recovery and matching owners', () {
    final plan = <String, dynamic>{
      'intent': 'recover',
      'teams': [2],
      'moves': [
        {'id': 2, 'owner': 1},
      ],
    };
    final state = <String, dynamic>{
      'tasks': [
        {'id': 2, 'owner': 2},
      ],
      'away': <int>[],
    };
    expect(planStatus(plan, state, false), startsWith('Handoff withdrawn'));
    state['away'] = [2];
    expect(
      planStatus(plan, state, false),
      isNot(startsWith('Handoff approved')),
    );
    state['tasks'].first['owner'] = 1;
    expect(planStatus(plan, state, false), startsWith('Handoff approved'));
  });
  const room = 'QTEST42';
  final assignment = Packet.assignment(room, assign(2, 10).last, 1, 5);
  final report = Packet.report(Packet.decode(assignment), 1, [1, 0, 3, 1]);

  testWidgets('All ten stars fit a narrow screen and follow private votes', (
    tester,
  ) async {
    final data = <String, dynamic>{
      'teams': 10,
      'lit': [1, 2, 3, 4, 5, 6, 7, 8],
      'away': [9],
    };
    for (final reduced in [false, true]) {
      Future<void> show() async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: SizedBox(
                  width: 248,
                  child: FinalConstellation(Participation(data)),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await show();
      expect(find.text('Waiting for 9, 10'), findsOneWidget);
      data['lit'].add(10);
      await show();
      expect(find.text('Waiting for 9'), findsOneWidget);
      expect(find.text('9 / 10 stars lit'), findsOneWidget);
      data['lit'].remove(10);
    }
  });

  test(
    'A team sharing a phone must light its star and host votes never count',
    () {
      final data = <String, dynamic>{
        'teams': 2,
        'votes': <String, dynamic>{'0': 2},
        'away': [2],
      };
      expect(Participation(data).ready, isFalse);
      data['votes']['1'] = 2;
      expect(Participation(data).ready, isFalse);
      data['votes']['2'] = 1;
      expect(Participation(data).lit, {1, 2});
      expect(Participation(data).ready, isTrue);
    },
  );

  test('The reader accepts only a usable packet for the correct side', () {
    expect(scanIssue(assignment), isNull);
    expect(scanIssue(Packet.pack('S', [room, 2])), isNull);
    expect(scanIssue(Packet.pack('S', [room, 20])), isNotNull);
    expect(scanIssue(report), isNotNull);
    expect(scanIssue(assignment, resultRoom: room), isNotNull);
    expect(scanIssue(report, resultRoom: 'QRTEST3'), contains('another class'));
    expect(scanIssue('${report}x', resultRoom: room), isNotNull);
    expect(scanIssue('https://example.org/'), isNotNull);
    expect(scanIssue(' $report ', resultRoom: room), isNull);
  });

  test(
    'Standard assignments and results stay compact at medium correction',
    () {
      for (final encoded in [assignment, report]) {
        final qr = classroomCode(encoded);
        expect(qr.errorCorrectLevel, QrErrorCorrectLevel.M);
        expect(qr.moduleCount, 29);
        expect(QrImage(qr).isDark(0, 0), isTrue);
      }
      final long = Packet.pack('R', [
        room,
        10,
        10,
        12000,
        token(25),
        -1,
        '10-20-30-40',
      ]);
      expect(QrImage(classroomCode(long)).moduleCount, greaterThan(29));
    },
  );

  testWidgets('A bad code leaves the dialog open for the correct classroom', (
    tester,
  ) async {
    String? received;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              received = await readCode(
                context,
                'Collect observation',
                resultRoom: room,
              );
            },
            child: const Text('Scan'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), assignment);
    await tester.tap(find.text('Use packet'));
    await tester.pumpAndSettle();
    expect(find.byType(Reader), findsOneWidget);
    expect(received, isNull);
    await tester.enterText(find.byType(TextField), report);
    await tester.tap(find.text('Use packet'));
    await tester.pumpAndSettle();
    expect(received, report);
    expect(find.byType(Reader), findsNothing);
  });

  testWidgets(
    'A phone result uses the full width, and rotates without clipping',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(338, 750);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => displayCode(
                context,
                'Team 1 · Result',
                report,
                'Show this code to your teacher. Saved on this device.',
              ),
              child: const Text('Display'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Display'));
      await tester.pumpAndSettle();
      final qr = find.byKey(const ValueKey('classroom-qr'));
      expect(tester.getSize(qr), const Size.square(338));
      for (final size in const [
        Size(750, 338),
        Size(320, 570),
        Size(1360, 820),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final rect = tester.getRect(qr);
        expect(rect.width, rect.height);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final reduced in [false, true]) {
    testWidgets('Only new active questions scroll (reduced motion $reduced)', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      Future<void> show(String? id, {bool active = true}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: SingleChildScrollView(
                controller: controller,
                child: Column(
                  children: [
                    const SizedBox(height: 155),
                    if (id != null)
                      QuestionAnchor(
                        key: ValueKey(id),
                        active: active,
                        child: const SizedBox(
                          height: 198,
                          child: Text('Question'),
                        ),
                      ),
                    const SizedBox(height: 1600),
                  ],
                ),
              ),
            ),
          ),
        );
        if (reduced) {
          await tester.pump();
        } else {
          await tester.pumpAndSettle();
        }
      }

      await show(null);
      controller.jumpTo(970);
      await show('clock');
      expect(
        tester.getTopLeft(find.text('Question')).dy,
        inInclusiveRange(0, 60),
      );
      controller.jumpTo(960);
      await show('clock');
      expect(controller.offset, 960);
      await show('sky');
      expect(
        tester.getTopLeft(find.text('Question')).dy,
        inInclusiveRange(0, 60),
      );
      controller.jumpTo(940);
      await show('closed', active: false);
      expect(controller.offset, 940);
      controller.jumpTo(0);
      await show('visible');
      expect(controller.offset, 0);
    });
  }
}
