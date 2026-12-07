import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/widgets/state_views.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/app.dart';
import 'package:jeju_without_a_car/controllers/language_controller.dart';
import 'package:jeju_without_a_car/controllers/location_controller.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/map_camera.dart';
import 'package:jeju_without_a_car/models/place.dart';
import 'package:jeju_without_a_car/screens/driver_screen.dart';
import 'package:jeju_without_a_car/widgets/jeju_map.dart';
import 'package:jeju_without_a_car/widgets/language_bar.dart';

import 'support.dart';

/// 화면 전체를 가짜 서버로 켜서, web 과 같은 흐름이 앱에서도 되는지 봅니다.
void main() {
  late FakeMap map;

  Future<void> boot(WidgetTester tester, ApiClient api,
      {Locator? locator,
      Size size = const Size(420, 2400),
      LanguageStore? languageStore,
      List<String>? deviceLangs,
      Map<String, Messages>? messages}) async {
    map = FakeMap();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(JejuApp(
      api: api,
      locator: locator ?? () async => const LatLng(33.2481, 126.5636),
      languageStore: languageStore,
      deviceLangs: deviceLangs ?? const ['en-US'],
      messages: messages,
      mapSurface: map.build,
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
    // 지도 · 복사 버튼은 접혀 있고 카드마다 "Go here" 만 보입니다.
    expect(find.text('Open in KakaoMap'), findsNothing);
    expect(find.text('Go here ▾'), findsNWidgets(3));
    await tester.tap(find.text('Go here ▾').first);
    await tester.pumpAndSettle();
    expect(find.text('Open in KakaoMap'), findsOneWidget);
    expect(find.text('Close ▴'), findsOneWidget);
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
    // 버튼은 접혀 있다가 "Go here" 를 누르면 나옵니다.
    expect(find.text('Show the driver'), findsNothing);
    await tester.tap(find.text('Go here ▾').first);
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
    await tester.tap(find.text('Go here ▾').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show on map').first); // 정방폭포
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
    expect(map.cameras.first, const FitBounds(jejuBounds)); // 처음엔 섬 전체
    expect(map.layers.pins.map((p) => p.id), ['dongmun-market', 'jeongbang-falls', 'udo']);
    await tester.tap(find.byKey(const ValueKey('pin-udo')));
    await tester.pumpAndSettle();
    expect(find.text('Udo Island'), findsOneWidget);
    expect(find.textContaining('Take the ferry'), findsOneWidget);
    // 지도에도: 고른 핀 · 내릴 정류장, 배를 타야 해서 걷는 길은 없음
    expect(map.layers.pins.singleWhere((p) => p.sel).id, 'udo');
    expect(map.layers.walk, isNull);
  });

  testWidgets('Show on map: 지도가 그곳으로 당기고, 내릴 정류장 · 걷는 길을 그림 / 필터는 흐리게 + 범위 맞춤 / 섬 전체 단추', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Places').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go here ▾').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show on map').first); // 정방폭포
    await tester.pumpAndSettle();
    expect(map.cameras.last, const CenterAt(33.2448, 126.5719, placeZoom));
    final sel = map.layers.pins.singleWhere((p) => p.sel);
    expect(sel.id, 'jeongbang-falls');
    expect(map.layers.walk, isNotNull);
    expect(map.layers.stops, hasLength(greaterThanOrEqualTo(1)));

    await tester.tap(find.text('Jeju City area'));
    await tester.pumpAndSettle();
    expect(map.cameras.last, const CenterAt(33.5115, 126.5262, placeZoom)); // 제주시 쪽은 한 곳뿐
    expect(map.layers.pins.where((p) => !p.dim).map((p) => p.id), ['dongmun-market']);

    await tester.tap(find.byTooltip('Show the whole island'));
    await tester.pumpAndSettle();
    expect(map.cameras.last, const FitBounds(jejuBounds));
    await tester.tap(find.byTooltip('Zoom in'));
    expect(map.zooms, [1]);
  });

  testWidgets('언어를 바꾸면 지도 글자 언어도 바뀜', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(map.langs, ['en', 'ja']);
  });

  testWidgets('Naver Map 탭: 세팅 4단계', (tester) async {
    await boot(tester, FakeServer().client());
    await tester.tap(find.text('Naver Map').last);
    await tester.pumpAndSettle();
    expect(find.text('Set up Naver Map'), findsWidgets);
    expect(find.text('Tap Directions, then the bus icon'), findsOneWidget);
  });

  testWidgets('언어를 바꿨는데 여행지를 못 받으면: 앞 언어 목록은 두고 "다시 시도" 안내, 누르면 받고 사라짐', (tester) async {
    final server = FakeServer(placesByLang: {
      'ja': [for (final p in threePlaces()) {...p, 'name_en': '${p['name_en']} JA'}],
    });
    await boot(tester, server.client());
    expect(find.byType(StaleBanner), findsNothing);

    server.status = {'/places': 503};
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.byType(StaleBanner), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing); // 탭 전체가 오류 화면으로 바뀌지 않고 안내 줄만

    server.status = {};
    await tester.tap(find.descendant(of: find.byType(StaleBanner), matching: find.byType(FilledButton)));
    await tester.pumpAndSettle();
    expect(find.byType(StaleBanner), findsNothing);
    expect(server.calls.where((u) => u.path == '/places').map((u) => u.queryParameters['lang']), ['en', 'ja', 'ja']);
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

  // ── 챗봇(web components/Chat.tsx 와 같은 흐름, 앱은 링크 대신 메일 속 6자리 코드) ──
  Finder chatTab() => find.descendant(of: find.byType(NavigationBar), matching: find.text('Ask about Jeju'));

  Future<void> signInWithCode(WidgetTester tester, FakeServer server) async {
    await tester.tap(chatTab());
    await tester.pumpAndSettle();
    expect(find.text('Sign in to ask'), findsOneWidget);
    // 개인정보 동의 전에는 주소가 맞아도 보내기 단추가 꺼져 있음(처음 로그인 = 가입)
    expect(find.text('Privacy policy'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('chat-login-email')), 'a@b.co');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send code')).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('chat-login-consent')));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send code')).onPressed, isNotNull);
    await tester.enterText(find.byKey(const ValueKey('chat-login-email')), 'bad');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.text('That email address doesn’t look right.'), findsOneWidget);
    expect(server.emails, isEmpty);
    await tester.enterText(find.byKey(const ValueKey('chat-login-email')), 'a@b.co');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(server.emails, ['a@b.co']);
    expect(find.textContaining('We sent a 6-digit code to a@b.co'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('chat-login-code')), '000000');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('That code is wrong or has expired. Check it, or send a new code.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('chat-login-code')), FakeServer.goodCode);
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('Chat 탭: 이메일 → 메일 속 코드로 로그인 → 남은 무료 3번 · 예시 질문 → 답 · 로그아웃', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    expect(find.text('Free questions left: 3'), findsOneWidget);
    expect(find.text('Which places can I reach by bus from Jeju City?'), findsOneWidget);

    await tester.tap(find.text('Where do I get off for Seongsan Ilchulbong?'));
    await tester.pumpAndSettle();
    expect(find.text('Answer to: Where do I get off for Seongsan Ilchulbong? [en]'), findsOneWidget);
    expect(find.text('Free questions left: 2'), findsOneWidget);
    expect(find.text('Which places can I reach by bus from Jeju City?'), findsNothing); // 예시는 대화 전에만

    await tester.enterText(find.byKey(const ValueKey('chat-input')), 'And then?');

    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Answer to: And then? [en]'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to ask'), findsOneWidget);
  });

  testWidgets('Chat 탭: 계정 삭제 — 확인 창, 취소하면 그대로, 실패 안내, 삭제하면 로그인 칸 + 알림', (tester) async {
    final server = FakeServer(status: {'/auth/me': 502}, detail: {'/auth/me': 'chat_failed'});
    await boot(tester, server.client());
    await signInWithCode(tester, server);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account? Your email and free-question record will be erased. This can’t be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((server.deleted, find.text('Free questions left: 3').evaluate().length), (0, 1));

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t delete your account. Please try again.'), findsOneWidget);

    server.status = {};
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pumpAndSettle();
    expect(server.deleted, 1);
    expect(find.text('Your account has been deleted.'), findsOneWidget);
    expect(find.text('Sign in to ask'), findsOneWidget);
  });

  testWidgets('Chat 탭: 무료를 다 쓰면 키 칸(취소 없음), 틀린 키는 안내, 맞는 키면 막혔던 질문을 그 키로', (tester) async {
    final server = FakeServer()..freeLeft = 0;
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    expect(find.text('You’ve used your 3 free questions'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.byKey(const ValueKey('chat-input')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('chat-own-key')), 'AIzaWRONG-key-0123456789abcdef');

    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Check and save'));
    await tester.pumpAndSettle();
    expect(find.text('That key didn’t work. Check it and try again.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('chat-own-key')), FakeServer.goodKey);

    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Check and save'));
    await tester.pumpAndSettle();
    expect(find.text('Using your own Gemini key'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('chat-input')), 'q');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Answer (own key) to: q [en]'), findsOneWidget);
    // 본인 키는 헤더로만(본문에 없음)
    final chatReq = server.requests.lastWhere((r) => r.url.path == '/chat');
    expect(chatReq.headers['X-Gemini-Key'], FakeServer.goodKey);
    expect(chatReq.body, isNot(contains(FakeServer.goodKey)));
  });

  testWidgets('Chat 탭: 서버가 바쁘면 다시 시도, 대화는 남음', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    server.status = {'/chat': 502};
    server.detail = {'/chat': 'chat_failed'};
    await tester.enterText(find.byKey(const ValueKey('chat-input')), 'q1');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('q1'), findsOneWidget);
    expect(find.text('Couldn’t get an answer. Please try again.'), findsOneWidget);
    server.status = {};
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('q1'), findsOneWidget); // 같은 질문이 두 번 생기지 않음
    expect(find.text('Answer to: q1 [en]'), findsOneWidget);
  });

  testWidgets('Chat 탭 아랍어: 내 질문은 끝(왼쪽), 답은 시작(오른쪽), 문구는 아랍어', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client(), deviceLangs: const ['ar']);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.chat_outlined)));
    await tester.pumpAndSettle();
    expect(find.text('أرسل الرمز'), findsOneWidget); // Send code
    await tester.tap(find.byKey(const ValueKey('chat-login-consent')));
    await tester.enterText(find.byKey(const ValueKey('chat-login-email')), 'a@b.co');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('أرسل الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('chat-login-code')), FakeServer.goodCode);
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('chat-input')), 'q');
    await tester.pump(); // 글자에 따라 단추가 켜지도록 다시 그림
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    final mine = tester.getCenter(find.text('q'));
    final answer = tester.getCenter(find.text('Answer to: q [ar]'));
    expect(mine.dx, lessThan(answer.dx));
  });

  testWidgets('Chat 탭: 저장한 키가 거절되면 키 칸, 무료가 남았으면 취소로 질문 칸에 돌아감', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    // 키 넣기 → 저장(서버 확인 통과) → 그 키가 나중에 막힌 상황을 흉내
    await tester.tap(find.text('Use my own key'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('chat-own-key')), FakeServer.goodKey);
    await tester.pump();
    await tester.tap(find.text('Check and save'));
    await tester.pumpAndSettle();
    server.status = {'/chat': 400};
    server.detail = {'/chat': 'own_key_invalid'};
    await tester.enterText(find.byKey(const ValueKey('chat-input')), 'q');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('That key didn’t work. Check it and try again.'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-input')), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-own-key')), findsNothing);
    expect(find.byKey(const ValueKey('chat-input')), findsOneWidget);
    expect(find.text('Free questions left: 3'), findsOneWidget);
  });

  // ── 관리자(web app/admin 을 옮김). 챗봇 계정 줄의 「Admin」 링크로 들어감 ──
  testWidgets('관리자가 아니면 계정 줄에 Admin 링크가 없다', (tester) async {
    final server = FakeServer();
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    expect(find.text('Free questions left: 3'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Admin'), findsNothing);
  });

  testWidgets('관리자: Admin → 여행지 목록(숨김 표시) · 거르기 · 검색 · 숨기기 · 번역 · 더 보기 · 결과 없음', (tester) async {
    final server = FakeServer()
      ..admin = true
      ..pageSize = 2;
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    await tester.tap(find.widgetWithText(TextButton, 'Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Signed in as a@b.co'), findsOneWidget);
    expect(find.byKey(const Key('spot-dongmun-market')), findsOneWidget);
    expect(find.byKey(const Key('spot-udo')), findsNothing); // 2개씩이라 더 보기 전에는 없음

    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    final udo = find.byKey(const Key('spot-udo'));
    expect(find.descendant(of: udo, matching: find.text('Hidden')), findsOneWidget);
    expect(find.text('Show more'), findsNothing);

    // 다시 보이기 → 그 줄만 바뀜
    await tester.tap(find.descendant(of: udo, matching: find.text('Show again')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: udo, matching: find.text('Visible')), findsOneWidget);
    expect(server.calls.last.path, '/admin/spots/udo/show');

    await tester.tap(find.descendant(of: udo, matching: find.text('Translate')));
    await tester.pumpAndSettle();
    expect(find.text('Translated into 9 languages'), findsOneWidget);

    // 상태 거르기: 숨긴 것만 → 이제 없음
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden').last);
    await tester.pumpAndSettle();
    expect(server.calls.last.queryParameters['hidden'], 'true');
    expect(find.text('Nothing found.'), findsOneWidget);

    // 다시 전체로 돌려 검색
    await tester.tap(find.text('Hidden').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('admin-search')), '정방');
    await tester.tap(find.widgetWithText(FilledButton, 'Search'));
    await tester.pumpAndSettle();
    expect(server.calls.last.queryParameters['q'], '정방');
    expect(find.byKey(const Key('spot-jeongbang-falls')), findsOneWidget);
    expect(find.byKey(const Key('spot-udo')), findsNothing);
  });

  testWidgets('관리자 목록을 못 받으면 오류 + Try again', (tester) async {
    final server = FakeServer(status: {'/admin/spots': 503}, detail: {'/admin/spots': 'admin_unavailable'})..admin = true;
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    await tester.tap(find.widgetWithText(TextButton, 'Admin'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    server.status = {};
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('spot-jeongbang-falls')), findsOneWidget);
  });

  // ── 관리자 B: 여행지 추가 · 수정 폼(web AdminSpotForm) ──
  Future<void> openAdmin(WidgetTester tester, FakeServer server) async {
    await boot(tester, server.client());
    await signInWithCode(tester, server);
    await tester.tap(find.widgetWithText(TextButton, 'Admin'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String field, String text) async {
    final f = find.byKey(Key('spot-form-$field'));
    await tester.ensureVisible(f);
    await tester.enterText(f, text);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('관리자 폼: 추가 — 빈 칸 · 제주 밖 · 같은 id 안내, 드라마 골라 저장하면 목록 맨 앞에', (tester) async {
    final server = FakeServer()..admin = true;
    await openAdmin(tester, server);
    await tester.tap(find.text('+ Add a place'));
    await tester.pumpAndSettle();
    expect(find.text('New place'), findsOneWidget);
    expect(find.text('Our Blues 우리들의 블루스 · Hidden'), findsOneWidget); // 숨긴 드라마도 고를 수 있음

    await tapText(tester, 'Save');
    expect(find.text('Please fix the fields marked below.'), findsOneWidget);
    expect(find.text('Please fill this in.'), findsWidgets);
    expect(server.requests.where((r) => r.method == 'POST' && r.url.path == '/admin/spots'), isEmpty); // 서버에 안 보냄

    await type(tester, 'name_en', 'Udo');
    await type(tester, 'name_ko', '시험 해변');
    await type(tester, 'district', 'Jeju City');
    await type(tester, 'lat', '37.5');
    await type(tester, 'lng', '126.5');
    await type(tester, 'story', 'Quiet.');
    await tester.ensureVisible(find.byKey(const Key('spot-form-area')));
    await tester.tap(find.byKey(const Key('spot-form-area')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jeju City area').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('This is outside Jeju.'), findsOneWidget);

    // 이름에서 만든 id(udo)가 이미 있음 → 서버 409 → id 칸에 표시
    await type(tester, 'lat', '33.5');
    await tapText(tester, 'Save');
    expect(find.text('A place with this ID already exists. Please change the ID.'), findsOneWidget);
    expect(find.text('This value isn’t valid.'), findsOneWidget);

    await type(tester, 'id', 'test-beach');
    await tester.ensureVisible(find.byKey(const Key('spot-form-drama-$tangerines')));
    await tester.tap(find.byKey(const Key('spot-form-drama-$tangerines')));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('New place'), findsNothing); // 닫힘
    final sent = jsonDecode(server.requests.lastWhere((r) => r.method == 'POST' && r.url.path == '/admin/spots').body);
    expect(sent, containsPair('id', 'test-beach'));
    expect(sent, containsPair('lat', 33.5));
    expect(sent, containsPair('area', 'jeju'));
    expect(sent, containsPair('dramas', [tangerines]));
    expect(find.byKey(const Key('spot-test-beach')), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('spot-test-beach'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('spot-dongmun-market'))).dy)); // 맨 앞
  });

  testWidgets('관리자 폼: 수정 — 바뀐 칸만 PATCH, id 는 못 고침, 서버 칸 오류는 그 칸에, 그대로 저장하면 닫기만', (tester) async {
    final server = FakeServer()..admin = true;
    await openAdmin(tester, server);
    final row = find.byKey(const Key('spot-jeongbang-falls'));
    await tester.tap(find.descendant(of: row, matching: find.text('Edit')));
    await tester.pumpAndSettle();
    expect(find.text('Edit: Jeongbang Falls'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('spot-form-id'))).enabled, isFalse);

    // 아무것도 안 바꾸고 저장 → 서버에 안 보내고 닫힘
    await tapText(tester, 'Save');
    expect(find.text('Edit: Jeongbang Falls'), findsNothing);
    expect(server.requests.where((r) => r.method == 'PATCH'), isEmpty);

    await tester.tap(find.descendant(of: row, matching: find.text('Edit')));
    await tester.pumpAndSettle();
    await type(tester, 'story', 'server-bad');
    await tapText(tester, 'Save');
    expect(find.text('This is too long.'), findsOneWidget);

    await type(tester, 'story', 'New story.');
    await tapText(tester, 'Save');
    expect(find.text('Edit: Jeongbang Falls'), findsNothing);
    final patch = server.requests.lastWhere((r) => r.method == 'PATCH');
    expect(patch.url.path, '/admin/spots/jeongbang-falls');
    expect(jsonDecode(patch.body), {'story': 'New story.'});
  });

  // ── 관리자 E: AI 탭(web AdminAi) ──
  testWidgets('관리자 AI 탭: 예시 → 묻기 → 요약 · 경고 · 카드(반영 불가는 체크칸 없음) → 하나 빼고 반영 → 여행지 목록 다시 받음', (tester) async {
    final server = FakeServer()..admin = true;
    await openAdmin(tester, server);
    await tester.tap(find.byKey(const Key('admin-tab-1')));
    await tester.pumpAndSettle();
    final ask = find.widgetWithText(FilledButton, 'Ask AI');
    expect(tester.widget<FilledButton>(ask).onPressed, isNull); // 빈 칸이면 못 물음

    await tester.tap(find.byType(ActionChip).first);
    await tester.pump();
    expect(tester.widget<TextField>(find.byKey(const Key('admin-ai-input'))).controller!.text, isNotEmpty);
    await tester.tap(ask);
    await tester.pumpAndSettle();
    expect(find.text('4 changes suggested.'), findsOneWidget);
    expect(find.textContaining('AI can get facts'), findsOneWidget);
    final far = find.byKey(const Key('ai-change-far'));
    expect(find.descendant(of: far, matching: find.byType(Checkbox)), findsNothing);
    expect(find.descendant(of: far, matching: find.textContaining('Can’t apply')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ai-change-test-beach')), matching: find.textContaining('Check the pin')), findsOneWidget);
    expect(find.text('Apply 3 changes'), findsOneWidget);

    // 없는 곳 숨기기는 빼고 반영
    final gone = find.byKey(const Key('ai-change-gone'));
    await tester.ensureVisible(gone);
    await tester.tap(find.descendant(of: gone, matching: find.byType(Checkbox)));
    await tester.pump();
    expect(find.text('Apply 2 changes'), findsOneWidget);
    int spotLoads() => server.requests.where((r) => r.method == 'GET' && r.url.path == '/admin/spots').length;
    final before = spotLoads();
    await tester.ensureVisible(find.text('Apply 2 changes'));
    await tester.tap(find.text('Apply 2 changes'));
    await tester.pumpAndSettle();
    for (final id in ['test-beach', 'jeongbang-falls']) {
      expect(find.descendant(of: find.byKey(Key('ai-change-$id')), matching: find.textContaining('✓ Applied')), findsOneWidget);
    }
    expect(find.descendant(of: find.byKey(const Key('ai-change-gone')), matching: find.textContaining('✓ Applied')), findsNothing);
    expect(find.textContaining('Done.'), findsOneWidget);
    expect(spotLoads(), before + 1); // 여행지 탭 목록 다시 받음
    expect(server.calls.where((u) => u.path == '/admin/spots/gone/hide'), isEmpty);
  });

  // ── 관리자 D: 사용자 탭(web AdminUsers) ──
  testWidgets('관리자 사용자 탭: 자기 계정은 「You」만 · 단추 없음, 정지는 확인 뒤(취소하면 안 보냄) · 해제는 바로 · 검색', (tester) async {
    final server = FakeServer()..admin = true;
    await openAdmin(tester, server);
    await tester.tap(find.byKey(const Key('admin-tab-3')));
    await tester.pumpAndSettle();
    final me = find.byKey(const Key('user-u-me'));
    final guest = find.byKey(const Key('user-u-2'));
    expect(find.descendant(of: me, matching: find.text('You')), findsOneWidget);
    expect(find.descendant(of: me, matching: find.byType(OutlinedButton)), findsNothing);
    expect(find.descendant(of: guest, matching: find.textContaining('Never signed in')), findsOneWidget);
    expect(find.descendant(of: me, matching: find.textContaining('Last sign-in 2026-12-0')), findsOneWidget);

    // 정지 → 확인 창에서 취소 → 안 보냄
    await tester.tap(find.descendant(of: guest, matching: find.text('Suspend')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Suspend guest@x.co?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.calls.where((u) => u.path.contains('/suspend')), isEmpty);

    // 정지 → 확인 → 정지됨, 단추는 해제로
    await tester.tap(find.descendant(of: guest, matching: find.text('Suspend')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Suspend')));
    await tester.pumpAndSettle();
    expect(server.calls.last.path, '/admin/users/u-2/suspend');
    expect(find.descendant(of: guest, matching: find.text('Suspended')), findsOneWidget);

    // 해제는 묻지 않고 바로
    await tester.tap(find.descendant(of: guest, matching: find.text('Lift suspension')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(server.calls.last.path, '/admin/users/u-2/unsuspend');
    expect(find.descendant(of: guest, matching: find.text('Active')), findsOneWidget);

    // 검색
    await tester.enterText(find.byKey(const Key('admin-search')).last, 'guest');
    await tester.tap(find.widgetWithText(FilledButton, 'Search').last);
    await tester.pumpAndSettle();
    expect(server.calls.last.queryParameters['q'], 'guest');
    expect(find.byKey(const Key('user-u-me')), findsNothing);
  });

  // ── 관리자 C: 드라마 탭(web AdminDramas) ──
  testWidgets('관리자 드라마 탭: 목록 · 거르기 · 숨기기 · 추가(같은 id 안내) · 수정은 바뀐 제목만 · 탭을 오가도 여행지 검색이 남음', (tester) async {
    final server = FakeServer()..admin = true;
    await openAdmin(tester, server);
    // 여행지 탭에서 검색해 두고 드라마 탭으로
    await tester.enterText(find.byKey(const Key('admin-search')), '정방');
    await tester.tap(find.widgetWithText(FilledButton, 'Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-tab-2')));
    await tester.pumpAndSettle();
    final ours = find.byKey(const Key('drama-our-blues'));
    expect(find.byKey(const Key('drama-$tangerines')), findsOneWidget);
    expect(find.descendant(of: ours, matching: find.text('Hidden')), findsOneWidget);
    expect(find.text('$tangerines · Filming spots: 1'), findsOneWidget);

    await tester.tap(find.descendant(of: ours, matching: find.text('Show again')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: ours, matching: find.text('Visible')), findsOneWidget);
    expect(server.calls.last.path, '/admin/dramas/our-blues/show');

    // 숨긴 것만 → 없음 → 전체로
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden').last);
    await tester.pumpAndSettle();
    expect(server.calls.last.queryParameters['hidden'], 'true');
    expect(find.text('Nothing found.'), findsOneWidget);
    await tester.tap(find.text('Hidden').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();

    // 추가: 빈 칸 → 같은 id → 새 id 로 저장 → 맨 앞
    await tester.tap(find.text('+ Add a drama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in.'), findsNWidgets(2));
    await tester.enterText(find.byKey(const Key('drama-form-title_en')), 'Our Blues');
    await tester.enterText(find.byKey(const Key('drama-form-title_ko')), '우리들의 블루스');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('A place with this ID already exists. Please change the ID.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('drama-form-id')), 'the-remarried-empress');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('drama-the-remarried-empress')), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('drama-the-remarried-empress'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('drama-$tangerines'))).dy));

    // 수정: id 잠김, 서버 칸 오류, 바뀐 제목만 PATCH
    await tester.tap(find.descendant(of: find.byKey(const Key('drama-$tangerines')), matching: find.text('Edit')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('drama-form-id'))).enabled, isFalse);
    await tester.enterText(find.byKey(const Key('drama-form-title_ko')), 'server-bad');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This is too long.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('drama-form-title_ko')), '폭싹 속았수다!');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final patch = server.requests.lastWhere((r) => r.method == 'PATCH');
    expect(patch.url.path, '/admin/dramas/$tangerines');
    expect(jsonDecode(patch.body), {'title_ko': '폭싹 속았수다!'});
    expect(find.textContaining('폭싹 속았수다!'), findsOneWidget);

    // 여행지 탭으로 돌아가면 검색 결과가 그대로
    await tester.tap(find.byKey(const Key('admin-tab-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('spot-jeongbang-falls')), findsOneWidget);
    expect(find.byKey(const Key('spot-udo')), findsNothing);
  });
}
