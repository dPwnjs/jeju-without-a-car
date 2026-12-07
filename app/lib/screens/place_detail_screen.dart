import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../geo.dart';
import '../i18n_scope.dart';
import '../models/place.dart';
import '../widgets/place_card.dart';
import '../widgets/state_views.dart';
import 'navigation.dart';

/// 여행지 하나를 크게 보는 화면. 지도에서 "Read about it" 을 누르면 열립니다.
/// (web 은 같은 페이지의 카드로 스크롤하지만, 앱은 탭이 나뉘어 있어 화면을 하나 띄웁니다)
class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.place});
  final Place place;

  static Future<void> open(BuildContext context, Place place) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlaceDetailScreen(place: place)));

  @override
  Widget build(BuildContext context) {
    final location = AppScope.of(context).location;
    return Scaffold(
      appBar: AppBar(title: Text(place.nameEn, textDirection: autoDirection(place.nameEn))),
      body: CenteredBody(
        child: ListenableBuilder(
          listenable: location,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              PlaceCard(
                place: place,
                distanceKm: location.me == null ? null : km(location.me!, place),
                onShowOnMap: () => Nav.showOnMap(context, place.id),
                startOpen: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
