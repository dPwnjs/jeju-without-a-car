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

/// 여행지 26곳을 서버에서 한 번 불러오고, 필터 · 선택한 곳을 들고 있습니다. (web 의 usePlaces + page.tsx 의 상태)
/// 지도 탭과 여행지 탭이 같은 필터를 함께 써서 한 컨트롤러를 나눠 씁니다.
class PlacesController extends ChangeNotifier with SafeNotifier {
  PlacesController(this._api);
  final ApiClient _api;

  LoadStatus status = LoadStatus.loading;
  String message = '';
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

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final list = await _api.places();
      if (isDisposed) return;
      places = list;
      status = LoadStatus.ok;
    } on ApiException catch (e) {
      if (isDisposed) return;
      message = e.message;
      status = LoadStatus.error;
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
