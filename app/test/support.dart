// 테스트에서 함께 쓰는 가짜 자료와 가짜 서버.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_without_a_car/api/api_client.dart';

/// docs/api.md 의 Place 모양.
Map<String, dynamic> placeJson({
  String id = 'jeongbang-falls',
  String nameEn = 'Jeongbang Falls',
  String nameKo = '정방폭포',
  String area = 'seogwipo',
  double lat = 33.2448,
  double lng = 126.5719,
  bool drama = false,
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
List<Map<String, dynamic>> threePlaces() => [
      placeJson(id: 'dongmun-market', nameEn: 'Dongmun Market', nameKo: '동문재래시장', area: 'jeju', lat: 33.5115, lng: 126.5262, drama: true),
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
  FakeServer({this.places, this.placesByLang = const {}, this.nearest, this.arrivals, this.status = const {}});
  List<Map<String, dynamic>>? places;
  Map<String, List<Map<String, dynamic>>> placesByLang; // ?lang= 별로 다른 여행지 글(번역)을 줄 때
  Map<String, dynamic>? nearest;
  Map<String, dynamic>? arrivals;
  Map<String, int> status; // path → 강제로 돌려줄 오류 번호
  final calls = <Uri>[];

  ApiClient client() => ApiClient(baseUrl: 'http://test', client: MockClient(_handle));

  Future<http.Response> _handle(http.Request req) async {
    calls.add(req.url);
    final forced = status[req.url.path];
    if (forced != null) return http.Response('{"detail":"no"}', forced);
    final body = switch (req.url.path) {
      '/places' => {'items': placesByLang[req.url.queryParameters['lang']] ?? places ?? threePlaces()},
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
