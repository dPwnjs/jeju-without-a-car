import 'package:flutter/material.dart';

import '../brand.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

/// 네이버 지도 5분 세팅 안내. 바뀌지 않는 글이라 화면에 둡니다. (web components/SetupGuide.tsx)
const _steps = [
  ('Install NAVER Map', 'Free on the App Store and Google Play. You can use it without an account.'),
  ('Keep your phone in English', 'Naver Map follows your phone’s language, so place names, menus and bus info appear in English.'),
  (
    'Search in Korean when English fails',
    'Small local places often only show up under their Korean name. Every place in this app has a Copy Korean name button for this.'
  ),
  ('Tap Directions, then the bus icon', 'You’ll see which bus to take, where to get off, and the walking route from the stop to the door.'),
];

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return SafeArea(
      child: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
          children: [
            const SectionTitle('Set up Naver Map'),
            const SizedBox(height: 6),
            Text('Do this once, before you land.', style: TextStyle(color: c.stone, fontSize: 16)),
            const SizedBox(height: 18),
            for (final (i, (title, body)) in _steps.indexed)
              Container(
                decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text('${i + 1}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1, color: c.tangerine)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(body, style: TextStyle(color: c.stone, fontSize: 16, height: 1.45)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.only(top: 28),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: Text(Brand.credit, style: TextStyle(fontSize: 14, color: c.stone, height: 1.45)),
            ),
          ],
        ),
      ),
    );
  }
}
