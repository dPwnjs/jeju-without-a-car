import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/config.dart';

/// 서버 주소 고르기 — 같은 env.json 으로 크롬과 에뮬레이터가 모두 연결되어야 합니다.
void main() {
  test('비어 있으면 웹(크롬)은 localhost, 에뮬레이터는 10.0.2.2', () {
    expect(resolveApiUrl('', isWeb: true), 'http://localhost:8000');
    expect(resolveApiUrl('', isWeb: false), 'http://10.0.2.2:8000');
  });
  test('크롬인데 에뮬레이터 주소가 적혀 있으면 localhost 로 바꾼다', () {
    expect(resolveApiUrl('http://10.0.2.2:8000', isWeb: true), 'http://localhost:8000');
    expect(resolveApiUrl('http://10.0.2.2:8000', isWeb: false), 'http://10.0.2.2:8000');
  });
  test('배포 주소는 그대로, 끝의 / 와 공백은 뗀다', () {
    const deployed = 'https://jeju-without-a-car-ppc4.vercel.app';
    expect(resolveApiUrl('$deployed/ ', isWeb: false), deployed);
  });
}
