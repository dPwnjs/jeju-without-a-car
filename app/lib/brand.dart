/// 서비스 이름과 화면 문구를 한 곳에 모았습니다. (web/src/lib/brand.ts 와 같은 내용)
/// 쓰는 사람이 영어권 여행자라 화면 문구는 영어입니다.
class Brand {
  static const String name = 'Jeju Without a Car';
  static const List<String> heroKo = ['제주', '서귀포'];
  static const String description =
      'In Korea, Google Maps shows bus routes but not walking directions, so the last stretch from the bus stop is guesswork. Naver Map gives you both.';
  static const String credit =
      'A student project made with Hamkkegong for travelers visiting Jeju without a car. Pins are approximate, and bus details change, so check Naver Map before you go. Bus stop locations and English stop names: Jeju Special Self-Governing Province, via the Korean Public Data Portal (data.go.kr).';
  static const String dramaTitle = 'When Life Gives You Tangerines';
  static const Map<String, String> areaLabel = {'jeju': 'Jeju City area', 'seogwipo': 'Seogwipo area'};
}
