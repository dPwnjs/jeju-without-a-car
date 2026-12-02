import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'app_scope.dart';
import 'brand.dart';
import 'controllers/location_controller.dart';
import 'controllers/places_controller.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

/// 앱의 뿌리. api 와 위치 함수를 밖에서 받으므로 테스트에서 가짜를 넣을 수 있습니다.
class JejuApp extends StatefulWidget {
  const JejuApp({super.key, required this.api, required this.locator});
  final ApiClient api;
  final Locator locator;

  @override
  State<JejuApp> createState() => _JejuAppState();
}

class _JejuAppState extends State<JejuApp> {
  late final ShellController _shell = ShellController();
  late final PlacesController _places = PlacesController(widget.api)..load();
  late final LocationController _location = LocationController(widget.api, widget.locator);

  @override
  void dispose() {
    _places.dispose();
    _location.dispose();
    _shell.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      api: widget.api,
      places: _places,
      location: _location,
      shell: _shell,
      child: MaterialApp(
        title: Brand.name,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        // 상태 표시줄 글자색을 페이지 바탕(밝음 · 어두움)에 맞춥니다. 택시 화면처럼 바탕이 다른 화면은 각자 다시 정합니다.
        builder: (context, child) =>
            AnnotatedRegion<SystemUiOverlayStyle>(value: statusBarFor(context.palette.mist), child: child!),
        home: const HomeShell(),
      ),
    );
  }
}
