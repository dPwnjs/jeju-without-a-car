import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n.dart';
import '../theme.dart';

/// 모든 탭 맨 위의 언어 칸. 처음 연 사람이 가장 먼저 보도록 화면 위에 고정합니다.
/// web 의 components/LanguageBar.tsx 와 같은 모양: "🌐 English ▾", 누르면 10개 목록.
class LanguageBar extends StatelessWidget implements PreferredSizeWidget {
  const LanguageBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final language = AppScope.of(context).language;
    final c = context.palette;
    return Material(
      color: c.mist,
      child: Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        // Scaffold 의 appBar 자리는 상태 표시줄 아래까지 차지하므로 그만큼 비웁니다.
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 20, vertical: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ListenableBuilder(
                listenable: language,
                builder: (context, _) => Semantics(
                  button: true,
                  label: 'Language: ${langName(language.lang)}',
                  excludeSemantics: true,
                  child: Material(
                    color: c.paper,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: c.line, width: 1.5)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openList(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🌐', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 10),
                              _LangName(language.lang, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(width: 12),
                              Text('▾', style: TextStyle(color: c.stone)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openList(BuildContext context) async {
    final language = AppScope.of(context).language;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      // 기본값(Material 색 계열의 분홍빛) 대신 카드 바탕색 토큰
      backgroundColor: context.palette.paper,
      // 10개가 다 보이게: 낮은 화면에서는 스크롤
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final l in languages)
                ListTile(
                  leading: Icon(Icons.check, color: l.code == language.lang ? context.palette.tangerine : Colors.transparent),
                  title: _LangName(l.code, style: const TextStyle(fontSize: 17)),
                  selected: l.code == language.lang,
                  onTap: () => Navigator.of(context).pop(l.code),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await language.choose(picked);
  }
}

/// 언어 이름을 그 언어로 그립니다. 같은 한자도 언어마다 글꼴 모양이 달라서(简体 · 繁體 · 日本語) 언어를 알려 주고,
/// 아랍어 이름은 오른쪽에서 왼쪽으로 씁니다.
class _LangName extends StatelessWidget {
  const _LangName(this.code, {required this.style});
  final String code;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = code.split('-');
    final locale = parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(code);
    // 줄 맞춤은 화면 방향을 따릅니다. 아랍어 이름만 오른쪽 끝에 붙지 않고 다른 이름과 같은 줄에 서게 하려는 것.
    final screenLtr = Directionality.of(context) == TextDirection.ltr;
    return Text(
      langName(code),
      locale: locale,
      textDirection: isRtl(code) ? TextDirection.rtl : TextDirection.ltr,
      textAlign: screenLtr ? TextAlign.left : TextAlign.right,
      style: style,
    );
  }
}
