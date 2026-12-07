// 서버가 주는 자료의 모양. api/schemas.py · web/src/lib/types.ts 와 같게 유지합니다. (docs/api.md)

/// 위도·경도가 있는 것. 거리 계산(geo.dart)이 이 모양만 봅니다.
class LatLng {
  final double lat, lng;
  const LatLng(this.lat, this.lng);
}

double _d(Object? v) => (v as num).toDouble();

class StopInfo extends LatLng {
  final List<String> ids;
  final String nameKo, nameEn, say;
  final int? walkM; // 배를 타야 하는 우도처럼 걸어서 못 가면 null, 대신 note 에 안내
  final String? note;

  const StopInfo({
    required this.ids,
    required this.nameKo,
    required this.nameEn,
    required this.say,
    required double lat,
    required double lng,
    this.walkM,
    this.note,
  }) : super(lat, lng);

  factory StopInfo.fromJson(Map<String, dynamic> j) => StopInfo(
        ids: [for (final id in j['ids'] as List) '$id'],
        nameKo: j['name_ko'] as String,
        nameEn: (j['name_en'] ?? '') as String,
        say: (j['say'] ?? '') as String,
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        walkM: (j['walk_m'] as num?)?.round(),
        note: j['note'] as String?,
      );
}

/// 여행지 사진 1장(docs/api.md Place.photo). 파일은 원래 사이트에 있고 주소만 받음.
/// [credit] 출처 · [license] 쓸 수 있는 근거(화면에 함께 보여 줌).
class Photo {
  final String url, credit, license;
  const Photo({required this.url, required this.credit, required this.license});

  /// 모양이 틀리면 null(사진 자리를 안 그림) — 사진 때문에 목록 전체가 깨지지 않게.
  static Photo? fromJson(Object? j) {
    if (j is! Map || j['url'] is! String) return null;
    return Photo(url: j['url'] as String, credit: '${j['credit'] ?? ''}', license: '${j['license'] ?? ''}');
  }
}

class Place extends LatLng {
  final String id, nameEn, nameKo, say, area, district, story;
  final bool drama; // 옛 칸. 새 화면은 dramas 를 씀
  /// 이 여행지가 촬영지인 드라마 id 들. 드라마 여러 개 이전 서버에는 없어서 빈 목록.
  final List<String> dramas;
  final Photo? photo; // 사진 기능 이전 서버 · 사진 없는 곳은 null
  final StopInfo stop;

  const Place({
    required this.id,
    required this.nameEn,
    required this.nameKo,
    required this.say,
    required this.area,
    required this.district,
    required double lat,
    required double lng,
    required this.drama,
    this.dramas = const [],
    required this.story,
    this.photo,
    required this.stop,
  }) : super(lat, lng);

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        id: j['id'] as String,
        nameEn: j['name_en'] as String,
        nameKo: j['name_ko'] as String,
        say: (j['say'] ?? '') as String,
        area: j['area'] as String,
        district: (j['district'] ?? '') as String,
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        drama: j['drama'] == true,
        dramas: [for (final d in (j['dramas'] as List?) ?? const []) d as String],
        story: (j['story'] ?? '') as String,
        photo: Photo.fromJson(j['photo']),
        stop: StopInfo.fromJson(j['stop'] as Map<String, dynamic>),
      );
}

/// 관리자 목록의 여행지(docs/api.md "관리자 주소", web types.ts AdminSpot): Place + 숨김 여부.
/// 관리자 주소는 번역을 덮지 않은 영어 원문 그대로 옵니다.
class AdminSpot {
  const AdminSpot({required this.place, required this.hidden});
  final Place place;
  final bool hidden;
  String get id => place.id;

  factory AdminSpot.fromJson(Map<String, dynamic> j) => AdminSpot(place: Place.fromJson(j), hidden: j['hidden'] == true);
}

/// 관리자 드라마(web types.ts AdminDrama): 숨긴 것까지, 이름은 영어 · 한국어 원문.
class AdminDrama {
  const AdminDrama({required this.id, required this.titleEn, required this.titleKo, required this.hidden, required this.places});
  final String id, titleEn, titleKo;
  final bool hidden;
  final int places; // 연결된 여행지 수(숨긴 여행지 포함)

  factory AdminDrama.fromJson(Map<String, dynamic> j) => AdminDrama(
        id: j['id'] as String,
        titleEn: (j['title_en'] ?? '') as String,
        titleKo: (j['title_ko'] ?? '') as String,
        hidden: j['hidden'] == true,
        places: (j['places'] as num?)?.toInt() ?? 0,
      );
}

/// 관리자 사용자 목록 한 줄(web types.ts AdminUser). 날짜는 ISO 글자 그대로 받아 화면에서 고른 언어로 씁니다.
class AdminUser {
  const AdminUser({required this.id, required this.email, required this.createdAt, required this.lastSignInAt, required this.suspended});
  final String id, email;
  final DateTime createdAt;
  final DateTime? lastSignInAt; // 한 번도 로그인 안 했으면 null
  final bool suspended;

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: j['id'] as String,
        email: (j['email'] ?? '') as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        lastSignInAt: j['last_sign_in_at'] == null ? null : DateTime.parse(j['last_sign_in_at'] as String),
        suspended: j['suspended'] == true,
      );
}

/// AI 제안 하나(POST /admin/ai/plan, web types.ts AiChange). [fields] · [before] 는 서버 칸 이름 그대로의 여행지 입력 값.
class AiChange {
  const AiChange({required this.action, required this.id, required this.fields, required this.before, required this.reason, required this.errors});
  final String action; // add · update · hide · show
  final String id;
  final Map<String, Object?> fields, before;
  final String reason;
  final Map<String, String> errors; // 칸 이름 → 오류 코드(서버가 미리 검사)

  factory AiChange.fromJson(Map<String, dynamic> j) => AiChange(
        action: j['action'] as String,
        id: (j['id'] ?? '') as String,
        fields: Map<String, Object?>.from((j['fields'] ?? const {}) as Map),
        before: Map<String, Object?>.from((j['before'] ?? const {}) as Map),
        reason: (j['reason'] ?? '') as String,
        errors: {for (final e in ((j['errors'] ?? const {}) as Map).entries) '${e.key}': '${e.value}'},
      );
}

class AiPlan {
  const AiPlan(this.summary, this.changes);
  final String summary;
  final List<AiChange> changes;

  factory AiPlan.fromJson(Map<String, dynamic> j) =>
      AiPlan((j['summary'] ?? '') as String, [for (final c in (j['changes'] ?? const []) as List) AiChange.fromJson(c as Map<String, dynamic>)]);
}

/// 커서 목록 한 번 분. [nextCursor] 를 다음 요청에 그대로 보내고, null 이면 끝.
class CursorPage<T> {
  const CursorPage(this.items, this.nextCursor);
  final List<T> items;
  final String? nextCursor;
}

/// 촬영지가 있는 드라마(GET /dramas). [title] 은 고른 언어.
class Drama {
  final String id, title, titleKo;
  final int places;
  const Drama({required this.id, required this.title, required this.titleKo, required this.places});

  factory Drama.fromJson(Map<String, dynamic> j) => Drama(
        id: j['id'] as String,
        title: j['title'] as String,
        titleKo: (j['title_ko'] ?? '') as String,
        places: (j['places'] as num?)?.round() ?? 0,
      );
}

class NearStop extends LatLng {
  final List<String> ids;
  final String nameKo, nameEn;
  final int distanceM;

  const NearStop({
    required this.ids,
    required this.nameKo,
    required this.nameEn,
    required double lat,
    required double lng,
    required this.distanceM,
  }) : super(lat, lng);

  factory NearStop.fromJson(Map<String, dynamic> j) => NearStop(
        ids: [for (final id in j['ids'] as List) '$id'],
        nameKo: j['name_ko'] as String,
        nameEn: (j['name_en'] ?? '') as String,
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        distanceM: (j['distance_m'] as num).round(),
      );
}

class Bus {
  final String? route;
  final int? minutes; // 모르면 null → "On its way"
  final int? stopsAway;
  final String? towardKo, towardEn;
  final bool lowFloor;

  const Bus({this.route, this.minutes, this.stopsAway, this.towardKo, this.towardEn, this.lowFloor = false});

  factory Bus.fromJson(Map<String, dynamic> j) => Bus(
        route: j['route'] as String?,
        minutes: (j['minutes'] as num?)?.round(),
        stopsAway: (j['stops_away'] as num?)?.round(),
        towardKo: j['toward_ko'] as String?,
        towardEn: j['toward_en'] as String?,
        lowFloor: j['low_floor'] == true,
      );
}

class Arrivals {
  final List<String> stations;
  final String updated;
  final List<Bus> buses;

  const Arrivals({required this.stations, required this.updated, required this.buses});

  factory Arrivals.fromJson(Map<String, dynamic> j) => Arrivals(
        stations: [for (final s in j['stations'] as List) '$s'],
        updated: (j['updated'] ?? '') as String,
        buses: [for (final b in j['buses'] as List) Bus.fromJson(b as Map<String, dynamic>)],
      );
}

/// 챗봇 메시지
class ChatMessage {
  final String role; // 'user' 또는 'model'
  final String content;

  const ChatMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

/// 챗봇 답(docs/api.md 챗봇). freeLeft: 남은 무료 질문 수, 본인 키로 물었으면 null.
class ChatReply {
  const ChatReply({required this.response, this.freeLeft});
  final String response;
  final int? freeLeft;
}
