import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/place.dart';
import 'safe_notifier.dart';

enum ArrivalsStatus { idle, loading, error, ok }

/// 정류장(길 양쪽 번호들)의 실시간 버스. load() 를 부를 때마다 새로 받습니다. (web 의 useArrivals)
class ArrivalsController extends ChangeNotifier with SafeNotifier {
  ArrivalsController(this._api, this.stationIds, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final ApiClient _api;
  final List<String> stationIds;
  final DateTime Function() _now;

  ArrivalsStatus status = ArrivalsStatus.idle;
  Arrivals? data;
  DateTime? at; // 받아 온 시각 ("Updated 14:05")

  Future<void> load() async {
    status = ArrivalsStatus.loading;
    notifyListeners();
    try {
      final result = await _api.arrivals(stationIds);
      if (isDisposed) return;
      data = result;
      at = _now();
      status = ArrivalsStatus.ok;
    } on ApiException {
      if (isDisposed) return;
      status = ArrivalsStatus.error;
    }
    notifyListeners();
  }
}
