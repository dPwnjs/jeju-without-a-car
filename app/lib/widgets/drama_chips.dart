import 'package:flutter/material.dart';

import '../controllers/places_controller.dart';
import '../i18n_scope.dart';
import '../theme.dart';

/// "드라마 촬영지"를 고르면 나오는 드라마 칩. 하나를 고르면 그 드라마의 촬영지만 보입니다(web page.tsx 의 드라마 칩).
class DramaChips extends StatelessWidget {
  const DramaChips({super.key, required this.places, required this.onPick});
  final PlacesController places;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final c = context.palette;
    final text = TextStyle(fontSize: 15, color: c.stone);
    final Widget body = switch (places.dramasStatus) {
      LoadStatus.error => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(tr.t('drama.loadFailed')),
            FilledButton(onPressed: places.loadDramas, child: Text(tr.t('state.tryAgain'))),
          ],
        ),
      LoadStatus.ok when places.dramas.isEmpty => Text(tr.t('drama.none'), style: text),
      LoadStatus.ok => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr.t(places.drama == null ? 'drama.choose' : 'drama.picked'), style: text),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in places.dramas)
                  ChoiceChip(
                    avatar: Icon(Icons.live_tv, size: 18, color: d.id == places.dramaId ? c.paper : c.sea),
                    // 드라마 제목은 서버 글이라 글자 방향을 글에 맞춤(아랍어 화면의 영어 제목 등)
                    label: Text('${d.title}  ${d.places}', textDirection: autoDirection(d.title)),
                    selected: d.id == places.dramaId,
                    selectedColor: c.sea,
                    labelStyle: TextStyle(color: d.id == places.dramaId ? c.paper : c.sea, fontWeight: FontWeight.w700),
                    side: BorderSide(color: c.sea, width: 2),
                    onSelected: (_) => onPick(d.id),
                  ),
              ],
            ),
          ],
        ),
      _ => Text(tr.t('state.loading'), style: text),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
      child: body,
    );
  }
}
