// 드라마 추가 · 수정 폼(web components/AdminDramas.tsx 의 DramaEditor 를 옮김). 저장하면 저장된 드라마를 들고 닫힙니다.
import 'package:flutter/material.dart';

import '../admin.dart';
import '../app_scope.dart';
import '../controllers/admin_controller.dart';
import '../i18n_scope.dart';
import '../models/place.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

class AdminDramaFormScreen extends StatefulWidget {
  const AdminDramaFormScreen({super.key, this.drama});
  final AdminDrama? drama; // null 이면 추가

  @override
  State<AdminDramaFormScreen> createState() => _AdminDramaFormScreenState();
}

class _AdminDramaFormScreenState extends State<AdminDramaFormScreen> {
  DramaFormController? _ctl;
  final _text = <String, TextEditingController>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ctl != null) return;
    final scope = AppScope.of(context);
    final ctl = DramaFormController(scope.api, scope.auth.getToken, drama: widget.drama);
    for (final k in ['title_en', 'title_ko', 'id']) {
      _text[k] = TextEditingController(text: ctl.form[k] ?? '');
    }
    _ctl = ctl;
  }

  @override
  void dispose() {
    _ctl?.dispose();
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await _ctl!.save();
    if (saved != null && mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final ctl = _ctl!;
    final t = context.tr;
    final c = context.palette;
    final drama = widget.drama;
    return Scaffold(
      appBar: AppBar(title: Text(drama == null ? t.t('admin.dramaForm.add') : t.t('admin.dramaForm.edit', {'name': drama.titleEn}))),
      body: SafeArea(
        top: false,
        child: CenteredBody(
          child: ListenableBuilder(
            listenable: ctl,
            builder: (context, _) {
              Widget field(String k, String label, {String? hint, bool enabled = true}) {
                final err = ctl.errors[k];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextField(
                    key: Key('drama-form-$k'),
                    controller: _text[k],
                    enabled: enabled,
                    onChanged: (v) => ctl.setText(k, v),
                    maxLength: 130, // 넘치게 넣으면 "너무 깁니다"를 보여 주려고 조금 더 받음(web 과 같음)
                    decoration: InputDecoration(
                      labelText: t.t(label),
                      helperText: hint == null ? null : t.t(hint),
                      helperMaxLines: 3,
                      errorText: err == null ? null : t.t(fieldErrorKey(err)),
                      counterText: '',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (ctl.formErrorKey != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: c.mist, borderRadius: BorderRadius.circular(8)),
                      child: Text(t.t(ctl.formErrorKey!), style: TextStyle(color: c.tangerine)),
                    ),
                  field('title_en', 'admin.dramaForm.title_en'),
                  field('title_ko', 'admin.dramaForm.title_ko'),
                  field('id', 'admin.form.id', hint: 'admin.form.idHint', enabled: drama == null),
                  Text(t.t('admin.dramaForm.note'), style: TextStyle(fontSize: 12, color: c.stone)),
                  const SizedBox(height: 16),
                  Wrap(spacing: 12, runSpacing: 8, children: [
                    FilledButton(
                      onPressed: ctl.saving ? null : _save,
                      child: Text(t.t(ctl.saving ? 'admin.form.saving' : 'admin.form.save')),
                    ),
                    OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.t('admin.form.cancel'))),
                  ]),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
