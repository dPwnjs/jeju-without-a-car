import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../drama_filter.dart';
import '../geo.dart';
import '../models/place.dart';
import 'safe_notifier.dart';

export '../drama_filter.dart' show PlaceFilter, matchesFilter, dramaBadge;

enum LoadStatus { loading, error, ok }

/// 여행지 26곳을 고른 언어로 서버에서 불러오고, 필터 · 선택한 곳을 들고 있습니다. (web 의 usePlaces + page.tsx 의 상태)
/// 지도 탭과 여행지 탭이 같은 필터를 함께 써서 한 컨트롤러를 나눠 씁니다.
class PlacesController extends ChangeNotifier with SafeNotifier {
  PlacesController(this._api, {String Function()? lang}) : _lang = lang ?? (() => 'en');
  final ApiClient _api;
  final String Function() _lang;

  LoadStatus status = LoadStatus.loading;

  /// 오류일 때 서버의 HTTP 번호, 서버에 닿지 못했으면 0. 화면이 고른 언어로 문구를 고릅니다.
  int errorCode = 0;
  int _request = 0;

  /// 언어를 바꿨는데 못 받아서 앞 언어 목록을 보여 주는 중. 화면이 "다시 시도" 안내를 띄웁니다(web placesState 의 stale).
  bool stale = false;
  List<Place> places = const [];
  PlaceFilter filter = PlaceFilter.all;
  String? selectedId;

  /// 드라마 목록(web useDramas). "드라마 촬영지"를 처음 누를 때 받고, 그 뒤 언어를 바꾸면 다시 받습니다. null 이면 아직 안 받음.
  LoadStatus? dramasStatus;
  List<Drama> dramas = const [];
  String? _dramaId;
  int _dramaRequest = 0;

  /// 사용자가 고른 드라마(목록에 없어졌으면 null).
  Drama? get drama => pickedDrama(dramas, _dramaId);
  String? get dramaId => drama?.id;

  /// 필터에 맞는지(고른 드라마 포함).
  bool matches(Place p) => matchesFilter(p, filter, dramaId);

  /// 고른 드라마의 촬영지(바다색 핀). 드라마 필터가 아니거나 고르지 않았으면 비어 있음.
  Set<String> get dramaIds => filter == PlaceFilter.drama ? {for (final p in places) if (matches(p)) p.id} : const {};

  Place? get selected => _byId(selectedId);
  Place? _byId(String? id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// 처음 · 다시 시도 · 언어를 바꿨을 때 부릅니다.
  /// 이미 목록이 있으면(언어만 바꾼 것) 받는 동안 그대로 두고, 실패해도 있던 목록(앞 언어)을 두되 [stale] 로 알립니다(web 과 같음).
  Future<void> load() async {
    final request = ++_request; // 언어를 빨리 여러 번 바꾸면 늦게 온 옛 답은 버립니다
    final hadPlaces = status == LoadStatus.ok;
    if (!hadPlaces) {
      status = LoadStatus.loading;
      notifyListeners();
    }
    try {
      final list = await _api.places(lang: _lang());
      if (isDisposed || request != _request) return;
      places = list;
      status = LoadStatus.ok;
      stale = false;
      if (dramasStatus != null) loadDramas(); // 언어를 바꿨으면 드라마 제목도 그 언어로
    } on ApiException catch (e) {
      if (isDisposed || request != _request) return;
      if (hadPlaces) {
        // 말없이 앞 언어로 남으면 번역이 없는 줄 알아서, 목록은 두고 안내를 띄웁니다.
        stale = true;
      } else {
        errorCode = e.statusCode ?? 0;
        status = LoadStatus.error;
      }
    }
    notifyListeners();
  }

  Future<void> loadDramas() async {
    final request = ++_dramaRequest;
    if (dramasStatus != LoadStatus.ok) {
      dramasStatus = LoadStatus.loading; // 언어만 바꿀 때는 앞 언어 칩을 그대로 둠
      notifyListeners();
    }
    try {
      final list = await _api.dramas(lang: _lang());
      if (isDisposed || request != _dramaRequest) return;
      dramas = list;
      dramasStatus = LoadStatus.ok;
    } on ApiException {
      if (isDisposed || request != _dramaRequest) return;
      dramasStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  /// 필터에 맞는 곳. 내 위치를 알면 가까운 순.
  List<Place> shown(LatLng? me) {
    final list = places.where(matches).toList();
    return me == null ? list : sortByDistance(list, me);
  }

  void setFilter(PlaceFilter f) {
    filter = f;
    notifyListeners();
    if (f == PlaceFilter.drama && dramasStatus != LoadStatus.ok && dramasStatus != LoadStatus.loading) loadDramas();
  }

  void setDrama(String id) {
    _dramaId = id;
    notifyListeners();
  }

  void select(String? id) {
    selectedId = id;
    notifyListeners();
  }
}
