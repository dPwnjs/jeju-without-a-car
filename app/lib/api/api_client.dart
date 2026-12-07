// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 주소·응답 모양은 docs/api.md 를 따릅니다(web/src/lib/api.ts 와 같은 세 주소).
// 제주 버스정보시스템 같은 바깥 서버는 부르지 않습니다 — 반드시 우리 서버(api)를 거칩니다.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../admin.dart';
import '../config.dart';
import '../models/place.dart';

/// 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류.
/// message 는 개발용 영어이고, 화면 문구는 statusCode · detail 로 고른 언어에서 고릅니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  /// 서버가 준 정해진 오류 이름(docs/api.md 챗봇 표의 `detail`, 예: login_required). 없으면 null.
  final String? detail;

  /// 관리자 추가 · 수정 422 의 칸 오류(칸 이름 → 코드, web ApiError.errors). 없으면 null.
  final Map<String, String>? errors;

  const ApiException(this.message, {this.statusCode, this.detail, this.errors});

  /// web 의 ApiError.status 와 같게: 서버에 닿지 못했으면 0.
  int get status => statusCode ?? 0;

  @override
  String toString() => message;
}

/// [client] 를 밖에서 넣을 수 있게 해 두면 테스트에서 가짜 서버를 꽂을 수 있습니다.
class ApiClient {
  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? Config.apiUrl;

  /// 여행지 26곳. 이름 · 소개 · 정류장 이름은 [lang] 언어로 옵니다(번역이 없으면 영어, docs/api.md "언어").
  Future<List<Place>> places({String lang = 'en'}) async {
    final json = await _get('/places', query: {'lang': lang}) as Map<String, dynamic>;
    return [for (final p in json['items'] as List) Place.fromJson(p as Map<String, dynamic>)];
  }

  /// 가장 가까운 정류장. 제주 밖이면 404 → ApiException.
  /// 촬영지가 있는 드라마. 제목은 [lang] 언어(docs/api.md "Drama").
  Future<List<Drama>> dramas({String lang = 'en'}) async {
    final json = await _get('/dramas', query: {'lang': lang}) as Map<String, dynamic>;
    return [for (final d in json['items'] as List) Drama.fromJson(d as Map<String, dynamic>)];
  }

  Future<NearStop> nearestStop(double lat, double lng, {String lang = 'en'}) async => NearStop.fromJson(
      await _get('/stops/nearest', query: {'lat': lat.toStringAsFixed(5), 'lng': lng.toStringAsFixed(5), 'lang': lang})
          as Map<String, dynamic>);

  /// 정류장(길 양쪽 번호들)의 실시간 버스. 버스정보 서버가 안 되면 503 → ApiException.
  Future<Arrivals> arrivals(List<String> stationIds) async =>
      Arrivals.fromJson(await _get('/arrivals', query: {'stations': stationIds.join(',')}) as Map<String, dynamic>);

  /// 챗봇 대화(로그인 필요). [ownKey] 가 있으면 본인 Gemini 키로 묻고 무료 횟수를 쓰지 않습니다.
  /// 키는 이 요청의 헤더로만 보내고 서버는 저장하지 않습니다(docs/api.md 챗봇).
  Future<ChatReply> chat(String message, List<ChatMessage> history,
      {String lang = 'en', required String token, String? ownKey}) async {
    final body = jsonEncode({
      'message': message,
      'history': [for (final m in history) m.toJson()],
      'lang': lang,
    });
    final json = await _post('/chat', body: body, headers: _auth(token, ownKey)) as Map<String, dynamic>;
    return ChatReply(response: json['response'] as String, freeLeft: (json['free_left'] as num?)?.toInt());
  }

  /// 남은 무료 질문 수.
  Future<int> quota(String token) async =>
      ((await _get('/chat/quota', headers: _auth(token, null)) as Map<String, dynamic>)['free_left'] as num).toInt();

  /// 본인 키가 되는지 확인(질문 횟수 · 비용 없음). 틀린 키는 400 own_key_invalid.
  Future<void> keyCheck(String token, String ownKey) async {
    await _post('/chat/key-check', body: '{}', headers: _auth(token, ownKey));
  }

  /// 로그인 메일 보내기. 앱은 redirect_to 를 빼고 보내고, 메일 속 6자리 코드로 로그인합니다.
  /// [consent]: 사람이 체크해 동의한 처리방침 버전(lib/privacy.dart). 없거나 다르면 서버가 400 consent_required.
  Future<void> loginEmail(String email, String consent) async {
    await _post('/auth/email', body: jsonEncode({'email': email, 'consent': consent}));
  }

  /// 메일 속 코드로 로그인 → `{access_token, refresh_token, expires_in}`.
  Future<Map<String, dynamic>> verifyCode(String email, String code) async =>
      await _post('/auth/verify', body: jsonEncode({'email': email, 'code': code})) as Map<String, dynamic>;

  /// 로그인 연장 → 같은 모양. 갱신 토큰이 틀리면 401 login_required.
  Future<Map<String, dynamic>> refresh(String refreshToken) async =>
      await _post('/auth/refresh', body: jsonEncode({'refresh_token': refreshToken})) as Map<String, dynamic>;

  /// 계정 삭제(되돌릴 수 없음) → 204. 토큰이 틀리면 401 login_required.
  Future<void> deleteAccount(String token) async {
    final http.Response response;
    try {
      response = await _client
          .delete(Uri.parse('$baseUrl/auth/me'), headers: {'Accept': 'application/json', ..._auth(token, null)})
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('Can\'t reach the server. Please try again in a moment.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('The server answered ${response.statusCode}.', statusCode: response.statusCode, detail: _detail(response));
    }
  }

  // ── 관리자(docs/api.md "관리자 주소"). 서버가 주소마다 관리자인지 다시 막습니다 ──

  /// 관리자면 `{email}`, 아니면 403 admin_only · 로그인이 틀리면 401.
  Future<String> adminMe(String token) async =>
      ((await _get('/admin/me', headers: _auth(token, null)) as Map<String, dynamic>)['email'] ?? '') as String;

  /// 숨긴 것까지 모든 여행지를 20개씩. [hidden] · [area] 가 null 이면 거르지 않음.
  Future<CursorPage<AdminSpot>> adminSpots(String token, String q, String? cursor, {bool? hidden, String? area}) async {
    final j = await _get('/admin/spots', query: listQuery(q, cursor, hidden: hidden, area: area), headers: _auth(token, null))
        as Map<String, dynamic>;
    return CursorPage([for (final s in j['items'] as List) AdminSpot.fromJson(s as Map<String, dynamic>)], j['next_cursor'] as String?);
  }

  /// 숨김 · 다시 보이기 → 바뀐 여행지.
  Future<AdminSpot> setSpotHidden(String token, String id, bool hidden) async => AdminSpot.fromJson(
      await _post('/admin/spots/${Uri.encodeComponent(id)}/${hidden ? 'hide' : 'show'}', body: '{}', headers: _auth(token, null))
          as Map<String, dynamic>);

  /// 여행지 추가 → 201 새 여행지. 칸 오류는 ApiException.errors, 같은 id 는 detail id_taken.
  Future<AdminSpot> createSpot(String token, Map<String, Object?> input) async =>
      AdminSpot.fromJson(await _send('POST', '/admin/spots', body: jsonEncode(input), headers: _auth(token, null)) as Map<String, dynamic>);

  /// 여행지 수정: 보낸 칸만 고침.
  Future<AdminSpot> updateSpot(String token, String id, Map<String, Object?> input) async => AdminSpot.fromJson(
      await _send('PATCH', '/admin/spots/${Uri.encodeComponent(id)}', body: jsonEncode(input), headers: _auth(token, null))
          as Map<String, dynamic>);

  /// 숨긴 것까지 모든 드라마를 20개씩(드라마 탭 · 여행지 폼의 체크칸). [hidden] 이 null 이면 거르지 않음.
  Future<CursorPage<AdminDrama>> adminDramas(String token, String q, String? cursor, {bool? hidden}) async {
    final j = await _get('/admin/dramas', query: listQuery(q, cursor, hidden: hidden), headers: _auth(token, null)) as Map<String, dynamic>;
    return CursorPage([for (final d in j['items'] as List) AdminDrama.fromJson(d as Map<String, dynamic>)], j['next_cursor'] as String?);
  }

  /// 드라마 추가 → 201. 같은 id 는 detail id_taken.
  Future<AdminDrama> createDrama(String token, Map<String, Object?> input) async =>
      AdminDrama.fromJson(await _send('POST', '/admin/dramas', body: jsonEncode(input), headers: _auth(token, null)) as Map<String, dynamic>);

  /// 드라마 수정: 보낸 칸만.
  Future<AdminDrama> updateDrama(String token, String id, Map<String, Object?> input) async => AdminDrama.fromJson(
      await _send('PATCH', '/admin/dramas/${Uri.encodeComponent(id)}', body: jsonEncode(input), headers: _auth(token, null))
          as Map<String, dynamic>);

  /// 드라마 숨김 · 다시 보이기 → 바뀐 드라마.
  Future<AdminDrama> setDramaHidden(String token, String id, bool hidden) async => AdminDrama.fromJson(
      await _post('/admin/dramas/${Uri.encodeComponent(id)}/${hidden ? 'hide' : 'show'}', body: '{}', headers: _auth(token, null))
          as Map<String, dynamic>);

  /// AI 로 9개 언어 번역 → 번역해 저장한 언어 목록.
  /// 사용자 목록(이메일 검색). 지우기는 없고 정지 · 해제만(docs/api.md).
  Future<CursorPage<AdminUser>> adminUsers(String token, String q, String? cursor) async {
    final j = await _get('/admin/users', query: listQuery(q, cursor), headers: _auth(token, null)) as Map<String, dynamic>;
    return CursorPage([for (final u in j['items'] as List) AdminUser.fromJson(u as Map<String, dynamic>)], j['next_cursor'] as String?);
  }

  /// 자기 자신이면 서버가 400 cannot_suspend_self.
  Future<AdminUser> setUserSuspended(String token, String id, bool suspended) async => AdminUser.fromJson(
      await _post('/admin/users/${Uri.encodeComponent(id)}/${suspended ? 'suspend' : 'unsuspend'}', body: '{}', headers: _auth(token, null))
          as Map<String, dynamic>);

  /// AI 에게 바꿀 것 제안받기. 저장하지 않고 제안만(docs/api.md "AI 에게 시키기").
  Future<AiPlan> aiPlan(String token, String message, String lang) async => AiPlan.fromJson(
      await _post('/admin/ai/plan', body: jsonEncode({'message': message.trim(), 'lang': lang}), headers: _auth(token, null))
          as Map<String, dynamic>);

  Future<List<String>> aiTranslate(String token, String id) async {
    final j = await _post('/admin/ai/translate/${Uri.encodeComponent(id)}', body: '{}', headers: _auth(token, null))
        as Map<String, dynamic>;
    return [for (final l in j['langs'] as List) '$l'];
  }

  Map<String, String> _auth(String token, String? ownKey) =>
      {'Authorization': 'Bearer $token', if (ownKey != null) 'X-Gemini-Key': ownKey};

  /// 오류 응답의 `{"detail": "이름"}` 을 꺼냅니다. 422 처럼 detail 이 목록이면 null.
  static String? _detail(http.Response r) {
    try {
      final d = (jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>)['detail'];
      return d is String ? d : null;
    } catch (_) {
      return null;
    }
  }

  /// 422 의 `{"detail": {"errors": {칸: 코드}}}` 를 꺼냅니다.
  static Map<String, String>? _errors(http.Response r) {
    try {
      final d = (jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>)['detail'];
      final e = d is Map ? d['errors'] : null;
      return e is Map ? {for (final x in e.entries) '${x.key}': '${x.value}'} : null;
    } catch (_) {
      return null;
    }
  }

  Future<dynamic> _get(String path, {Map<String, String>? query, Map<String, String>? headers}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    final http.Response response;
    try {
      response = await _client.get(uri, headers: {'Accept': 'application/json', ...?headers}).timeout(const Duration(seconds: 20));
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('Can\'t reach the server. Please try again in a moment.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('The server answered ${response.statusCode}.', statusCode: response.statusCode, detail: _detail(response));
    }
    // 한국어 이름이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<dynamic> _post(String path, {required String body, Map<String, String>? headers}) =>
      _send('POST', path, body: body, headers: headers);

  /// 본문이 있는 요청(POST · PATCH). 관리자 수정이 PATCH 라 방법을 받습니다.
  Future<dynamic> _send(String method, String path, {required String body, Map<String, String>? headers}) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers.addAll({'Accept': 'application/json', 'Content-Type': 'application/json', ...?headers})
      ..body = body;
    final http.Response response;
    try {
      response = await _client.send(req).then(http.Response.fromStream).timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('Can\'t reach the server. Please try again in a moment.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('The server answered ${response.statusCode}.',
          statusCode: response.statusCode, detail: _detail(response), errors: _errors(response));
    }
    // 204(로그인 메일)처럼 내용이 없는 답
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  void close() => _client.close();
}