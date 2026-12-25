import 'dart:convert';
import 'package:firefly_core/firefly_core.dart';
import 'package:firefly_server/src/flight_endpoint.dart';
import 'package:firefly_server/src/generated/protocol.dart' show Mission;
import 'package:test/test.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Arena', (builder, endpoints) {
    test(
      'A guest can interrupt only their own lab and never fabricate reports',
      () async {
        final ep = endpoints.flight;
        final r = jsonDecode(
          await ep.launch(builder, 10, 50, -1, false, 'Judge Blackout'),
        );
        final guest = token();
        final joined = jsonDecode(await ep.join(builder, r['code'], 3, guest));
        Future<Json> act(String key, String op, Json state) async => jsonDecode(
          await ep.command(builder, r['code'], key, op, '${state['rev']}'),
        );
        final lost = await act(guest, 'challengeSignal', joined);
        expect(lost['myFlag'], true);
        expect(
          (await act(guest, 'challengeSignal', joined))['error'],
          isNotNull,
        );
        expect((await act(guest, 'simulate', lost))['error'], isNotNull);
        final restored = await act(guest, 'challengeSignal', lost);
        expect(restored['myFlag'], false);
        final filled = await act(r['key'], 'simulate', restored);
        expect(filled['simulatedCount'], 9);
        expect(filled['tasks'][2]['status'], 'waiting');
        expect((await act(r['key'], 'simulate', filled))['error'], isNotNull);
      },
    );
    test(
      'An unattended outage creates one durable proposal, restored signal withdraws it',
      () async {
        final s = builder.build();
        final ep = endpoints.flight;
        final r = jsonDecode(
          await ep.launch(builder, 10, 50, -1, false, 'Judge Blackout'),
        );
        await patrolRooms(s);
        final first = jsonDecode(
          await ep.command(builder, r['code'], r['key'], 'snapshot', ''),
        );
        expect(first['rev'], r['rev'], reason: 'No spurious first revision');
        final k = token();
        await ep.join(builder, r['code'], 2, k);
        Future<Json> read() async => jsonDecode(
          await ep.command(builder, r['code'], r['key'], 'snapshot', ''),
        );
        final row = await Mission.db.findFirstRow(
          s,
          where: (m) => m.code.equals(r['code']),
        );
        final d = jsonDecode(row!.state);
        d['leases']['2'] = DateTime.now().millisecondsSinceEpoch - 30000;
        row.state = jsonEncode(d);
        await Mission.db.updateRow(s, row);
        await patrolRooms(s);
        final waiting = await read();
        expect(waiting['watchMoves'].first['id'], 2);
        await patrolRooms(s);
        expect((await read())['rev'], waiting['rev']);
        await ep.command(builder, r['code'], k, 'pulse', '');
        await patrolRooms(s);
        final back = await read();
        expect(back['watchMoves'], isNull);
        expect(back['approvals'], 0);
        expect(back['watch'], contains('withdrawn'));
      },
    );
  });
}
