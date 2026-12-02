import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/location_controller.dart';
import '../controllers/places_controller.dart';
import '../format.dart';
import '../geo.dart';
import '../links.dart';
import '../map_view.dart';
import '../models/place.dart';
import '../theme.dart';
import '../widgets/filter_chips.dart';
import '../widgets/jeju_map.dart';
import '../widgets/live_buses.dart';
import '../widgets/place_actions.dart';
import '../widgets/state_views.dart';
import 'navigation.dart';
import 'place_detail_screen.dart';

/// 첫 탭: 소개 · 지도 · 내 위치 · 고른 곳 요약. (web page.tsx 의 header + Map 구역)
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapKey = GlobalKey();
  late final AppScope _scope = AppScope.of(context);
  int _seenLocation = 0;
  bool _listening = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listening) return;
    _listening = true;
    _scope.shell.addListener(_onShell);
    _scope.location.addListener(_onLocation);
  }

  @override
  void dispose() {
    _scope.shell.removeListener(_onShell);
    _scope.location.removeListener(_onLocation);
    super.dispose();
  }

  /// "Show on map" 으로 왔으면 지도가 화면에 보이게 스크롤합니다.
  void _onShell() {
    if (!_scope.shell.scrollToMap) return;
    _scope.shell.scrollToMap = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _mapKey.currentContext;
      if (ctx != null && ctx.mounted) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.1);
    });
  }

  /// 위치를 새로 받으면 지도를 내 위치로 옮깁니다(제주 안일 때만).
  void _onLocation() {
    final loc = _scope.location;
    if (loc.revision == _seenLocation) return;
    _seenLocation = loc.revision;
    if (loc.status == LocationStatus.found && loc.onIsland) _scope.shell.focusMap(FocusPoint(project(loc.me!)));
  }

  @override
  Widget build(BuildContext context) {
    final places = _scope.places;
    final location = _scope.location;
    final shell = _scope.shell;
    return SafeArea(
      child: CenteredBody(
        child: ListenableBuilder(
          listenable: Listenable.merge([places, location, shell]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              _Hero(count: places.places.length),
              if (places.status == LoadStatus.loading) const LoadingView(message: 'Loading places…'),
              if (places.status == LoadStatus.error) ErrorView(message: places.message, onRetry: places.load),
              if (places.status == LoadStatus.ok) ..._mapSection(context, places, location, shell),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _mapSection(BuildContext context, PlacesController places, LocationController loc, ShellController shell) {
    final c = context.palette;
    final me = loc.me;
    final shownIds = {for (final p in places.places) if (matchesFilter(p, places.filter)) p.id};
    final selected = places.selected;
    final status = locationStatusText(loc, places.places);
    return [
      const SizedBox(height: 28),
      const SectionTitle('Map'),
      const SizedBox(height: 6),
      Text('Tap a pin to see the place. Drag to move, pinch or use + and − to zoom.', style: TextStyle(color: c.stone, fontSize: 16)),
      const SizedBox(height: 14),
      FilterChips(value: places.filter, onChanged: (f) => Nav.chooseFilter(context, f)),
      const SizedBox(height: 14),
      JejuMap(
        key: _mapKey,
        places: places.places,
        shownIds: shownIds,
        selectedId: places.selectedId,
        onSelect: places.select,
        me: loc.status == LocationStatus.found && loc.onIsland ? me : null,
        myStop: loc.status == LocationStatus.found ? loc.stop : null,
        focus: shell.focus,
        focusN: shell.focusN,
      ),
      const SizedBox(height: 10),
      const _Legend(),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: loc.status == LocationStatus.finding ? null : loc.locate,
          icon: const Icon(Icons.my_location, size: 18),
          label: const Text('Show my location'),
        ),
      ),
      if (status.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(liveRegion: true, child: Text(status, style: TextStyle(fontSize: 15, color: c.stone))),
        ),
      if (loc.status == LocationStatus.found && loc.stop != null)
        LiveBuses(
          key: ValueKey(loc.stop!.ids.join(',')),
          stationIds: loc.stop!.ids,
          title: 'Live buses at ${bilingual(loc.stop!.nameEn, loc.stop!.nameKo)}',
        ),
      if (selected != null) _SelectedCard(place: selected, me: me),
    ];
  }
}

/// 첫 화면 머리: 큰 한국어 지명 + 서비스 이름 + 한 줄 설명 (web 의 header)
class _Hero extends StatelessWidget {
  const _Hero({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final w = MediaQuery.sizeOf(context).width;
    final big = TextStyle(fontSize: (w * 0.18).clamp(56, 112), fontWeight: FontWeight.w800, height: 0.95, letterSpacing: -2);
    final shell = AppScope.of(context).shell;
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${Brand.heroKo[0]}\n'),
                TextSpan(text: Brand.heroKo[1], style: TextStyle(color: c.tangerine)),
              ]),
              locale: const Locale('ko'),
              style: big,
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(Brand.name, style: TextStyle(fontSize: (w * 0.07).clamp(30, 44), fontWeight: FontWeight.w800, height: 1.05)),
          ),
          const SizedBox(height: 12),
          Text(
            '${Brand.description} Set it up once, then open any of these ${count == 0 ? 26 : count} places straight in Naver Map.',
            style: TextStyle(color: c.stone, fontSize: 16, height: 1.5),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => shell.goTab(1),
                style: FilledButton.styleFrom(backgroundColor: c.basalt, foregroundColor: c.mist),
                child: const Text('See all places'),
              ),
              OutlinedButton(onPressed: () => shell.goTab(2), child: const Text('Set up Naver Map')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    Widget item(Widget mark, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          // 긴 이름표(드라마 제목)는 좁은 폰에서 줄을 바꿉니다.
          children: [mark, const SizedBox(width: 6), Flexible(child: Text(text, style: TextStyle(fontSize: 14, color: c.stone)))],
        );
    Widget dot(Color color) => Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        item(dot(c.tangerine), 'Place'),
        item(dot(c.sea), 'Filming spot for ${Brand.dramaTitle}'),
        item(dot(c.me), 'You'),
        item(
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.sea, width: 2), borderRadius: BorderRadius.circular(3)),
          ),
          'Bus stop',
        ),
      ],
    );
  }
}

/// 지도에서 핀을 누르면 아래에 뜨는 요약 카드.
class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.place, required this.me});
  final Place place;
  final LatLng? me;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final s = place.stop;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: c.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(place.nameEn, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
            const SizedBox(height: 2),
            Text(
              '${place.nameKo}, ${place.district}${me != null ? ', ${fmtKm(km(me!, place))}' : ''}',
              style: TextStyle(fontSize: 15, color: c.stone),
            ),
            const SizedBox(height: 6),
            Text(
              '🚌 Get off at ${bilingual(s.nameEn, s.nameKo)}${s.walkM != null ? ', ${fmtM(s.walkM!)} walk' : '. ${s.note ?? ''}'}',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(onPressed: () => PlaceActions.open(context, naverMapUrl(place.nameKo)), child: const Text('Open in Naver Map')),
                OutlinedButton(onPressed: () => PlaceDetailScreen.open(context, place), child: const Text('Read about it')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
