import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../format.dart';
import '../geo.dart';
import '../models/place.dart';
import 'safe_notifier.dart';

/// 위치를 못 받은 까닭. 화면 문구가 달라집니다.
enum LocationProblem { unsupported, blocked, failed }

class LocationError implements Exception {
  const LocationError(this.problem);
  final LocationProblem problem;
}

/// 폰의 위치를 한 번 받는 함수. 실제로는 device_location.dart(geolocator), 테스트에서는 가짜를 넣습니다.
/// 못 받으면 [LocationError] 를 던집니다.
typedef Locator = Future<LatLng> Function();

enum LocationStatus { idle, finding, unsupported, blocked, failed, found }

/// 폰의 위치를 한 번 받고, 제주 안이면 서버에 가장 가까운 정류장도 묻습니다. (web 의 useMyLocation)
class LocationController extends ChangeNotifier with SafeNotifier {
  LocationController(this._api, this._locator);
  final ApiClient _api;
  final Locator _locator;

  LocationStatus status = LocationStatus.idle;
  LatLng? me;
  bool onIsland = false;
  NearStop? stop;

  /// 바뀔 때마다 1씩 올라갑니다. 지도가 "새 위치를 받았으니 그리로 옮기자"를 알아채는 데 씁니다.
  int revision = 0;

  Future<void> locate() async {
    status = LocationStatus.finding;
    notifyListeners();
    try {
      final here = await _locator();
      final island = onJeju(here);
      NearStop? near;
      if (island) {
        try {
          near = await _api.nearestStop(here.lat, here.lng);
        } on ApiException {
          near = null; // 정류장을 못 받아도 위치는 보여 줍니다
        }
      }
      if (isDisposed) return;
      me = here;
      onIsland = island;
      stop = near;
      status = LocationStatus.found;
    } on LocationError catch (e) {
      if (isDisposed) return;
      status = switch (e.problem) {
        LocationProblem.unsupported => LocationStatus.unsupported,
        LocationProblem.blocked => LocationStatus.blocked,
        LocationProblem.failed => LocationStatus.failed,
      };
    } catch (_) {
      if (isDisposed) return;
      status = LocationStatus.failed;
    }
    revision++;
    notifyListeners();
  }
}

/// "Show my location" 아래에 보여 줄 문구. 화면 없이 테스트하려고 순수 함수로 뺐습니다. (web page.tsx 의 statusText)
String locationStatusText(LocationController loc, List<Place> places) {
  switch (loc.status) {
    case LocationStatus.idle:
      return '';
    case LocationStatus.finding:
      return 'Finding you…';
    case LocationStatus.unsupported:
      return 'This device can’t share your location.';
    case LocationStatus.blocked:
      return 'Location is blocked. Allow location for this app in your phone settings, then tap the button again.';
    case LocationStatus.failed:
      return 'Couldn’t get your location. Check that location services are on, then try again.';
    case LocationStatus.found:
      final me = loc.me!;
      if (!loc.onIsland) {
        return 'You’re about ${km(me, const LatLng(33.38, 126.55)).round()} km from Jeju. '
            'Your dot appears once you’re on the island. The list is now sorted by distance.';
      }
      final nearest = places.isEmpty ? null : sortByDistance(places, me).first;
      return [
        'Found you.',
        if (loc.stop != null) 'Nearest bus stop: ${bilingual(loc.stop!.nameEn, loc.stop!.nameKo)}, ${fmtM(loc.stop!.distanceM)} away.',
        if (nearest != null) 'Closest place: ${nearest.nameEn}, ${fmtKm(km(me, nearest))}.',
      ].join(' ');
  }
}
