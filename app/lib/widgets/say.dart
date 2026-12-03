import 'package:flutter/material.dart';

import '../i18n_scope.dart';

/// 한국어 이름 + 읽는 법. 예: 정방폭포 (jung-bang pok-po)
/// 읽는 법은 단어 중간에서 줄이 바뀌지 않게 단어 사이에 줄바꿈 없는 공백 대신 보통 공백을 두고,
/// 단어 안의 '-' 는 줄바꿈 없는 하이픈(U+2011)으로 바꿉니다.
/// 한국어 화면에서는 읽는 법이 필요 없어 뺍니다(web Say.tsx 와 같음).
/// 읽는 법은 늘 왼쪽→오른쪽 글자라, 아랍어 화면에서 괄호가 뒤섞이지 않게 LRI … PDI 로 따로 둡니다(web 의 bdi).
class KoreanName extends StatelessWidget {
  const KoreanName({super.key, required this.ko, required this.say, this.style, this.sayColor});
  final String ko;
  final String say;
  final TextStyle? style;
  final Color? sayColor;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final showSay = say.isNotEmpty && context.tr.lang != 'ko';
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sayText = '(${say.replaceAll('-', '\u2011')})';
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: ko, locale: const Locale('ko')),
          if (showSay)
            TextSpan(
              text: rtl ? '  \u2066$sayText\u2069' : '  $sayText',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sayColor),
            ),
        ],
      ),
      semanticsLabel: showSay ? '$ko, $say' : ko,
    );
  }
}
