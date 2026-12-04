import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../auth.dart';
import '../i18n_scope.dart';
import '../theme.dart';

/// 계정 삭제 확인 창(web components/ChatDeleteAccount.tsx 와 같은 문구 · 규칙).
/// 되돌릴 수 없어서 한 번 더 묻습니다. 처리방침의 "계정 삭제"이자 스토어 조건(앱 안에서 계정을 지울 수 있어야 함).
/// 지웠으면 true 를 돌려줍니다.
Future<bool> confirmDeleteAccount(BuildContext context, Future<void> Function() deleteAccount) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _DeleteAccountDialog(deleteAccount: deleteAccount),
  );
  return done ?? false;
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.deleteAccount});
  final Future<void> Function() deleteAccount;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  var _busy = false;
  String? _errorKey;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    try {
      await widget.deleteAccount();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorKey = deleteErrorKey(e is ApiException ? e.status : 0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final c = context.palette;
    return AlertDialog(
      title: Text(t.t('chat.account.delete')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.t('chat.account.confirm'), style: TextStyle(fontSize: 14, color: c.basalt, height: 1.4)),
          if (_errorKey != null) ...[
            const SizedBox(height: 10),
            Text(t.t(_errorKey!), key: const Key('delete-account-error'),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.tangerine)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(t.t('chat.account.cancel')),
        ),
        FilledButton(
          key: const Key('delete-account-confirm'),
          onPressed: _busy ? null : _confirm,
          style: FilledButton.styleFrom(backgroundColor: c.tangerine, foregroundColor: Colors.white),
          child: Text(_busy ? t.t('chat.account.deleting') : t.t('chat.account.confirmYes')),
        ),
      ],
    );
  }
}
