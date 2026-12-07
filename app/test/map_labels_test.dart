// web src/lib/mapLabels.test.ts 와 같은 경우 + 앱만 쓰는 스타일 고치기(localizeStyle)
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/map_labels.dart';

/// MapLibre 의 coalesce 를 흉내 내어, 식이 실제로 어떤 글자를 고르는지 봅니다.
String? pick(List<Object> field, Map<String, String> props) {
  expect(field.first, 'coalesce');
  for (final a in field.skip(1)) {
    final get = a as List;
    expect(get.first, 'get');
    final v = props[get[1]];
    if (v != null && v.isNotEmpty) return v;
  }
  return null;
}

const seogwipo = {
  'name': '서귀포시',
  'name:ko': '서귀포시',
  'name:en': 'Seogwipo',
  'name:latin': 'Seogwipo-si',
  'name:ja': '西帰浦市',
  'name:zh-Hant': '西歸浦市',
};
const road = {'name': '연북로', 'name:latin': 'Yeonbuk-ro'}; // 영어 이름이 없는 길

void main() {
  test('고른 언어 이름이 있으면 그것', () {
    expect(pick(labelField('ja'), seogwipo), '西帰浦市');
    expect(pick(labelField('zh-Hant'), seogwipo), '西歸浦市');
    expect(pick(labelField('ko'), seogwipo), '서귀포시');
  });

  test('없으면 영어, 영어도 없으면 로마자, 그것도 없으면 현지 이름', () {
    expect(pick(labelField('mn'), seogwipo), 'Seogwipo');
    expect(pick(labelField('ru'), road), 'Yeonbuk-ro');
    expect(pick(labelField('ar'), {'name': '오름'}), '오름');
  });

  test('한국어는 영어로 넘어가지 않고 현지 이름', () {
    expect(pick(labelField('ko'), road), '연북로');
  });

  test('모든 언어에 식이 있고, 같은 칸을 두 번 보지 않음', () {
    for (final l in languages) {
      final keys = labelField(l.code).skip(1).map((a) => (a as List)[1]).toList();
      expect(keys.toSet().length, keys.length);
      expect(keys.last, 'name');
    }
  });

  test('스타일: 이름 글자 층만 바꾸고, 도로 번호 · 우리 층 · 다른 층은 그대로', () {
    final style = jsonEncode({
      'version': 8,
      'layers': [
        {'id': 'water', 'type': 'fill'},
        {'id': 'place', 'type': 'symbol', 'layout': {'text-field': ['coalesce', ['get', 'name:latin'], ['get', 'name']], 'text-size': 12}},
        {'id': 'road-name', 'type': 'symbol', 'layout': {'text-field': '{name}'}},
        {'id': 'shield', 'type': 'symbol', 'layout': {'text-field': '{ref}'}},
        {'id': 'pin-labels', 'type': 'symbol', 'layout': {'text-field': ['get', 'name']}},
      ],
    });
    final out = (jsonDecode(localizeStyle(style, 'ja', keep: {'pin-labels'}))['layers'] as List).cast<Map>();
    expect(out[1]['layout']['text-field'], labelField('ja'));
    expect(out[1]['layout']['text-size'], 12); // 다른 속성은 그대로
    expect(out[2]['layout']['text-field'], labelField('ja'));
    expect(out[3]['layout']['text-field'], '{ref}');
    expect(out[4]['layout']['text-field'], ['get', 'name']);
    expect(out[0].containsKey('layout'), isFalse);
  });
}
