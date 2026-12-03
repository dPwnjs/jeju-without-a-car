import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/app.dart';
import 'package:jeju_without_a_car/controllers/language_controller.dart';
import 'package:jeju_without_a_car/controllers/location_controller.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/models/place.dart';
import 'package:jeju_without_a_car/screens/driver_screen.dart';
import 'package:jeju_without_a_car/widgets/jeju_map.dart';
import 'package:jeju_without_a_car/widgets/language_bar.dart';

import 'support.dart';

/// 화면 전체를 가짜 서버로 켜서, web 과 같은 흐름이 앱에서도 되는지 봅니다.
void main() {
  Future<void> boot(WidgetTester tester, ApiClient api,
      {Locator? locator,
      Size size = const Size(420, 2400),
      LanguageStore? languageStore,
      List<String>? deviceLangs,
      Map<String, Messages>? messages}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(JejuApp(
      api: api,
      locator: locator ?? () async => const LatLng(33.2481, 126.5636),
      languageStore: languageStore,
      deviceLangs: deviceLangs ?? const ['en-US'],
      messages: messages,
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('맨 위 언어 칸: 폰 언어로 시작, 누르면 10개 목록, 고르면 바뀌고 저장', (tester) async {
    final store = LanguageStore.memory();
    await boot(tester, FakeServer().client(), languageStore: store, deviceLangs: const ['ja-JP']);
    final bar = find.byType(LanguageBar);
    expect(bar, findsOneWidget);
    // 맨 위: 제목보다 위에 있음
    expect(tester.getTopLeft(bar).dy, 0);
    expect(tester.getTopLeft(find.text('日本語')).dy, lessThan(tester.getTopLeft(find.text('Jeju Without a Car')).dy));

    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    for (final name in ['English', '한국어', '简体中文', '繁體中文', 'Русский', 'العربية', 'Bahasa Indonesia', 'हिन्दी', 'Монгол']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    await tester.tap(find.text('Русский'));
    await tester.pumpAndSettle();
    expect(find.text('Русский'), findsOneWidget);
    expect(find.text('English'), findsNothing); // 목록이 닫힘
    expect(await store.read(), 'ru');

    // 다른 탭에서도 맨 위에 그대로 (러시아어에서는 'Места')
    await tester.tap(find.text('Места').last);
    await tester.pumpAndSettle();
    expect(find.text('Русский'), findsOneWidget);
  });

  testWidgets('첫 화면: 소개 · 지도 · 필터 · 범례', (tester) async {
    await boot(tester, FakeServer().client());
    expect(find.text('Jeju Without a Car'), findsOneWidget);
    expect(find.text('Map'), findsWidgets);
    expect(find.byType(JejuMap), findsOneWidget);
    expect(find.text('Drama spots'), findsOneWidget);
    expect(find.text('Bus stop'), findsOneWidget);
    expect(find.textContaining('these 3 places'), findsOneWidget);
  });

  testWidgets('서버가 꺼져 있어도 죽지 않고 Try again 을 보여 준다', (tester) async {
    await boot(tester, deadServer());
    expect(find.textContaining('Can’t reach the server'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Places 탭: 카드 3개, 서귀포 필터 2개, 우도는 걷는 거리 대신 안내', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    expect(find.text('3 places'), findsOneWidget);
    expect(find.text('Open in KakaoMap'), findsNWidgets(3));
    expect(find.textContaining('min walk'), findsNWidgets(2));
    expect(find.text('Take the ferry from Seongsan Port.'), findsOneWidget);
    // 영어 화면에서는 읽는 법이 보임(한국어 화면 테스트의 "안 보임" 검사가 헛검사가 아니라는 확인)
    expect(find.textContaining('pok'), findsWidgets);
    expect(find.textContaining('suh'), findsWidgets);

    await tester.tap(find.text('Seogwipo area').last);
    await tester.pumpAndSettle();
    expect(find.text('2 places'), findsOneWidget);
  });

  testWidgets('카드의 실시간 버스: 열면 서버에 묻고 노선 · 도착 문구를 보여 준다', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('🟢 Live buses at this stop').first);
    await tester.pumpAndSettle();
    expect(find.text('201'), findsOneWidget);
    expect(find.text('4 min'), findsOneWidget);
    expect(find.text('On its way'), findsOneWidget);
    expect(find.textContaining('to Seogwipo Bus Terminal (서귀포버스터미널)'), findsOneWidget);
    expect(server.calls.where((u) => u.path == '/arrivals'), hasLength(1));
  });

  testWidgets('실시간 버스 서버가 안 되면 안내 + Try again', (tester) async {
    await boot(tester, FakeServer(status: {'/arrivals': 503}).client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('🟢 Live buses at this stop').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Live times aren’t available'), findsOneWidget);
  });

  testWidgets('Show my location → 가까운 정류장 문구와 그 정류장의 실시간 버스', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('📍 Show my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nearest bus stop: Jeju Bank (제주은행)'), findsOneWidget);
    expect(find.text('Live buses at Jeju Bank (제주은행)'), findsOneWidget);
    expect(find.text('201'), findsOneWidget);
  });

  testWidgets('위치를 막으면 설정 안내', (tester) async {
    await boot(tester, FakeServer().client(), locator: () async => throw const LocationError(LocationProblem.blocked));
    await tester.tap(find.text('📍 Show my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Location is blocked'), findsOneWidget);
  });

  testWidgets('Show the driver → 큰 글씨 화면, Close 로 닫힘', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show the driver').first);
    await tester.pumpAndSettle();
    expect(find.byType(DriverScreen), findsOneWidget);
    expect(find.text('이곳으로 가 주세요'), findsOneWidget);
    expect(find.text('동문재래시장'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverScreen), findsNothing);
  });

  testWidgets('Show on map → 지도 탭으로 가서 고른 곳 요약 → Read about it 으로 상세', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show on map').at(1)); // 정방폭포
    await tester.pumpAndSettle();
    expect(find.text('Read about it'), findsOneWidget);
    expect(find.textContaining('Get off at Seobok Exhibition (서복전시관), 140 m walk'), findsOneWidget);

    await tester.tap(find.text('Read about it'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Open in KakaoMap'), findsOneWidget);
  });

  testWidgets('지도에서 핀을 누르면 그곳이 선택된다', (tester) async {
    await boot(tester, FakeServer().client());
    // 우도 핀 위치를 지도 크기에서 계산해 누릅니다(섬 전체 보기).
    final box = tester.getRect(find.byType(JejuMap));
    final udo = Offset(box.left + (126.95 - 126.13) * 1150 * 0.83501 * box.width / 835.6, box.top + (33.6 - 33.5) * 1150 * box.width / 835.6);
    await tester.tapAt(udo);
    await tester.pumpAndSettle();
    expect(find.text('Udo Island'), findsOneWidget);
    expect(find.textContaining('Take the ferry'), findsOneWidget);
  });

  testWidgets('Naver Map 탭: 세팅 4단계', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Naver Map').last);
    await tester.pumpAndSettle();
    expect(find.text('Set up Naver Map'), findsWidgets);
    expect(find.text('Tap Directions, then the bus icon'), findsOneWidget);
  });

  testWidgets('언어를 바꾸면: 화면 문구 · 서버 글(?lang=)이 그 언어로, 번역 없는 문구는 영어', (tester) async {
    final server = FakeServer(placesByLang: {
      'ja': [for (final p in threePlaces()) {...p, 'name_en': '${p['name_en']} JA'}],
    });
    await boot(tester, server.client(), messages: {
      'en': appMessages['en']!,
      'ja': {'map.title': '地図', 'places.title': '観光地', 'places.count_other': '{n}か所'},
    });
    expect(find.text('Map'), findsWidgets);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(server.calls.where((u) => u.path == '/places').map((u) => u.queryParameters['lang']), ['en', 'ja']);
    expect(find.text('地図'), findsWidgets); // 구역 제목 · 아래 탭
    expect(find.text('Map'), findsNothing);
    expect(find.text('Bus stop'), findsOneWidget); // 번역 없는 문구는 영어

    await tester.tap(find.text('観光地').last);
    await tester.pumpAndSettle();
    expect(find.text('3か所'), findsOneWidget);
    expect(find.text('Jeongbang Falls JA'), findsOneWidget);
  });

  testWidgets('아랍어: 화면은 오른쪽→왼쪽, 지도는 왼쪽→오른쪽 그대로, 번역 없는 문구는 영어 묶음', (tester) async {
    await boot(tester, FakeServer().client(), deviceLangs: const ['ar-SA']);
    expect(Directionality.of(tester.element(find.byType(LanguageBar))), TextDirection.rtl);
    final mapInside = find.descendant(of: find.byType(JejuMap), matching: find.byType(Stack)).first;
    expect(Directionality.of(tester.element(mapInside)), TextDirection.ltr);
    expect(find.text('\u0627\u0644\u062e\u0631\u064a\u0637\u0629'), findsWidgets);
    // 서버 글(영어)은 첫 글자를 따라 왼쪽→오른쪽
    await tester.tap(find.text('\u0627\u0644\u0623\u0645\u0627\u0643\u0646').last);
    await tester.pumpAndSettle();
    final story = tester.widget<Text>(find.textContaining('waterfalls in Asia').first);
    expect(story.textDirection, TextDirection.ltr);
  });

  testWidgets('한국어: 이름이 이미 한국어라 한 번만, 읽는 법 없음', (tester) async {
    Map<String, dynamic> korean(Map<String, dynamic> p) {
      final stop = p['stop'] as Map<String, dynamic>;
      return {...p, 'name_en': p['name_ko'], 'stop': {...stop, 'name_en': stop['name_ko']}};
    }

    // 우도는 번역이 없는 곳(영어 이름) — 이름 아래 한국어 이름은 보이지만 읽는 법은 숨겨야 함
    final server = FakeServer(placesByLang: {'ko': [for (final p in threePlaces()) p['id'] == 'udo' ? p : korean(p)]});
    await boot(tester, server.client(), deviceLangs: const ['ko-KR']);
    await tester.tap(find.text('여행지').last);
    await tester.pumpAndSettle();
    expect(find.text('정방폭포'), findsOneWidget);
    expect(find.text('서복전시관'), findsNWidgets(3)); // 가짜 여행지 3곳이 같은 정류장 — 카드마다 한 번
    expect(find.text('우도'), findsOneWidget);
    // 읽는 법의 '-' 는 줄바꿈 없는 하이픈으로 그려지므로 하이픈 없는 조각으로 찾습니다(영어 화면 테스트에서 찾아지는 것을 확인)
    expect(find.textContaining('pok'), findsNothing);
    expect(find.textContaining('suh'), findsNothing);
  });
}
