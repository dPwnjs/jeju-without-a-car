import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../controllers/places_controller.dart';
import '../format.dart';
import '../geo.dart';
import '../i18n_scope.dart';
import '../theme.dart';
import '../widgets/drama_chips.dart';
import '../widgets/filter_chips.dart';
import '../widgets/place_card.dart';
import '../widgets/state_views.dart';
import 'navigation.dart';

/// 여행지 목록 탭. 필터 · 내 위치를 알면 가까운 순. (web page.tsx 의 Places 구역)
class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final places = scope.places;
    final location = scope.location;
    return SafeArea(
      child: CenteredBody(
        child: ListenableBuilder(
          listenable: Listenable.merge([places, location]),
          builder: (context, _) {
            final tr = context.tr;
            if (places.status == LoadStatus.loading) return LoadingView(message: tr.t('state.loadingPlaces'));
            if (places.status == LoadStatus.error) return ErrorView(message: loadErrorText(places.errorCode, tr), onRetry: places.load);
            final me = location.me;
            final shown = places.shown(me);
            final count = tr.tn(me != null ? 'places.countNearest' : 'places.count', shown.length);
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              // 머리(제목 · 안내 · 필터) 1칸 + 카드들, 카드가 없으면 "없음" 1칸
              itemCount: 1 + (shown.isEmpty ? 1 : shown.length),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(tr.t('places.title'), trailing: count),
                        const SizedBox(height: 6),
                        Text(
                          tr.t('places.help'),
                          style: TextStyle(fontSize: 16, color: context.palette.stone),
                        ),
                        const SizedBox(height: 14),
                        FilterChips(value: places.filter, onChanged: (f) => Nav.chooseFilter(context, f)),
                        if (places.filter == PlaceFilter.drama) ...[
                          const SizedBox(height: 12),
                          DramaChips(places: places, onPick: (id) => Nav.chooseDrama(context, id)),
                        ],
                      ],
                    ),
                  );
                }
                if (shown.isEmpty) return EmptyView(message: tr.t('app.places.empty'));
                final p = shown[i - 1];
                return PlaceCard(
                  key: ValueKey(p.id),
                  place: p,
                  distanceKm: me == null ? null : km(me, p),
                  dramaTitle: dramaBadge(p, places.filter, places.drama),
                  onShowOnMap: () => Nav.showOnMap(context, p.id),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
