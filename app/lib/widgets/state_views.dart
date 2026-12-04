import 'package:flutter/material.dart';

import '../i18n_scope.dart';
import '../theme.dart';

/// 불러오는 중.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  /// 없으면 "Loading…"(고른 언어로).
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(message ?? context.tr.t('state.loading'), style: TextStyle(color: context.palette.stone)),
          ],
        ),
      ),
    );
  }
}

/// 불러오기 실패. 서버가 꺼져 있어도 앱이 죽지 않고 이 화면과 "Try again" 버튼을 보여 줍니다.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 48, color: context.palette.stone),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(context.tr.t('state.tryAgain'))),
          ],
        ),
      ),
    );
  }
}

/// 언어를 바꿨는데 여행지를 못 받아 앞 언어로 보이는 중일 때 언어 칸 바로 아래에 띄우는 줄(web page.tsx 의 stale 알림).
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(color: c.paper, border: Border(bottom: BorderSide(color: c.line))),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 20, vertical: 12),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(context.tr.t('places.langFailed'), style: const TextStyle(fontSize: 15)),
            FilledButton(onPressed: onRetry, child: Text(context.tr.t('state.tryAgain'))),
          ],
        ),
      ),
    );
  }
}

/// 결과가 없을 때.
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.search_off});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: context.palette.stone),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: context.palette.stone)),
          ],
        ),
      ),
    );
  }
}

/// 넓은 화면(웹 · 태블릿)에서 내용이 너무 퍼지지 않게 가운데로 모아 줍니다. (web 의 max-w-[760px])
class CenteredBody extends StatelessWidget {
  const CenteredBody({super.key, required this.child, this.maxWidth = 760});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}

/// 구역 제목 (web 의 h2: 30px, 굵게).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15)),
          ),
        ),
        if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 15, color: context.palette.stone)),
      ],
    );
  }
}
