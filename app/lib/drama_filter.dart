// 여행지 필터(전체 · 제주시 · 서귀포 · 드라마). 드라마는 사용자가 고른 하나의 촬영지만 보여 줍니다:
// 모든 여행지에 "어느 드라마 촬영지"를 다 붙이면 관심 없는 정보가 쌓이므로, 고르기 전에는 드라마 표시를 하지 않습니다.
// web lib/dramaFilter.ts 와 같은 규칙입니다.
import 'models/place.dart';

/// 여행지 필터. web 의 Filter("all" | "jeju" | "seogwipo" | "drama") 와 같습니다.
enum PlaceFilter { all, jeju, seogwipo, drama }

/// 필터에 맞는지. 드라마 필터인데 아직 고르지 않았으면 아무 곳도 맞지 않음(먼저 고르게).
bool matchesFilter(Place p, PlaceFilter f, String? dramaId) => switch (f) {
      PlaceFilter.all => true,
      PlaceFilter.drama => dramaId != null && p.dramas.contains(dramaId),
      PlaceFilter.jeju => p.area == 'jeju',
      PlaceFilter.seogwipo => p.area == 'seogwipo',
    };

/// 이 여행지에 붙일 드라마 이름. 고른 드라마의 촬영지일 때만(아니면 null).
String? dramaBadge(Place p, PlaceFilter f, Drama? drama) =>
    f == PlaceFilter.drama && drama != null && p.dramas.contains(drama.id) ? drama.title : null;

/// 목록이 바뀌어(언어 바꿈 · 드라마 숨김) 고른 드라마가 없어졌으면 고르지 않은 상태로.
Drama? pickedDrama(List<Drama> dramas, String? dramaId) {
  for (final d in dramas) {
    if (d.id == dramaId) return d;
  }
  return null;
}
