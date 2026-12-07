import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'controllers/admin_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/chat_controller.dart';
import 'controllers/language_controller.dart';
import 'controllers/location_controller.dart';
import 'controllers/places_controller.dart';
import 'map_surface.dart';
import 'map_view.dart';
import 'widgets/maplibre_surface.dart';

/// 탭 이동과 "지도에서 여기 보여 줘" 요청을 맡는 작은 컨트롤러.
class ShellController extends ChangeNotifier {
  int tab = 0;

  /// 지도가 마지막으로 받은 요청과 번호. 같은 요청을 두 번 보내도 번호가 달라 다시 움직입니다.
  FocusRequest focus = const FocusAll();
  int focusN = 0;

  void goTab(int index) {
    tab = index;
    notifyListeners();
  }

  /// "Show on map" 처럼 지도 탭으로 가서 지도가 보이게 스크롤해야 할 때 true. 지도 화면이 처리하고 끕니다.
  bool scrollToMap = false;

  void focusMap(FocusRequest req, {bool openMapTab = false}) {
    focus = req;
    focusN++;
    if (openMapTab) {
      tab = 0;
      scrollToMap = true;
    }
    notifyListeners();
  }
}

/// 화면 어디서든 api · 여행지 · 내 위치 · 탭 컨트롤러 · 챗봇 컨트롤러를 꺼내 쓰게 해 주는 통로.
/// (provider 같은 패키지 없이 Flutter 기본 InheritedWidget 만 씁니다.)
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.api,
    required this.places,
    required this.location,
    required this.shell,
    required this.language,
    required this.auth,
    required this.chat,
    required this.admin,
    this.mapSurface = maplibreSurface,
    required super.child,
  });

  final ApiClient api;
  final PlacesController places;
  final LocationController location;
  final ShellController shell;
  final LanguageController language;
  final AuthController auth;
  final ChatController chat;
  /// 로그인한 사람이 관리자인지(/admin/me). 챗봇 계정 줄의 「관리자」 링크를 보일지 정합니다.
  final AdminAccessController admin;
  /// 지도 엔진. 진짜는 MapLibre, 테스트는 가짜(폰의 지도 화면은 flutter test 에서 못 그림).
  final MapSurfaceBuilder mapSurface;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없어요.');
    return scope!;
  }

  // 안에 든 객체들은 바뀌지 않으므로 다시 그릴 필요가 없습니다(바뀌는 값은 각자 ListenableBuilder 로 봅니다).
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
