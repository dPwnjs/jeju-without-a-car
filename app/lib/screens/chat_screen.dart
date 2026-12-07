import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../chat.dart';
import '../controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';
import '../i18n_scope.dart';
import '../models/place.dart';
import '../theme.dart';
import '../widgets/chat_key_form.dart';
import '../widgets/chat_login.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/state_views.dart';
import 'admin_screen.dart';

/// 챗봇 탭(web components/Chat.tsx 와 같은 기능 · 문구).
/// 로그인 안 됨 → 로그인 칸, 무료 3번을 다 씀 · 키가 거절됨 → 본인 키 칸, 그 밖에는 질문 칸.
/// 키 칸 · 로그인 칸은 스크롤 안에 둡니다(키보드가 올라와도 칸이 넘치지 않게).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  var _keyFormOpen = false;
  // 방금 계정을 지웠는지(로그인 칸에 알림)
  var _accountDeleted = false;
  AuthController? _auth;
  var _wasSignedIn = false;
  var _lastCount = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AppScope.of(context).auth;
    if (_auth != auth) {
      _auth?.removeListener(_onAuth);
      _auth = auth..addListener(_onAuth);
      _onAuth();
    }
  }

  /// 로그인한 순간(앱을 켤 때 저장된 로그인 포함) 남은 무료 횟수를 받아 옵니다.
  void _onAuth() {
    final signedIn = _auth!.signedIn;
    if (signedIn && !_wasSignedIn) {
      AppScope.of(context).chat.loadQuota();
      _accountDeleted = false; // 다시 로그인했으면 "삭제했어요" 알림은 지난 일
    }
    _wasSignedIn = signedIn;
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _submit(ChatController chat, String text) {
    if (chat.send(text)) _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final auth = scope.auth;
    final chat = scope.chat;
    return ListenableBuilder(
      listenable: Listenable.merge([auth, chat, _input, scope.admin]),
      builder: (context, _) {
        final t = context.tr;
        final c = context.palette;
        final signedIn = auth.signedIn;
        final ownKey = auth.ownKey;
        final usedUp = ownKey == null && chat.freeLeft == 0;
        final showKeyForm = signedIn && (_keyFormOpen || usedUp || (ownKey == null && chat.errorAction == ChatErrorAction.key));
        // 새 말이 붙거나 기다림 · 오류가 바뀔 때만 아래로(입력칸 글자마다 움직이지 않게)
        final count = chat.messages.length * 4 + (chat.busy ? 1 : 0) + (chat.errorKey != null ? 2 : 0);
        if (count != _lastCount) {
          _lastCount = count;
          _scrollToEnd();
        }
        final left = maxMessage - _input.text.trim().length;

        return SafeArea(
          top: false,
          child: CenteredBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: c.sign,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(t.t('chat.title'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.signInk)),
                ),
                if (signedIn) _AccountBar(
                  ownKey: ownKey != null,
                  freeLeft: chat.freeLeft,
                  showUseKey: ownKey == null && !showKeyForm,
                  onUseKey: () => setState(() => _keyFormOpen = true),
                  onRemoveKey: auth.clearKey,
                  // 관리자에게만 보임(편의일 뿐, 서버가 주소마다 다시 막음)
                  onAdmin: scope.admin.isAdmin
                      ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AdminScreen()))
                      : null,
                  onSignOut: () {
                    setState(() {
                      _keyFormOpen = false;
                      _accountDeleted = false;
                    });
                    chat.resetAccount();
                    auth.signOut();
                  },
                  onDeleteAccount: () async {
                    if (!await confirmDeleteAccount(context, auth.deleteAccount)) return;
                    if (!mounted) return;
                    setState(() {
                      _keyFormOpen = false;
                      _accountDeleted = true;
                    });
                    chat.resetAccount();
                  },
                ),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (!auth.loaded)
                        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                      else if (!signedIn)
                        ChatLogin(
                          auth: auth,
                          notice: _accountDeleted ? 'chat.account.deleted' : chat.loginExpired ? 'chat.error.login' : null,
                          onSignedIn: chat.resetAccount,
                        ),
                      if (signedIn && !showKeyForm && chat.messages.isEmpty) ...[
                        Text(t.t('chat.empty'), style: TextStyle(fontSize: 14, color: c.stone, height: 1.4)),
                        const SizedBox(height: 10),
                        for (final k in exampleKeys)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: OutlinedButton(
                              onPressed: chat.busy ? null : () => _submit(chat, t.t(k)),
                              style: OutlinedButton.styleFrom(alignment: AlignmentDirectional.centerStart),
                              child: Text(t.t(k), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                            ),
                          ),
                      ],
                      for (final m in chat.messages) _Bubble(message: m),
                      if (chat.busy) _Thinking(text: t.t('chat.thinking')),
                      // 로그인 · 키 오류는 로그인 칸 · 키 칸이 안내하므로 여기서는 "다시 시도"할 오류만
                      if (signedIn && chat.errorKey != null && chat.errorAction == ChatErrorAction.retry)
                        _RetryRow(text: t.t(chat.errorKey!), action: t.t('state.tryAgain'), onRetry: () => chat.retry()),
                      if (showKeyForm) ...[
                        const SizedBox(height: 8),
                        ChatKeyForm(
                          api: scope.api,
                          auth: auth,
                          usedUp: usedUp,
                          initialError: chat.errorKey == 'chat.key.invalid' ? 'chat.key.invalid' : null,
                          onLoginExpired: chat.expireLogin,
                          onCancel: usedUp
                              ? null
                              : () {
                                  setState(() => _keyFormOpen = false);
                                  // 거절된 키 때문에 열린 칸이면 그 오류도 지워야 닫힘
                                  chat.dismissKeyError();
                                },
                          onSaved: (k) {
                            final retryNow = chat.errorAction == ChatErrorAction.key;
                            auth.saveKey(k);
                            setState(() => _keyFormOpen = false);
                            // 키 때문에 막혔던 질문은 새 키로 바로 다시 보냄
                            if (retryNow) chat.retry(k);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                if (signedIn && !showKeyForm) ...[
                  Container(
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Text(t.t('chat.privacy'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: c.stone)),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('chat-input'),
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            inputFormatters: [LengthLimitingTextInputFormatter(maxMessage + 50)],
                            onSubmitted: (v) => _submit(chat, v),
                            decoration: chatInputDecoration(c, hint: t.t('chat.placeholder')),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: canSend(_input.text, chat.busy) ? () => _submit(chat, _input.text) : null,
                          child: Text(t.t('chat.send')),
                        ),
                      ],
                    ),
                  ),
                  if (_input.text.trim().length >= showCountFrom)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 16, bottom: 8),
                      child: Text(
                        t.t('chat.charsLeft', {'n': left}),
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 12, color: left < 0 ? c.tangerine : c.stone, fontWeight: left < 0 ? FontWeight.w700 : null),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 로그인 뒤 맨 위 줄: 남은 무료 횟수(또는 본인 키 사용 중) · 키 넣기/지우기 · 로그아웃.
class _AccountBar extends StatelessWidget {
  const _AccountBar({
    required this.ownKey,
    required this.freeLeft,
    required this.showUseKey,
    required this.onUseKey,
    required this.onRemoveKey,
    required this.onSignOut,
    required this.onDeleteAccount,
    this.onAdmin,
  });
  final bool ownKey;
  final int? freeLeft;
  final bool showUseKey;
  final VoidCallback onUseKey;
  final VoidCallback onRemoveKey;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;
  final VoidCallback? onAdmin;

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final small = TextStyle(fontSize: 13, color: c.stone);
    Widget link(String key, VoidCallback onTap) => TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(foregroundColor: c.basalt, minimumSize: const Size(44, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
          child: Text(t.t(key), style: const TextStyle(fontSize: 13, decoration: TextDecoration.underline)),
        );
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 8, 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(ownKey ? t.t('chat.ownKeyOn') : freeLeft == null ? '' : t.t('chat.freeLeft', {'n': freeLeft!}), style: small),
          Wrap(
            children: [
              if (ownKey) link('chat.key.remove', onRemoveKey) else if (showUseKey) link('chat.key.use', onUseKey),
              if (onAdmin != null) link('admin.title', onAdmin!),
              link('chat.signOut', onSignOut),
              link('chat.account.delete', onDeleteAccount),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final isUser = message.role == 'user';
    // 시작 · 끝(Directional): 아랍어에서는 내 질문이 왼쪽, 답이 오른쪽으로 저절로 뒤집힘(web 과 같음)
    return Align(
      alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? c.tangerine : c.sea.withValues(alpha: 0.1),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(18),
            topEnd: const Radius.circular(18),
            bottomStart: Radius.circular(isUser ? 18 : 6),
            bottomEnd: Radius.circular(isUser ? 6 : 18),
          ),
        ),
        // 서버 글 · 내가 쓴 글은 글자에 따라 방향을 정함(아랍어 화면의 영어 답 등)
        child: SelectableText(
          message.content,
          textDirection: autoDirection(message.content),
          style: TextStyle(color: isUser ? Colors.white : c.basalt, fontSize: 14, height: 1.4),
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: c.sea.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: TextStyle(color: c.basalt, fontSize: 14)),
            const SizedBox(width: 8),
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: c.tangerine)),
          ],
        ),
      ),
    );
  }
}

class _RetryRow extends StatelessWidget {
  const _RetryRow({required this.text, required this.action, required this.onRetry});
  final String text;
  final String action;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
        decoration: BoxDecoration(border: Border.all(color: c.tangerine), borderRadius: BorderRadius.circular(12), color: c.paper),
        child: Row(
          children: [
            Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: c.basalt))),
            TextButton(onPressed: onRetry, child: Text(action, style: const TextStyle(fontWeight: FontWeight.w700))),
          ],
        ),
      ),
    );
  }
}
