// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 주소·응답 모양은 docs/api.md 를 따릅니다(web/src/lib/api.ts 와 같은 세 주소).
// 제주 버스정보시스템 같은 바깥 서버는 부르지 않습니다 — 반드시 우리 서버(api)를 거칩니다.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/place.dart';

/// 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류.
/// message 는 개발용 영어이고, 화면 문구는 statusCode 로 고른 언어에서 고릅니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  const ApiException(this.message, {this.statusCode});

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
  Future<NearStop> nearestStop(double lat, double lng, {String lang = 'en'}) async => NearStop.fromJson(
      await _get('/stops/nearest', query: {'lat': lat.toStringAsFixed(5), 'lng': lng.toStringAsFixed(5), 'lang': lang})
          as Map<String, dynamic>);

  /// 정류장(길 양쪽 번호들)의 실시간 버스. 버스정보 서버가 안 되면 503 → ApiException.
  Future<Arrivals> arrivals(List<String> stationIds) async =>
      Arrivals.fromJson(await _get('/arrivals', query: {'stations': stationIds.join(',')}) as Map<String, dynamic>);

  /// 챗봇 대화. [message] 사용자 질문, [history] 이전 대화, [lang] 응답 언어.
  Future<String> chat(String message, List<ChatMessage> history, {String lang = 'en'}) async {
    final body = jsonEncode({
      'message': message,
      'history': [for (final m in history) m.toJson()],
      'lang': lang,
    });
    final json = await _post('/chat', body: body) as Map<String, dynamic>;
    return json['response'] as String;
  }

  Future<dynamic> _get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    final http.Response response;
    try {
      response = await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 20));
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('Can\'t reach the server. Please try again in a moment.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('The server answered ${response.statusCode}.', statusCode: response.statusCode);
    }
    // 한국어 이름이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<dynamic> _post(String path, {required String body}) async {
    final uri = Uri.parse('$baseUrl$path');
    final http.Response response;
    try {
      response = await _client
          .post(uri, headers: {'Accept': 'application/json', 'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('Can\'t reach the server. Please try again in a moment.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('The server answered ${response.statusCode}.', statusCode: response.statusCode);
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  void close() => _client.close();
}