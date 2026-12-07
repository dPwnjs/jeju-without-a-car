// 여행지 추가 · 수정 폼(web components/AdminSpotForm.tsx 를 옮김). 저장하면 저장된 여행지를 들고 닫힙니다(목록이 그 줄만 바꿔 끼움).
import 'package:flutter/material.dart';

import '../admin.dart';
import '../app_scope.dart';
import '../controllers/admin_controller.dart';
import '../i18n_scope.dart';
import '../models/place.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

class AdminSpotFormScreen extends StatefulWidget {
  const AdminSpotFormScreen({super.key, this.spot});
  final AdminSpot? spot; // null 이면 추가

  @override
  State<AdminSpotFormScreen> createState() => _AdminSpotFormScreenState();
}

class _AdminSpotFormScreenState extends State<AdminSpotFormScreen> {
  static const _textFields = ['name_en', 'name_ko', 'id', 'say', 'district', 'lat', 'lng', 'story'];
  SpotFormController? _ctl;
  final _text = <String, TextEditingController>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ctl != null) return;
    final scope = AppScope.of(context);
    final ctl = SpotFormController(scope.api, scope.auth.getToken, spot: widget.spot);
    for (final k in _textFields) {
      _text[k] = TextEditingController(text: ctl.form[k]);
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
    final spot = widget.spot;
    return Scaffold(
      appBar: AppBar(title: Text(spot == null ? t.t('admin.form.add') : t.t('admin.form.edit', {'name': spot.place.nameEn}))),
      body: SafeArea(
        top: false,
        child: CenteredBody(
          child: ListenableBuilder(
            listenable: ctl,
            builder: (context, _) {
              Widget field(String k, String label, {String? hint, bool multiline = false, bool number = false, bool enabled = true}) {
                final err = ctl.errors[k];
                final max = spotMaxLen[k];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextField(
                    key: Key('spot-form-$k'),
                    controller: _text[k],
                    enabled: enabled,
                    onChanged: (v) => ctl.setText(k, v),
                    // 넘치게 넣으면 "너무 깁니다"를 보여 주려고 조금 더 받음(web 과 같음)
                    maxLength: max == null ? null : max + 50,
                    minLines: multiline ? 4 : 1,
                    maxLines: multiline ? 8 : 1,
                    keyboardType: number ? const TextInputType.numberWithOptions(decimal: true, signed: true) : null,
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
                  field('name_en', 'admin.form.name_en'),
                  field('name_ko', 'admin.form.name_ko'),
                  field('id', 'admin.form.id', hint: 'admin.form.idHint', enabled: spot == null),
                  field('say', 'admin.form.say'),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      key: const Key('spot-form-area'),
                      initialValue: ctl.form['area'],
                      onChanged: (v) => ctl.setArea(v ?? ''),
                      decoration: InputDecoration(
                        labelText: t.t('admin.form.area'),
                        errorText: ctl.errors['area'] == null ? null : t.t(fieldErrorKey(ctl.errors['area']!)),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(value: '', child: Text(t.t('admin.form.areaPick'))),
                        DropdownMenuItem(value: 'jeju', child: Text(t.t('area.jeju'))),
                        DropdownMenuItem(value: 'seogwipo', child: Text(t.t('area.seogwipo'))),
                      ],
                    ),
                  ),
                  field('district', 'admin.form.district'),
                  field('lat', 'admin.form.lat', number: true, hint: 'admin.form.coordsHint'),
                  field('lng', 'admin.form.lng', number: true),
                  field('story', 'admin.form.story', multiline: true),
                  // 촬영지인 드라마: 여러 개 고를 수 있음. 드라마는 드라마 탭에서 먼저 추가합니다.
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: t.t('admin.form.dramas'),
                      errorText: ctl.errors['dramas'] == null ? null : t.t(fieldErrorKey(ctl.errors['dramas']!)),
                      border: const OutlineInputBorder(),
                    ),
                    child: switch (ctl.dramasStatus) {
                      DramasStatus.loading => Text(t.t('admin.loadingMore'), style: TextStyle(color: c.stone)),
                      DramasStatus.error => Text(t.t('admin.form.dramasFailed'), style: TextStyle(color: c.tangerine)),
                      DramasStatus.ready when ctl.dramas.isEmpty => Text(t.t('admin.form.noDramas'), style: TextStyle(color: c.stone)),
                      DramasStatus.ready => Column(children: [
                          for (final d in ctl.dramas)
                            CheckboxListTile(
                              key: Key('spot-form-drama-${d.id}'),
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: ctl.form.dramas.contains(d.id),
                              onChanged: (_) => ctl.toggleDrama(d.id),
                              title: Text.rich(TextSpan(children: [
                                TextSpan(text: d.titleEn),
                                const TextSpan(text: ' '),
                                TextSpan(text: d.titleKo, locale: const Locale('ko'), style: TextStyle(color: c.stone)),
                                if (d.hidden) TextSpan(text: ' · ${t.t('admin.spots.hidden')}', style: TextStyle(color: c.stone)),
                              ])),
                            ),
                        ]),
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(t.t('admin.form.translationNote'), style: TextStyle(fontSize: 12, color: c.stone)),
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
