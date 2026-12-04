import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../i18n_scope.dart';
import '../theme.dart';
import '../widgets/language_bar.dart';
import '../widgets/state_views.dart';
import 'chat_screen.dart';
import 'map_screen.dart';
import 'places_screen.dart';
import 'setup_screen.dart';

/// 탭 4개를 담는 틀. 좁은 화면은 하단 탭, 넓은 화면(웹 · 태블릿)은 왼쪽 메뉴.
/// web 은 한 페이지에 지도 · 여행지 · 네이버 지도 안내를 세로로 쌓았고, 앱은 그 네 구역을 탭으로 나눴습니다.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  // label 은 문구 이름입니다(고른 언어로 바꿔 씀).
  static const _tabs = [
    (icon: Icons.map_outlined, selected: Icons.map, label: 'map.title'),
    (icon: Icons.place_outlined, selected: Icons.place, label: 'places.title'),
    (icon: Icons.directions_bus_outlined, selected: Icons.directions_bus, label: 'app.tab.naver'),
    (icon: Icons.chat_outlined, selected: Icons.chat, label: 'chat.title'),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    return ListenableBuilder(
      listenable: shell,
      builder: (context, _) {
        // IndexedStack: 탭을 바꿔도 각 화면이 상태(스크롤 위치, 지도 확대)를 유지합니다.
        final tabs = IndexedStack(index: shell.tab, children: const [MapScreen(), PlacesScreen(), SetupScreen(), ChatScreen()]);
        // 언어를 바꿨는데 여행지를 못 받았으면 어느 탭에서든 언어 칸 바로 아래에 "다시 시도" 안내를 띄웁니다.
        final places = AppScope.of(context).places;
        final body = Column(children: [
          ListenableBuilder(
            listenable: places,
            builder: (context, _) => places.stale ? StaleBanner(onRetry: places.load) : const SizedBox.shrink(),
          ),
          Expanded(child: tabs),
        ]);
        final wide = MediaQuery.sizeOf(context).width >= 768;
        if (wide) {
          final c = context.palette;
          return Scaffold(
            // 언어 칸은 어느 탭에서든 맨 위에 둡니다(web 은 페이지 맨 위).
            appBar: const LanguageBar(),
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: shell.tab,
                  onDestinationSelected: shell.goTab,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: c.paper,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('${Brand.heroKo[0]}\n${Brand.heroKo[1]}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: c.tangerine)),
                  ),
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: Text(context.tr.t(t.label))),
                  ],
                ),
                VerticalDivider(width: 1, color: c.line),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: const LanguageBar(),
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.tab,
            onDestinationSelected: shell.goTab,
            destinations: [
              for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: context.tr.t(t.label)),
            ],
          ),
        );
      },
    );
  }
}
