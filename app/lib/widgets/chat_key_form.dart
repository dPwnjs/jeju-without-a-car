import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../auth.dart';
import '../chat.dart';
import '../controllers/auth_controller.dart';
import '../i18n_scope.dart';
import '../theme.dart';
import 'chat_login.dart' show chatInputDecoration;
import 'place_actions.dart';

final _aiStudio = Uri.parse('https://aistudio.google.com/apikey');

/// 본인 Gemini 키 넣기(web components/ChatKeyForm.tsx).
/// 저장 전에 서버(/chat/key-check)로 진짜 되는 키인지 확인하고, 되면 이 폰의 보안 저장소에만 둡니다.
class ChatKeyForm extends StatefulWidget {
  const ChatKeyForm({
    super.key,
    required this.api,
    required this.auth,
    required this.usedUp,
    this.initialError,
    required this.onSaved,
    this.onCancel,
    required this.onLoginExpired,
  });
  final ApiClient api;
  final AuthController auth;

  /// 무료를 다 써서 열렸으면 true(제목이 "무료 3번을 다 썼어요", 취소 없음).
  final bool usedUp;

  /// 앞서 거절된 키 때문에 열렸으면 그 안내 문구 키.
  final String? initialError;
  final void Function(String key) onSaved;
  final VoidCallback? onCancel;
  final VoidCallback onLoginExpired;

  @override
  State<ChatKeyForm> createState() => _ChatKeyFormState();
}

class _ChatKeyFormState extends State<ChatKeyForm> {
  final _key = TextEditingController();
  var _checking = false;
  late String? _errorKey = widget.initialError;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final key = _key.text.trim();
    if (!looksLikeKey(key)) {
      setState(() => _errorKey = 'chat.key.invalid');
      return;
    }
    setState(() {
      _checking = true;
      _errorKey = null;
    });
    try {
      final token = await widget.auth.getToken();
      if (token == null) throw const ApiException('Sign in first.', statusCode: 401, detail: 'login_required');
      await widget.api.keyCheck(token, key);
      if (!mounted) return;
      setState(() => _checking = false);
      widget.onSaved(key);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.detail == 'login_required') widget.onLoginExpired();
      setState(() {
        _checking = false;
        _errorKey = keyCheckErrorKey(e.status, e.detail);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.paper, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.t(widget.usedUp ? 'chat.key.title' : 'chat.key.use'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.basalt)),
          const SizedBox(height: 6),
          Text(t.t('chat.key.why'), style: TextStyle(fontSize: 13, color: c.stone, height: 1.4)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => PlaceActions.open(context, _aiStudio),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(t.t('chat.key.get')),
              style: TextButton.styleFrom(foregroundColor: c.sea, padding: EdgeInsets.zero),
            ),
          ),
          Text(t.t('chat.key.label'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.basalt)),
          const SizedBox(height: 6),
          // 가린 칸: 화면 · 화면 녹화에 키가 그대로 보이지 않게
          TextField(
            key: const ValueKey('chat-own-key'),
            controller: _key,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            textDirection: TextDirection.ltr,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            onChanged: (_) => setState(() => _errorKey = null),
            onSubmitted: (_) => _submit(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            decoration: chatInputDecoration(c),
          ),
          if (_errorKey != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 6),
              child: Semantics(
                liveRegion: true,
                child: Text(t.t(_errorKey!), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.tangerine)),
              ),
            ),
          const SizedBox(height: 6),
          Text(t.t('chat.key.stored'), style: TextStyle(fontSize: 12, color: c.stone)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _checking || _key.text.trim().isEmpty ? null : _submit,
                  child: Text(t.t(_checking ? 'chat.key.checking' : 'chat.key.save')),
                ),
              ),
              if (widget.onCancel != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(onPressed: widget.onCancel, child: Text(t.t('chat.key.cancel'))),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
