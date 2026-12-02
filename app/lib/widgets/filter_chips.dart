import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/places_controller.dart';
import '../theme.dart';

String _label(PlaceFilter f) => switch (f) {
      PlaceFilter.all => 'All',
      PlaceFilter.jeju => Brand.areaLabel['jeju']!,
      PlaceFilter.seogwipo => Brand.areaLabel['seogwipo']!,
      PlaceFilter.drama => 'Drama spots',
    };

/// 여행지 필터 칩 4개. 지도 탭과 여행지 탭이 같은 필터를 씁니다.
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.value, required this.onChanged});
  final PlaceFilter value;
  final ValueChanged<PlaceFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Filter places',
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
              label: Text(_label(f)),
              selected: value == f,
              onSelected: (_) => onChanged(f),
            ),
        ],
      ),
    );
  }
}
