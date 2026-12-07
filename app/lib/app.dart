import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'app_scope.dart';
import 'brand.dart';
import 'controllers/admin_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/chat_controller.dart';
import 'controllers/language_controller.dart';
import 'controllers/location_controller.dart';
import 'controllers/places_controller.dart';
import 'i18n.dart';
import 'i18n_scope.dart';
import 'map_surface.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'widgets/maplibre_surface.dart';

/// 앱의 뿌리. api · 위치 함수 · 언어 저장소를 밖에서 받으므로 테스트에서 가짜를 넣을 수 있습니다.
class JejuApp extends StatefulWidget {
  const JejuApp({super.key, required this.api, required this.locator, this.languageStore, this.secretStore, this.deviceLangs, this.messages, this.mapSurface});
  final ApiClient api;
  final Locator locator;

  /// 없으면 앱을 끄면 잊는 저장소(테스트용). 실제 폰은 main.dart 에서 shared_preferences 저장소를 넘깁니다.
  final LanguageStore? languageStore;

  /// 챗봇 로그인 토큰 · 본인 키 저장소. 없으면 앱을 끄면 잊음(테스트용). 실제 폰은 보안 저장소.
  final SecretStore? secretStore;

  /// 폰이 바라는 언어들(`ko-KR` …). 없으면 폰 설정에서 읽습니다.
  final List<String>? deviceLangs;

  /// 화면 문구 사전. 없으면 웹과 같은 messages.g.dart(테스트에서 가짜 번역을 넣을 때 씀).
  final Map<String, Messages>? messages;

  /// 지도 엔진(없으면 MapLibre). 테스트에서 가짜로 바꿉니다.
  final MapSurfaceBuilder? mapSurface;

  @override
  State<JejuApp> createState() => _JejuAppState();
}

class _JejuAppState extends State<JejuApp> {
  late final ShellController _shell = ShellController();
  late final LanguageController _language = LanguageController(
    widget.languageStore ?? LanguageStore.memory(),
    widget.deviceLangs ?? WidgetsBinding.instance.platformDispatcher.locales.map((l) => l.toLanguageTag()).toList(),
  )..load();
  // 여행지 · 가까운 정류장은 서버에서 고른 언어로 받습니다(?lang=).
  late final PlacesController _places = PlacesController(widget.api, lang: () => _language.lang)..load();
  late final LocationController _location = LocationController(widget.api, widget.locator, lang: () => _language.lang);
  // 챗봇: 로그인 · 본인 키(기기에 저장)와 대화. 언어는 질문할 때의 언어로 답하게 함수로 넘깁니다.
  late final AuthController _auth = AuthController(widget.api, widget.secretStore ?? SecretStore.memory())..load();
  late final ChatController _chat = ChatController(api: widget.api, lang: () => _language.lang, auth: _auth);
  late final AdminAccessController _admin = AdminAccessController(widget.api, _auth);
  late Translator _tr = Translator(_language.lang, widget.messages ?? appMessages);

  @override
  void initState() {
    super.initState();
    _language.addListener(_onLanguage);
  }

  /// 언어가 바뀌면 여행지를 그 언어로 다시 받습니다. 받는 동안은 있던 목록을 그대로 둡니다.
  void _onLanguage() {
    if (_tr.lang == _language.lang) return;
    _tr = Translator(_language.lang, widget.messages ?? appMessages);
    _places.load();
  }

  @override
  void dispose() {
    _language.removeListener(_onLanguage);
    _language.dispose();
    _places.dispose();
    _location.dispose();
    _shell.dispose();
    _chat.dispose();
    _admin.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      api: widget.api,
      places: _places,
      location: _location,
      shell: _shell,
      language: _language,
      auth: _auth,
      chat: _chat,
      admin: _admin,
      mapSurface: widget.mapSurface ?? maplibreSurface,
      child: ListenableBuilder(
        listenable: _language,
        builder: (context, _) => MaterialApp(
          title: Brand.name,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          // 글자 언어(같은 한자도 일본어 · 중국어 모양이 다름)와 쓰는 방향(아랍어는 오른쪽→왼쪽)을 고른 언어로.
          locale: localeOf(_language.lang),
          supportedLocales: appLocales,
          localizationsDelegates: appLocalizationsDelegates,
          // 상태 표시줄 글자색을 페이지 바탕(밝음 · 어두움)에 맞춥니다. 택시 화면처럼 바탕이 다른 화면은 각자 다시 정합니다.
          builder: (context, child) => I18nScope(
            tr: _tr,
            child: AnnotatedRegion<SystemUiOverlayStyle>(value: statusBarFor(context.palette.mist), child: child!),
          ),
          home: const HomeShell(),
        ),
      ),
    );
  }
}
