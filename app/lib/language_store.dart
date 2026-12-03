// 고른 언어를 폰에 기억하는 곳. 바깥 패키지(shared_preferences)는 여기서만 부릅니다.
// 컨트롤러는 LanguageStore 만 받으므로 테스트에서는 이 파일 대신 가짜를 넣습니다.
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/language_controller.dart';
import 'i18n.dart';

final LanguageStore deviceLanguageStore = LanguageStore(
  read: () async => (await SharedPreferences.getInstance()).getString(langStorageKey),
  write: (lang) async {
    await (await SharedPreferences.getInstance()).setString(langStorageKey, lang);
  },
);
