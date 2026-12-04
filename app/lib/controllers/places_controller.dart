import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../geo.dart';
import '../models/place.dart';
import 'safe_notifier.dart';

/// 여행지 필터. web 의 Filter("all" | "jeju" | "seogwipo" | "drama") 와 같습니다.
enum PlaceFilter { all, jeju, seogwipo, drama }

bool matchesFilter(Place p, PlaceFilter f) => switch (f) {
      PlaceFilter.all => true,
      PlaceFilter.drama => p.drama,
      PlaceFilter.jeju => p.area == 'jeju',
      PlaceFilter.seogwipo => p.area == 'seogwipo',
    };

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

  /// 필터에 맞는 곳. 내 위치를 알면 가까운 순.
  List<Place> shown(LatLng? me) {
    final list = places.where((p) => matchesFilter(p, filter)).toList();
    return me == null ? list : sortByDistance(list, me);
  }

  void setFilter(PlaceFilter f) {
    filter = f;
    notifyListeners();
  }

  void select(String? id) {
    selectedId = id;
    notifyListeners();
  }
}
