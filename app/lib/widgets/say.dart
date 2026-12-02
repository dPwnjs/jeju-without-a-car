import 'package:flutter/material.dart';

/// 한국어 이름 + 읽는 법. 예: 정방폭포 (jung-bang pok-po)
/// 읽는 법은 단어 중간에서 줄이 바뀌지 않게 단어 사이에 줄바꿈 없는 공백 대신 보통 공백을 두고,
/// 단어 안의 '-' 는 줄바꿈 없는 하이픈(U+2011)으로 바꿉니다.
class KoreanName extends StatelessWidget {
  const KoreanName({super.key, required this.ko, required this.say, this.style, this.sayColor});
  final String ko;
  final String say;
  final TextStyle? style;
  final Color? sayColor;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: ko, locale: const Locale('ko')),
          if (say.isNotEmpty)
            TextSpan(
              text: '  (${say.replaceAll('-', '‑')})',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sayColor),
            ),
        ],
      ),
      semanticsLabel: say.isEmpty ? ko : '$ko, say: $say',
    );
  }
}
