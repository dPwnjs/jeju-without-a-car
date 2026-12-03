import 'package:flutter/material.dart';

import '../i18n_scope.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

/// 네이버 지도 5분 세팅 안내. (web components/SetupGuide.tsx)
/// 문구 이름(제목 · 설명). 3번 설명은 웹의 "this page" 대신 "this app" 이라 앱 전용 문구를 씁니다.
const _steps = [
  ('setup.1.title', 'setup.1.body'),
  ('setup.2.title', 'setup.2.body'),
  ('setup.3.title', 'app.setup.3.body'),
  ('setup.4.title', 'setup.4.body'),
];

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final tr = context.tr;
    return SafeArea(
      child: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
          children: [
            SectionTitle(tr.t('setup.title')),
            const SizedBox(height: 6),
            Text(tr.t('setup.lead'), style: TextStyle(color: c.stone, fontSize: 16)),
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
                          Text(tr.t(title), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(tr.t(body), style: TextStyle(color: c.stone, fontSize: 16, height: 1.45)),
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
              child: Text(tr.t('brand.credit'), style: TextStyle(fontSize: 14, color: c.stone, height: 1.45)),
            ),
          ],
        ),
      ),
    );
  }
}
