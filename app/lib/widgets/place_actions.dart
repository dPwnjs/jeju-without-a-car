import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n_scope.dart';
import '../screens/driver_screen.dart';

/// 여러 화면이 함께 쓰는 동작: 지도 앱 열기, 이름 복사, 택시 기사님 화면.
class PlaceActions {
  /// 네이버 지도 · 카카오맵 주소를 바깥 앱(없으면 브라우저)으로 엽니다.
  static Future<void> open(BuildContext context, Uri url) async {
    final messenger = ScaffoldMessenger.of(context);
    final tr = context.tr; // 기다린 뒤에는 context 를 쓰지 않습니다
    var ok = false;
    try {
      ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(tr.t('app.openFailed'))));
  }

  /// 한국어 이름 복사. 네이버 지도에서 영어로 안 나오는 곳을 한국어로 찾을 때 씁니다.
  static Future<void> copy(BuildContext context, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    final tr = context.tr;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(SnackBar(content: Text(tr.t('copy.done', {'text': text})), duration: const Duration(seconds: 2)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(tr.t('copy.failed'))));
    }
  }

  static void showDriver(BuildContext context, {required String ko, required String en}) {
    Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => DriverScreen(ko: ko, en: en)));
  }
}
