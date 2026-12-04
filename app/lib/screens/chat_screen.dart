import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../controllers/chat_controller.dart';
import '../models/place.dart';
import '../i18n_scope.dart';
import '../i18n.dart';
import '../theme.dart';

/// 챗봇 대화창 화면. (web components/Chat.tsx 와 같은 기능)
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    final ctrl = AppScope.of(context).chat;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final messages = ctrl.messages;
        final isLoading = ctrl.status == ChatStatus.loading;
        final error = ctrl.errorMessage;

        _scrollToBottom();

        return Scaffold(
          appBar: AppBar(
            title: Text(t.t('chat.title')),
            backgroundColor: c.paper,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          backgroundColor: c.paper,
          body: Column(
            children: [
              // 메시지 영역
              Expanded(
                child: messages.isEmpty && !isLoading
                    ? Center(
                        child: Text(
                          t.t('chat.empty'),
                          style: TextStyle(color: c.stone),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length + (isLoading ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == messages.length && isLoading) {
                            return _ThinkingBubble(t: t, c: c);
                          }
                          final msg = messages[index];
                          return _MessageBubble(message: msg, isUser: msg.role == 'user', t: t, c: c);
                        },
                      ),
              ),

              // 개인정보 안내
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  t.t('chat.privacy'),
                  style: TextStyle(fontSize: 11, color: c.stone),
                  textAlign: TextAlign.center,
                ),
              ),

              // 오류 표시
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.t('chat.error.failed'),
                          style: TextStyle(color: c.rose, fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ctrl.clearError();
                        },
                        child: Text(t.t('state.tryAgain')),
                      ),
                    ],
                  ),
                ),

              // 입력 영역
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          focusNode: _focusNode,
                          decoration: InputDecoration(
                            hintText: t.t('chat.placeholder'),
                            hintStyle: TextStyle(color: c.stone, fontSize: 14),
                            filled: true,
                            fillColor: c.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: c.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: c.line),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: c.tangerine, width: 2),
                            ),
                          ),
                          style: const TextStyle(fontSize: 14),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(ctrl),
                          enabled: !isLoading,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: isLoading || _inputController.text.trim().isEmpty ? null : () => _sendMessage(ctrl),
                        icon: const Icon(Icons.send, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: c.tangerine,
                          foregroundColor: c.white,
                          padding: const EdgeInsets.all(12),
                          disabledBackgroundColor: c.line,
                          disabledForegroundColor: c.stone,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _sendMessage(ChatController ctrl) {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    ctrl.send(text);
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isUser, required this.t, required this.c});
  final ChatMessage message;
  final bool isUser;
  final Translator t;
  final Palette c;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? c.tangerine : c.sea.withValues(alpha: 0.1),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(24),
            topRight: const Radius.circular(24),
            bottomLeft: Radius.circular(isUser ? 24 : 8),
            bottomRight: Radius.circular(isUser ? 8 : 24),
          ),
        ),
        child: Text(
          message.content,
          style: TextStyle(
            color: isUser ? c.white : c.ink,
            fontSize: 14,
            height: 1.4,
          ),
          textDirection: autoDirection(message.content),
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble({required this.t, required this.c});
  final Translator t;
  final Palette c;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: c.sea.withValues(alpha: 0.1),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(8),
            bottomRight: Radius.circular(24),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t.t('chat.thinking'),
              style: TextStyle(color: c.ink, fontSize: 14),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(c.tangerine)),
            ),
          ],
        ),
      ),
    );
  }
}