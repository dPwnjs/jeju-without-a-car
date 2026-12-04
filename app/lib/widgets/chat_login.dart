import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../auth.dart';
import '../chat.dart';
import '../controllers/auth_controller.dart';
import '../i18n_scope.dart';
import '../privacy.dart';
import '../theme.dart';

/// 챗봇 로그인(web components/ChatLogin.tsx). 비밀번호 없이: 이메일 → 메일 속 6자리 코드 넣기.
/// web 은 메일 링크로 돌아오지만, 앱은 링크로 돌아올 수 없어서(딥링크 없음) 코드를 씁니다.
class ChatLogin extends StatefulWidget {
  const ChatLogin({super.key, required this.auth, this.notice, this.onSignedIn});
  final AuthController auth;

  /// 위에 먼저 보여 줄 안내 문구 키(로그인 만료).
  final String? notice;
  final VoidCallback? onSignedIn;

  @override
  State<ChatLogin> createState() => _ChatLoginState();
}

enum _Phase { email, sending, code, verifying }

class _ChatLoginState extends State<ChatLogin> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  var _phase = _Phase.email;
  String? _errorKey;
  // 개인정보 수집 · 이용 동의(필수). 처음 로그인이 곧 가입이라 체크해야 코드를 보냅니다(web ChatLogin 과 같음).
  var _agreed = false;
  // 코드를 보낸 주소(보낸 뒤 칸을 고쳐도 이 주소로 확인)
  String _sentTo = '';

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_phase == _Phase.sending || _phase == _Phase.verifying) return;
    final email = _email.text.trim();
    if (!looksLikeEmail(email)) {
      setState(() => _errorKey = 'chat.login.invalid');
      return;
    }
    if (!_agreed) {
      setState(() => _errorKey = 'chat.login.consentRequired');
      return;
    }
    final wasCode = _phase == _Phase.code;
    setState(() {
      _phase = _Phase.sending;
      _errorKey = null;
    });
    try {
      await widget.auth.sendCode(email, privacyVersion);
      if (!mounted) return;
      _code.clear();
      setState(() {
        _sentTo = email;
        _phase = _Phase.code;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.detail == 'consent_required') {
          // 처리방침 버전이 바뀐 뒤의 옛 앱: 동의 칸으로 돌아가 다시 체크하게 합니다.
          _phase = _Phase.email;
          _sentTo = '';
          _agreed = false;
          _errorKey = 'chat.login.consentRequired';
        } else {
          _phase = wasCode ? _Phase.code : _Phase.email;
          _errorKey = sendEmailErrorKey(e.status);
        }
      });
    }
  }

  Future<void> _verify() async {
    if (_phase != _Phase.code) return;
    if (!looksLikeCode(_code.text)) {
      setState(() => _errorKey = 'app.chat.code.invalid');
      return;
    }
    setState(() {
      _phase = _Phase.verifying;
      _errorKey = null;
    });
    try {
      await widget.auth.verifyCode(_sentTo, _code.text);
      widget.onSignedIn?.call();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.code;
        _errorKey = verifyCodeErrorKey(e.status);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final busy = _phase == _Phase.sending || _phase == _Phase.verifying;
    final askingCode = _phase == _Phase.code || _phase == _Phase.verifying || (_phase == _Phase.sending && _sentTo.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.notice != null) ...[
          _Notice(text: t.t(widget.notice!)),
          const SizedBox(height: 12),
        ],
        Text(t.t('chat.login.title'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.basalt)),
        const SizedBox(height: 6),
        Text(t.t('app.chat.login.why'), style: TextStyle(fontSize: 14, color: c.stone, height: 1.4)),
        const SizedBox(height: 14),
        if (!askingCode) ...[
          _Label(t.t('chat.login.email')),
          TextField(
            key: const ValueKey('chat-login-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.send,
            inputFormatters: [LengthLimitingTextInputFormatter(254)],
            onChanged: (_) => setState(() => _errorKey = null),
            onSubmitted: (_) => _send(),
            decoration: chatInputDecoration(c),
          ),
          const SizedBox(height: 6),
          _Consent(
            agreed: _agreed,
            onChanged: busy
                ? null
                : (v) => setState(() {
                      _agreed = v;
                      _errorKey = null;
                    }),
          ),
          _Error(_errorKey == null ? null : t.t(_errorKey!)),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy || _email.text.trim().isEmpty || !_agreed ? null : _send,
            child: Text(t.t(_phase == _Phase.sending ? 'chat.login.sending' : 'app.chat.login.send')),
          ),
        ] else ...[
          _Notice(text: t.t('app.chat.login.sent', {'email': _sentTo}), tone: c.sea),
          const SizedBox(height: 12),
          _Label(t.t('app.chat.code.label')),
          TextField(
            key: const ValueKey('chat-login-code'),
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.done,
            // 붙여 넣은 "123 456" 도 되게 숫자만 남김
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            style: const TextStyle(fontSize: 22, letterSpacing: 6, fontWeight: FontWeight.w700),
            onChanged: (_) => setState(() => _errorKey = null),
            onSubmitted: (_) => _verify(),
            decoration: chatInputDecoration(c),
          ),
          _Error(_errorKey == null ? null : t.t(_errorKey!)),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy || !looksLikeCode(_code.text) ? null : _verify,
            child: Text(t.t(_phase == _Phase.verifying ? 'app.chat.code.checking' : 'app.chat.code.verify')),
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(onPressed: busy ? null : _send, child: Text(t.t(_phase == _Phase.sending ? 'chat.login.sending' : 'app.chat.code.resend'))),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                          _phase = _Phase.email;
                          _sentTo = '';
                          _errorKey = null;
                        }),
                child: Text(t.t('chat.login.again')),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 챗봇의 입력칸 모양(로그인 · 키 · 질문이 같게).
InputDecoration chatInputDecoration(Palette c, {String? hint}) {
  OutlineInputBorder b(Color color, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: w));
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: c.stone, fontSize: 14),
    filled: true,
    fillColor: c.mist,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: b(c.line),
    enabledBorder: b(c.line),
    focusedBorder: b(c.tangerine, 2),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 6),
        child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.palette.basalt)),
      );
}

class _Error extends StatelessWidget {
  const _Error(this.text);
  final String? text;
  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsetsDirectional.only(top: 6),
          child: Semantics(
            liveRegion: true,
            child: Text(text!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.palette.tangerine)),
          ),
        );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.tone});
  final String text;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final color = tone ?? c.tangerine;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tone == null ? null : color.withValues(alpha: 0.1),
          border: tone == null ? Border.all(color: color) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: TextStyle(fontSize: 14, color: c.basalt, height: 1.4)),
      ),
    );
  }
}


/// "[필수] 만 14세 이상 · 동의" 체크 칸과 처리방침 링크. 글 전체는 웹 /privacy 를 브라우저로 엽니다.
class _Consent extends StatelessWidget {
  const _Consent({required this.agreed, required this.onChanged});
  final bool agreed;
  final ValueChanged<bool>? onChanged;

  Future<void> _open(BuildContext context) async {
    final ok = await launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.tr.t('app.openFailed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          key: const ValueKey('chat-login-consent'),
          value: agreed,
          onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
          activeColor: c.tangerine,
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onChanged == null ? null : () => onChanged!(!agreed),
                  child: Text(t.t('chat.login.consent'), style: TextStyle(fontSize: 14, color: c.basalt, height: 1.4)),
                ),
                TextButton(
                  key: const ValueKey('chat-login-privacy'),
                  onPressed: () => _open(context),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: Text(t.t('chat.login.privacy'), style: TextStyle(fontWeight: FontWeight.w700, decoration: TextDecoration.underline, color: c.basalt)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
