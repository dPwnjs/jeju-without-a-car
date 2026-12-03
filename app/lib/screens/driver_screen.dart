import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n_scope.dart';
import '../theme.dart';

/// 택시 기사님께 보여 주는 큰 글씨 화면. (web components/DriverScreen.tsx)
class DriverScreen extends StatelessWidget {
  const DriverScreen({super.key, required this.ko, required this.en});
  final String ko;
  final String en;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final w = MediaQuery.sizeOf(context).width;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarFor(c.sign),
      child: Scaffold(
        backgroundColor: c.sign,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: c.signInk),
                textAlign: TextAlign.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '이곳으로 가 주세요',
                      locale: const Locale('ko'),
                      style: TextStyle(fontSize: (w * 0.06).clamp(22, 32), fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ko,
                      locale: const Locale('ko'),
                      style: TextStyle(fontSize: (w * 0.14).clamp(48, 110), fontWeight: FontWeight.w800, height: 1.05),
                    ),
                    const SizedBox(height: 16),
                    Opacity(opacity: 0.75, child: Text(en, textDirection: autoDirection(en), style: const TextStyle(fontSize: 17))),
                    const SizedBox(height: 32),
                    OutlinedButton(
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.signInk,
                        side: BorderSide(color: c.signInk, width: 1.5),
                      ),
                      child: Text(context.tr.t('driver.close')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
