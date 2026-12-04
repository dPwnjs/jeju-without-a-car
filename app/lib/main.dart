import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'app.dart';
import 'device_location.dart';
import 'language_store.dart';
import 'secret_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 글꼴을 먼저 다 불러온 뒤 화면을 그립니다.
  // 글꼴이 늦게 오면 첫 화면의 칩·버튼 너비가 잘못 계산되어 글자가 잘립니다(웹 실행에서 발생).
  await _loadFonts();

  runApp(JejuApp(api: ApiClient(), locator: deviceLocation, languageStore: deviceLanguageStore, secretStore: deviceSecretStore));
}

Future<void> _loadFonts() async {
  final loader = FontLoader('Pretendard')
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))
    ..addFont(rootBundle.load('assets/fonts/Pretendard-Bold.otf'));
  await loader.load();
}
