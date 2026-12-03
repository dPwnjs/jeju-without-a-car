import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../controllers/arrivals_controller.dart';
import '../format.dart';
import '../i18n_scope.dart';
import '../theme.dart';

/// 정류장의 실시간 버스 목록. 열 때 받아 오고, Refresh 로 다시 받습니다. (web components/LiveBuses.tsx)
class LiveBuses extends StatefulWidget {
  const LiveBuses({super.key, required this.stationIds, this.title});
  final List<String> stationIds;
  final String? title;

  @override
  State<LiveBuses> createState() => _LiveBusesState();
}

class _LiveBusesState extends State<LiveBuses> {
  ArrivalsController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= ArrivalsController(AppScope.of(context).api, widget.stationIds)..load();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c!;
    final p = context.palette;
    final tr = context.tr;
    final muted = TextStyle(color: p.stone, fontSize: 15);
    Widget foot(String label, [String note = '']) => Row(
          children: [
            Expanded(child: Text(note, style: TextStyle(fontSize: 13, color: p.stone))),
            TextButton(
              onPressed: c.load,
              style: TextButton.styleFrom(foregroundColor: p.sea, textStyle: const TextStyle(fontWeight: FontWeight.w700)),
              child: Text(label),
            ),
          ],
        );

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final children = <Widget>[
          if (widget.title != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(widget.title!, style: muted)),
        ];
        switch (c.status) {
          case ArrivalsStatus.idle:
          case ArrivalsStatus.loading:
            children.add(Padding(padding: const EdgeInsets.only(top: 6), child: Text(tr.t('live.checking'), style: muted)));
          case ArrivalsStatus.error:
            children
              ..add(Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tr.t('live.unavailable'), style: muted),
              ))
              ..add(foot(tr.t('state.tryAgain')));
          case ArrivalsStatus.ok:
            final buses = c.data!.buses;
            if (buses.isEmpty) {
              children.add(Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tr.t('live.none'), style: muted),
              ));
            } else {
              for (final b in buses.take(8)) {
                final detail = [
                  stopsAwayText(b.stopsAway, tr),
                  if (b.towardKo != null && b.towardKo!.isNotEmpty) tr.t('live.toward', {'place': bilingual(b.towardEn, b.towardKo)}),
                  if (b.lowFloor) tr.t('live.lowFloor'),
                ].where((s) => s.isNotEmpty).join(' · ');
                children.add(Container(
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 52,
                        child: Text(b.route ?? tr.t('live.bus'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.sea)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(arrivalText(b.minutes, tr), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            if (detail.isNotEmpty) Text(detail, style: TextStyle(fontSize: 14, color: p.stone, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ));
              }
            }
            children.add(foot(tr.t('live.refresh'), tr.t('live.updated', {'time': hhmm(c.at!)})));
        }
        return Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        );
      },
    );
  }
}
