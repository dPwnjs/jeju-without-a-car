import 'package:flutter/widgets.dart';

import '../app_scope.dart';
import '../controllers/places_controller.dart';
import '../map_view.dart';

/// 여러 화면이 함께 쓰는 이동: 필터 바꾸기(지도도 그 범위로), 지도에서 한 곳 보여 주기.
class Nav {
  static void chooseFilter(BuildContext context, PlaceFilter f) {
    final scope = AppScope.of(context);
    scope.places.setFilter(f);
    scope.shell.focusMap(
      f == PlaceFilter.all
          ? const FocusAll()
          : FocusPlaces([for (final p in scope.places.places) if (matchesFilter(p, f)) p.id]),
    );
  }

  static void showOnMap(BuildContext context, String id) {
    final scope = AppScope.of(context);
    // 상세 화면에서 눌렀으면 탭 화면으로 돌아갑니다.
    Navigator.of(context).popUntil((r) => r.isFirst);
    scope.places.select(id);
    scope.shell.focusMap(FocusPlace(id), openMapTab: true);
  }
}
