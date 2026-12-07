// 테스트에서 함께 쓰는 가짜 자료와 가짜 서버.
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/map_camera.dart';
import 'package:jeju_without_a_car/map_surface.dart';
import 'package:jeju_without_a_car/privacy.dart';

/// docs/api.md 의 Place 모양.
Map<String, dynamic> placeJson({
  String id = 'jeongbang-falls',
  String nameEn = 'Jeongbang Falls',
  String nameKo = '정방폭포',
  String area = 'seogwipo',
  double lat = 33.2448,
  double lng = 126.5719,
  bool drama = false,
  List<String> dramas = const [],
  int? walkM = 138,
  String? note,
}) =>
    {
      'id': id,
      'name_en': nameEn,
      'name_ko': nameKo,
      'say': 'jung-bang pok-po',
      'area': area,
      'district': area == 'jeju' ? 'Jeju City' : 'Seogwipo City',
      'lat': lat,
      'lng': lng,
      'drama': drama,
      'dramas': dramas,
      'story': 'One of the few waterfalls in Asia that drops straight into the sea.',
      'stop': {
        'ids': ['406001505', '406001506'],
        'name_ko': '서복전시관',
        'name_en': 'Seobok Exhibition',
        'say': 'suh-bok-jun-si-gwan',
        'lat': 33.24502,
        'lng': 126.57044,
        'walk_m': walkM,
        'note': note,
      },
    };

/// 제주시 1곳(드라마) + 서귀포 2곳.
const tangerines = 'when-life-gives-you-tangerines';

List<Map<String, dynamic>> threePlaces() => [
      placeJson(id: 'dongmun-market', nameEn: 'Dongmun Market', nameKo: '동문재래시장', area: 'jeju', lat: 33.5115, lng: 126.5262, drama: true, dramas: [tangerines]),
      placeJson(),
      placeJson(id: 'udo', nameEn: 'Udo Island', nameKo: '우도', lat: 33.5, lng: 126.95, walkM: null, note: 'Take the ferry from Seongsan Port.'),
    ];

Map<String, dynamic> nearStopJson() =>
    {'ids': ['406000325'], 'name_ko': '제주은행', 'name_en': 'Jeju Bank', 'lat': 33.24808, 'lng': 126.56356, 'distance_m': 76};

Map<String, dynamic> arrivalsJson({List<Map<String, dynamic>>? buses}) => {
      'stations': ['406001505', '406001506'],
      'updated': '2026-12-01T06:46:00+00:00',
      'buses': buses ??
          [
            {'route': '201', 'minutes': 4, 'stops_away': 2, 'toward_ko': '서귀포버스터미널', 'toward_en': 'Seogwipo Bus Terminal', 'low_floor': true},
            {'route': '600', 'minutes': null, 'stops_away': null, 'toward_ko': null, 'toward_en': null, 'low_floor': false},
          ],
    };

/// 주소(path)별로 정해 둔 답을 돌려주는 가짜 서버. 부른 주소를 [calls] 에 남깁니다.
class FakeServer {
  FakeServer({this.places, this.placesByLang = const {}, this.nearest, this.arrivals, this.status = const {}, this.detail = const {}});
  List<Map<String, dynamic>>? places;
  Map<String, List<Map<String, dynamic>>> placesByLang; // ?lang= 별로 다른 여행지 글(번역)을 줄 때
  Map<String, dynamic>? nearest;
  Map<String, dynamic>? arrivals;
  Map<String, int> status; // path → 강제로 돌려줄 오류 번호
  Map<String, String> detail; // path → 강제 오류와 함께 줄 detail(docs/api.md 챗봇 표)
  final calls = <Uri>[];
  final requests = <http.Request>[]; // 헤더 · 본문까지 볼 때

  // ── 챗봇 · 로그인(docs/api.md) ──
  static const goodCode = '123456';
  static const goodKey = 'AIzaGOOD-key-0123456789abcdef';
  int freeLeft = 3;
  final emails = <String>[];
  int refreshes = 0;
  // 지금 살아 있는 접근 토큰들(로그인 · 연장 때 생김)
  final tokens = <String>{'saved-access'};
  var deleted = 0; // 계정 삭제 횟수

  // ── 관리자(docs/api.md "관리자 주소") ──
  bool admin = false; // 로그인한 사람이 관리자인지
  int pageSize = 20; // 더 보기를 시험하려고 줄일 수 있음
  // 숨김 여부까지 든 여행지(관리자 목록). 기본은 threePlaces 에 우도만 숨김.
  late final List<Map<String, dynamic>> adminSpots = [
    for (final p in threePlaces()) {...p, 'hidden': p['id'] == 'udo'},
  ];

  // 관리자 드라마(숨긴 것까지). 기본은 폭싹 속았수다 + 숨긴 우리들의 블루스.
  final adminDramas = <Map<String, dynamic>>[
    {'id': tangerines, 'title_en': 'When Life Gives You Tangerines', 'title_ko': '폭싹 속았수다', 'hidden': false, 'places': 1},
    {'id': 'our-blues', 'title_en': 'Our Blues', 'title_ko': '우리들의 블루스', 'hidden': true, 'places': 0},
  ];

  // 관리자 사용자(로그인한 관리자 a@b.co 자신 + 다른 한 명, 한 번도 로그인 안 함).
  final adminUsers = <Map<String, dynamic>>[
    {'id': 'u-me', 'email': 'a@b.co', 'created_at': '2026-12-01T00:00:00Z', 'last_sign_in_at': '2026-12-06T00:00:00Z', 'suspended': false},
    {'id': 'u-2', 'email': 'guest@x.co', 'created_at': '2026-12-02T00:00:00Z', 'last_sign_in_at': null, 'suspended': false},
  ];

  // AI 제안(POST /admin/ai/plan 이 그대로 돌려줌): 새 해변 추가 · 정방폭포 소개 줄이기 · 제주 밖 좌표(반영 불가) · 없는 곳 숨기기(반영 때 404).
  Map<String, dynamic> aiPlan = {
    'summary': '4 changes suggested.',
    'changes': [
      {
        'action': 'add', 'id': 'test-beach', 'reason': 'Quiet beach.', 'errors': {}, 'before': {},
        'fields': {'name_en': 'Test Beach', 'name_ko': '시험 해변', 'say': '', 'area': 'jeju', 'district': 'Hallim', 'lat': 33.39, 'lng': 126.23, 'dramas': [], 'story': 'Quiet.'},
      },
      {'action': 'update', 'id': 'jeongbang-falls', 'reason': '', 'errors': {}, 'fields': {'story': 'Short.'}, 'before': {'story': 'Long.'}},
      {
        'action': 'add', 'id': 'far', 'reason': '', 'errors': {'lat': 'outside_jeju'}, 'before': {},
        'fields': {'name_en': 'Far Away', 'name_ko': '먼 곳', 'area': 'jeju', 'district': 'X', 'lat': 35.0, 'lng': 126.5, 'story': 'x'},
      },
      {'action': 'hide', 'id': 'gone', 'reason': 'Closed.', 'errors': {}, 'fields': {}, 'before': {}},
    ],
  };
  final translateFails = <String>{}; // 이 id 는 번역이 실패

  Object? _admin(http.Request req, bool authed) {
    final path = req.url.path;
    if (!path.startsWith('/admin/')) return null;
    if (!authed) return const _Err(401, 'login_required');
    if (!admin) return const _Err(403, 'admin_only');
    if (path == '/admin/me') return {'email': 'a@b.co'};
    if (path == '/admin/spots' && req.method == 'GET') {
      final q = req.url.queryParameters;
      final words = (q['q'] ?? '').toLowerCase();
      final hit = [
        for (final s in adminSpots)
          if ((q['hidden'] == null || '${s['hidden']}' == q['hidden']) &&
              (q['area'] == null || s['area'] == q['area']) &&
              (words.isEmpty || '${s['id']} ${s['name_en']} ${s['name_ko']}'.toLowerCase().contains(words)))
            s,
      ];
      final start = q['cursor'] == null ? 0 : hit.indexWhere((s) => s['id'] == q['cursor']) + 1;
      final page = hit.skip(start).take(pageSize).toList();
      final more = start + page.length < hit.length;
      return {'items': page, 'next_cursor': more ? page.last['id'] : null};
    }
    if (path == '/admin/dramas' && req.method == 'GET') {
      final q = req.url.queryParameters;
      final words = (q['q'] ?? '').toLowerCase();
      return {
        'items': [
          for (final d in adminDramas)
            if ((q['hidden'] == null || '${d['hidden']}' == q['hidden']) &&
                (words.isEmpty || '${d['id']} ${d['title_en']} ${d['title_ko']}'.toLowerCase().contains(words)))
              d,
        ],
        'next_cursor': null,
      };
    }
    if (path == '/admin/dramas' && req.method == 'POST') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final id = (body['id'] ?? (body['title_en'] as String).toLowerCase().replaceAll(' ', '-')) as String;
      if (adminDramas.any((d) => d['id'] == id)) return const _Err(409, 'id_taken');
      final row = {...body, 'id': id, 'hidden': false, 'places': 0};
      adminDramas.insert(0, row);
      return row;
    }
    final dEdit = RegExp(r'^/admin/dramas/([^/]+)$').firstMatch(path);
    if (dEdit != null && req.method == 'PATCH') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if ('${body['title_ko']}'.contains('server-bad')) return const _Fields({'title_ko': 'too_long'});
      final i = adminDramas.indexWhere((d) => d['id'] == dEdit[1]);
      if (i < 0) return const _Err(404, 'not_found');
      adminDramas[i] = {...adminDramas[i], ...body};
      return adminDramas[i];
    }
    final dHide = RegExp(r'^/admin/dramas/([^/]+)/(hide|show)$').firstMatch(path);
    if (dHide != null) {
      final i = adminDramas.indexWhere((d) => d['id'] == dHide[1]);
      if (i < 0) return const _Err(404, 'not_found');
      adminDramas[i] = {...adminDramas[i], 'hidden': dHide[2] == 'hide'};
      return adminDramas[i];
    }
    // 추가 · 수정: 서버 규칙 중 화면이 먼저 못 잡는 것만 흉내(같은 id, 서버 쪽 칸 오류).
    if (path == '/admin/spots' && req.method == 'POST') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final id = (body['id'] ?? (body['name_en'] as String).toLowerCase().replaceAll(' ', '-')) as String;
      if (adminSpots.any((s) => s['id'] == id)) return const _Err(409, 'id_taken');
      final row = {...threePlaces()[1], ...body, 'id': id, 'drama': (body['dramas'] as List).isNotEmpty, 'hidden': false};
      adminSpots.insert(0, row);
      return row;
    }
    final edit = RegExp(r'^/admin/spots/([^/]+)$').firstMatch(path);
    if (edit != null && req.method == 'PATCH') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if ('${body['story']}'.contains('server-bad')) return const _Fields({'story': 'too_long'});
      final i = adminSpots.indexWhere((s) => s['id'] == edit[1]);
      if (i < 0) return const _Err(404, 'not_found');
      adminSpots[i] = {...adminSpots[i], ...body};
      return adminSpots[i];
    }
    final m = RegExp(r'^/admin/spots/([^/]+)/(hide|show)$').firstMatch(path);
    if (m != null) {
      final i = adminSpots.indexWhere((s) => s['id'] == m[1]);
      if (i < 0) return const _Err(404, 'not_found');
      adminSpots[i] = {...adminSpots[i], 'hidden': m[2] == 'hide'};
      return adminSpots[i];
    }
    if (path == '/admin/users' && req.method == 'GET') {
      final words = (req.url.queryParameters['q'] ?? '').toLowerCase();
      return {
        'items': [for (final u in adminUsers) if ('${u['email']}'.contains(words)) u],
        'next_cursor': null,
      };
    }
    final sus = RegExp(r'^/admin/users/([^/]+)/(suspend|unsuspend)$').firstMatch(path);
    if (sus != null) {
      final i = adminUsers.indexWhere((u) => u['id'] == sus[1]);
      if (i < 0) return const _Err(404, 'not_found');
      if (adminUsers[i]['email'] == 'a@b.co') return const _Err(400, 'cannot_suspend_self');
      adminUsers[i] = {...adminUsers[i], 'suspended': sus[2] == 'suspend'};
      return adminUsers[i];
    }
    if (path == '/admin/ai/plan') return aiPlan;
    if (path.startsWith('/admin/ai/translate/') && translateFails.contains(path.split('/').last)) return const _Err(502, 'ai_failed');
    if (path.startsWith('/admin/ai/translate/')) {
      return {'langs': ['ko', 'ja', 'zh-Hans', 'zh-Hant', 'ru', 'ar', 'id', 'hi', 'mn']};
    }
    return null;
  }

  Object? _chat(http.Request req) {
    final body = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;
    final token = (req.headers['Authorization'] ?? '').replaceFirst('Bearer ', '');
    final key = req.headers['X-Gemini-Key'];
    final authed = tokens.contains(token);
    final adminAnswer = _admin(req, authed);
    if (adminAnswer != null) return adminAnswer;
    switch (req.url.path) {
      case '/auth/email':
        if (body['consent'] != privacyVersion) return const _Err(400, 'consent_required');
        emails.add(body['email'] as String);
        return const _NoContent();
      case '/auth/verify':
        if (body['code'] != goodCode) return const _Err(400, 'code_invalid');
        tokens.add('access-1');
        return {'access_token': 'access-1', 'refresh_token': 'refresh-1', 'expires_in': 3600};
      case '/auth/refresh':
        if (body['refresh_token'] != 'saved-refresh' && body['refresh_token'] != 'refresh-1') return const _Err(401, 'login_required');
        refreshes++;
        tokens.add('access-r$refreshes');
        return {'access_token': 'access-r$refreshes', 'refresh_token': 'refresh-1', 'expires_in': 3600};
      case '/auth/me':
        if (req.method != 'DELETE') return null;
        if (!authed) return const _Err(401, 'login_required');
        deleted++;
        tokens.remove(token);
        return const _NoContent();
      case '/chat/quota':
        return authed ? {'free_left': freeLeft, 'free_total': 3} : const _Err(401, 'login_required');
      case '/chat/key-check':
        if (!authed) return const _Err(401, 'login_required');
        return key == goodKey ? {'ok': true} : const _Err(400, 'own_key_invalid');
      case '/chat':
        if (!authed) return const _Err(401, 'login_required');
        if (key != null) {
          if (key != goodKey) return const _Err(400, 'own_key_invalid');
          return {'response': 'Answer (own key) to: ${body['message']} [${body['lang']}]', 'free_left': null};
        }
        if (freeLeft <= 0) return const _Err(403, 'free_used_up');
        freeLeft--;
        return {'response': 'Answer to: ${body['message']} [${body['lang']}]', 'free_left': freeLeft};
    }
    return null;
  }

  ApiClient client() => ApiClient(baseUrl: 'http://test', client: MockClient(_handle));

  Future<http.Response> _handle(http.Request req) async {
    calls.add(req.url);
    requests.add(req);
    final forced = status[req.url.path];
    if (forced != null) return http.Response(jsonEncode({'detail': detail[req.url.path] ?? 'no'}), forced);
    final chat = _chat(req);
    if (chat is _NoContent) return http.Response('', 204);
    if (chat is _Err) return http.Response(jsonEncode({'detail': chat.detail}), chat.status);
    if (chat is _Fields) return http.Response(jsonEncode({'detail': {'errors': chat.errors}}), 422);
    if (chat != null) return http.Response.bytes(utf8.encode(jsonEncode(chat)), 200, headers: {'content-type': 'application/json'});
    final body = switch (req.url.path) {
      '/places' => {'items': placesByLang[req.url.queryParameters['lang']] ?? places ?? threePlaces()},
      '/dramas' => {
          'items': [
            {'id': tangerines, 'title': req.url.queryParameters['lang'] == 'ko' ? '폭싹 속았수다' : 'When Life Gives You Tangerines', 'title_ko': '폭싹 속았수다', 'places': 1},
          ],
        },
      '/stops/nearest' => nearest ?? nearStopJson(),
      '/arrivals' => arrivals ?? arrivalsJson(),
      _ => null,
    };
    if (body == null) return http.Response('{"detail":"Not Found"}', 404);
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});
  }
}

/// 서버가 꺼져 있는 상황.
ApiClient deadServer() => ApiClient(baseUrl: 'http://test', client: MockClient((_) async => throw Exception('connection refused')));

class _NoContent {
  const _NoContent();
}

/// 관리자 추가 · 수정의 422 칸 오류.
class _Fields {
  const _Fields(this.errors);
  final Map<String, String> errors;
}

class _Err {
  const _Err(this.status, this.detail);
  final int status;
  final String detail;
}

/// 가짜 지도 엔진. 진짜 지도(폰의 지도 화면)는 flutter test 에서 그릴 수 없어서, 받은 층과 카메라를 기록하고
/// 핀을 누를 수 있는 단추로만 그립니다(`pin-<id>` 키).
class FakeMap extends ChangeNotifier implements MapSurface {
  MapLayers layers = const MapLayers();
  final List<Camera> cameras = [];
  final List<double> zooms = [];
  final List<String> langs = []; // 지도에 넘어간 글자 언어(바뀔 때마다)
  MapSurfaceArgs? args;

  Widget build(MapSurfaceArgs a) {
    if (langs.isEmpty || langs.last != a.lang) langs.add(a.lang);
    final first = args == null;
    args = a;
    // 진짜 지도처럼 스타일이 준비되면 한 번 알려 줍니다(그리는 중이 아니라 다음 차례에).
    if (first) Future.microtask(() => a.onReady(this));
    return _FakeMapView(map: this);
  }

  @override
  Future<void> show(MapLayers l) async {
    layers = l;
    notifyListeners();
  }
  @override
  Future<void> move(Camera camera, {bool animate = true}) async => cameras.add(camera);
  @override
  Future<void> zoomBy(double delta) async => zooms.add(delta);
}

class _FakeMapView extends StatelessWidget {
  const _FakeMapView({required this.map});
  final FakeMap map;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: map,
      builder: (context, _) => Wrap(children: [
        for (final p in map.layers.pins)
          GestureDetector(
            key: ValueKey('pin-${p.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => map.args!.onPinTap(p.id),
            child: const SizedBox(width: 20, height: 20),
          ),
      ]));
}
