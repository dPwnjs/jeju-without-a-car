// 웹의 화면 문구(web/src/lib/messages/<lang>.json)를 앱에서 쓰는 lib/messages.g.dart 로 옮깁니다.
// 문구는 웹 JSON 한 곳에서만 고치고, 고친 뒤 app 폴더에서 이렇게 다시 만듭니다:
//   dart run tool/gen_messages.dart
// 앱이 JSON 을 직접 읽지 않고 Dart 상수로 두는 것은, 앱을 켤 때 파일을 기다리지 않고(동기) 바로 그리고
// 위젯 테스트에서도 따로 준비 없이 쓰려고입니다. 웹 JSON 과 같은지는 test/messages_sync_test.dart 가 봅니다.
import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('../web/src/lib/messages');
  final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final out = StringBuffer()
    ..writeln('// 만든 파일입니다. 직접 고치지 마세요.')
    ..writeln('// 원본: web/src/lib/messages/*.json → app 폴더에서 `dart run tool/gen_messages.dart`')
    ..writeln()
    ..writeln('const Map<String, Map<String, String>> generatedMessages = {');
  for (final f in files) {
    final lang = f.uri.pathSegments.last.replaceAll('.json', '');
    final data = (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>).cast<String, String>();
    out.writeln('  ${_lit(lang)}: {');
    for (final e in data.entries) {
      out.writeln('    ${_lit(e.key)}: ${_lit(e.value)},');
    }
    out.writeln('  },');
  }
  out.writeln('};');
  File('lib/messages.g.dart').writeAsStringSync(out.toString());
  stdout.writeln('lib/messages.g.dart: ${files.length}개 언어');
}

/// JSON 문자열 표기는 Dart 문자열로도 맞습니다. 다만 Dart 에서 `$` 는 값 끼워 넣기라 막아 둡니다.
String _lit(String s) => jsonEncode(s).replaceAll(r'$', r'\$');
