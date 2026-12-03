import 'package:flutter/foundation.dart';

import '../i18n.dart';
import 'safe_notifier.dart';

/// 고른 언어를 읽고 쓰는 곳. 실제 폰은 language_store.dart(shared_preferences),
/// 테스트는 가짜를 넣습니다(위치의 Locator 와 같은 방식).
class LanguageStore {
  const LanguageStore({required this.read, required this.write});
  final Future<String?> Function() read;
  final Future<void> Function(String lang) write;

  /// 앱을 끄면 잊는 저장소. 테스트와, 폰 저장소를 넘기지 않았을 때 씁니다.
  factory LanguageStore.memory([String? initial]) {
    var value = initial;
    return LanguageStore(read: () async => value, write: (lang) async => value = lang);
  }
}

/// 지금 언어. 처음에는 폰 언어로 바로 정하고(화면이 영어로 깜빡이지 않게), 저장해 둔 것이 있으면 이어서 바꿉니다.
class LanguageController extends ChangeNotifier with SafeNotifier {
  LanguageController(this._store, List<String> deviceLangs)
      : _deviceLangs = deviceLangs,
        lang = pickLang(null, deviceLangs);

  final LanguageStore _store;
  final List<String> _deviceLangs;
  String lang;
  bool _chosen = false;

  Future<void> load() async {
    String? saved;
    try {
      saved = await _store.read();
    } catch (_) {
      saved = null; // 저장소를 못 읽어도 폰 언어로 씁니다
    }
    // 읽는 사이 사람이 이미 골랐으면 그것을 지킵니다.
    if (_chosen) return;
    lang = pickLang(saved, _deviceLangs);
    notifyListeners();
  }

  Future<void> choose(String next) async {
    if (!isLang(next)) return;
    _chosen = true;
    lang = next;
    notifyListeners();
    try {
      await _store.write(next);
    } catch (_) {
      // 저장 못 해도 이번 실행 동안은 고른 언어를 씁니다
    }
  }
}
