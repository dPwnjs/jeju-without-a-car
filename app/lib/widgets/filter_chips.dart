import 'package:flutter/material.dart';

import '../controllers/places_controller.dart';
import '../i18n_scope.dart';
import '../theme.dart';

/// 문구 이름. 드라마는 아이콘을 따로 그려서 📺 이 없는 앱 전용 문구를 씁니다.
String _label(PlaceFilter f) => switch (f) {
      PlaceFilter.all => 'filter.all',
      PlaceFilter.jeju => 'area.jeju',
      PlaceFilter.seogwipo => 'area.seogwipo',
      PlaceFilter.drama => 'app.filter.drama',
    };

/// 여행지 필터 칩 4개. 지도 탭과 여행지 탭이 같은 필터를 씁니다.
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.value, required this.onChanged});
  final PlaceFilter value;
  final ValueChanged<PlaceFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Semantics(
      label: tr.t('filter.label'),
      container: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final f in PlaceFilter.values)
            ChoiceChip(
              // 📺 이모지는 크롬 실행에서 글자와 겹쳐 그려져 아이콘으로 바꿨습니다.
              avatar: f == PlaceFilter.drama
                  ? Icon(Icons.live_tv, size: 18, color: value == f ? context.palette.mist : context.palette.basalt)
                  : null,
              label: Text(tr.t(_label(f))),
              selected: value == f,
              onSelected: (_) => onChanged(f),
            ),
        ],
      ),
    );
  }
}
