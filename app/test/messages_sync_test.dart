// 앱의 화면 문구(lib/messages.g.dart)가 원본인 웹 JSON 과 같은지, 앱 코드가 쓰는 문구 이름이 영어 사전에 다 있는지 봅니다.
// 문구 파일 자체의 검사(빠진 자리 · 복수형 꼴)는 웹 i18n.test.ts 가 합니다. 여기서는 "옮긴 것이 같은지"만 봅니다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/i18n.dart';

void main() {
  final web = Directory('../web/src/lib/messages');

  test('messages.g.dart 가 웹 messages/*.json 과 같음 (다르면 app 폴더에서 dart run tool/gen_messages.dart)', () {
    if (!web.existsSync()) {
      markTestSkipped('web 폴더 없음');
      return;
    }
    final fromWeb = {
      for (final f in web.listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
        f.uri.pathSegments.last.replaceAll('.json', ''): (jsonDecode(f.readAsStringSync()) as Map).cast<String, String>(),
    };
    expect(appMessages, fromWeb);
  });

  test('사전은 우리 언어만, 영어(기준)는 꼭 있음', () {
    expect(appMessages.keys.where((l) => !isLang(l)), isEmpty);
    expect(appMessages['en'], isNotEmpty);
  });

  test('앱 코드가 쓰는 문구 이름이 영어 사전에 모두 있음 (복수형은 이름_other)', () {
    final en = appMessages['en']!;
    // 'map.title' · 'setup.1.title' 처럼 점으로 이은 따옴표 글. import 하는 파일 이름(.dart)은 뺍니다.
    final key = RegExp(r"""['"]([a-zA-Z][a-zA-Z0-9]*(?:\.[a-zA-Z0-9_]+)+)['"]""");
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('.g.dart')) continue;
      for (final m in key.allMatches(f.readAsStringSync())) {
        if (!m[1]!.endsWith('.dart')) used.add(m[1]!);
      }
    }
    final missing = used.where((k) => !en.containsKey(k) && !en.containsKey('${k}_other')).toList()..sort();
    expect(missing, isEmpty);
    expect(used, containsAll(['map.title', 'setup.1.title', 'app.setup.3.body', 'places.count'])); // 정규식이 실제로 찾는지
  });
}
