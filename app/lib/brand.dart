/// 서비스 이름. (web/src/lib/brand.ts 와 같은 내용)
/// 화면 문구(소개 · 출처 · 지역 이름 · 드라마 제목 등)는 언어마다 달라서 web/src/lib/messages/`<lang>`.json → messages.g.dart 에 있습니다.
class Brand {
  static const String name = 'Jeju Without a Car';
  static const List<String> heroKo = ['제주', '서귀포'];
}
