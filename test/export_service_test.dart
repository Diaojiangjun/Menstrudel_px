import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/services/export_service.dart';

void main() {
  test('CSV 解析支持字段内换行、逗号与多标签', () async {
    final dir = await Directory.systemTemp.createTemp('zhixu_csv_test_');
    final file = File('${dir.path}/test.csv');
    await file.writeAsString(
      'date,flow,pain,moods,symptoms,weight,note\n'
      '2026-12-03,3,0,"平静;焦虑","乳房胀痛,头痛",,"line1,abc\nsecond"\n',
    );

    final logs = await ExportService.importCsv(file);

    expect(logs.length, 1);
    expect(logs.first.note, 'line1,abc\nsecond');
    expect(logs.first.moods, containsAll(['平静', '焦虑']));
    expect(logs.first.symptoms, contains('乳房胀痛,头痛'));

    await dir.delete(recursive: true);
  });
}
