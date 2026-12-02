import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../controllers/arrivals_controller.dart';
import '../format.dart';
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
            children.add(Padding(padding: const EdgeInsets.only(top: 6), child: Text('Checking live buses…', style: muted)));
          case ArrivalsStatus.error:
            children
              ..add(Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Live times aren’t available right now. Check this stop in Naver Map instead.', style: muted),
              ))
              ..add(foot('Try again'));
          case ArrivalsStatus.ok:
            final buses = c.data!.buses;
            if (buses.isEmpty) {
              children.add(Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('No buses are on their way to this stop right now. Late at night, service may have ended.', style: muted),
              ));
            } else {
              for (final b in buses.take(8)) {
                final detail = [
                  stopsAwayText(b.stopsAway),
                  if (b.towardKo != null && b.towardKo!.isNotEmpty) 'to ${bilingual(b.towardEn, b.towardKo)}',
                  if (b.lowFloor) 'low-floor',
                ].where((s) => s.isNotEmpty).join(' · ');
                children.add(Container(
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 52,
                        child: Text(b.route ?? 'Bus', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.sea)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(arrivalText(b.minutes), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            if (detail.isNotEmpty) Text(detail, style: TextStyle(fontSize: 14, color: p.stone, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ));
              }
            }
            children.add(foot('Refresh', 'Updated ${hhmm(c.at!)} · Jeju Bus Information System'));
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
