import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/controllers/arrivals_controller.dart';

import '../support.dart';

void main() {
  test('받기 성공 → ok, 받은 시각', () async {
    final at = DateTime(2026, 12, 1, 14, 5);
    final c = ArrivalsController(FakeServer().client(), ['406001505'], now: () => at);
    expect(c.status, ArrivalsStatus.idle);
    await c.load();
    expect(c.status, ArrivalsStatus.ok);
    expect(c.data!.buses, hasLength(2));
    expect(c.at, at);
  });

  test('버스정보 서버 고장(503) → error, 다시 받으면 회복', () async {
    final server = FakeServer(status: {'/arrivals': 503});
    final c = ArrivalsController(server.client(), ['406001505']);
    await c.load();
    expect(c.status, ArrivalsStatus.error);
    server.status = {};
    await c.load();
    expect(c.status, ArrivalsStatus.ok);
  });
}
