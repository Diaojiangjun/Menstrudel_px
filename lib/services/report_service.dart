import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../models/cycle_models.dart';

/// 周期健康报告 PDF 生成（完全离线，中文通过嵌入字体渲染）。
///
/// 内容包含：概览 / 周期趋势 / 症状·情绪·痛感分布 / 体重与 BMI / 异常提醒 /
/// 免责声明。生成后写入设备外部存储的 `Documents/luna/menstrudel`，返回路径，
/// 由调用方决定打开或分享。外部存储对用户可见（USB/文件管理器可访问），且无需存储权限。
class ReportService {
  static const String _fontAsset = 'assets/fonts/NotoSansSC-Regular.ttf';
  static final PdfColor _rose = PdfColor.fromHex('#E15F86');
  static final PdfColor _ink = PdfColor.fromHex('#2A2130');
  static final PdfColor _muted = PdfColor.fromHex('#8A7F8C');

  static PdfColor _pdfColor(Color c) {
    final value = c.toARGB32();
    return PdfColor(
      ((value >> 16) & 0xFF) / 255,
      ((value >> 8) & 0xFF) / 255,
      (value & 0xFF) / 255,
    );
  }

  static Future<Uint8List> buildPdfBytes() async {
    final fontData = await rootBundle.load(_fontAsset);
    final ttf = pw.Font.ttf(fontData.buffer.asByteData());
    final pdf = pw.Document(
      title: '知序 周期健康报告',
      // 只嵌入了 NotoSansSC-Regular（无独立 Bold 字体），
      // 把 bold/italic/boldItalic 都指向同一 CJK 字体，
      // 否则 pdf 包默认用 Helvetica-Bold（纯 Latin1）渲染中文会崩溃。
      theme: pw.ThemeData.withFont(
        base: ttf,
        bold: ttf,
        italic: ttf,
        boldItalic: ttf,
      ),
    );

    final svc = CycleService.instance;
    final settings = StorageService().getSettings();
    final name = (settings.username?.isEmpty ?? true) ? '你' : settings.username!;
    final now = DateTime.now();
    final dateFmt = DateFormat('yyyy年M月d日', 'zh_CN');

    final trend = svc.cycleLengthTrend();
    final symptoms = svc.symptomFrequencies();
    final moods = svc.moodFrequencies();
    final pains = svc.painFrequencies();
    final weightTrend = svc.weightTrend();
    final bmi = svc.currentBmi;
    final anomalies = svc.anomalies;
    final prediction = svc.prediction;
    final pc = svc.predictedCycle;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // 头部
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('知序 周期健康报告',
                  style: pw.TextStyle(
                      fontSize: 22, fontWeight: pw.FontWeight.bold, color: _rose)),
              pw.Text('生成于 ${dateFmt.format(now)}',
                  style: pw.TextStyle(fontSize: 11, color: _muted)),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text('$name · 数据仅存储在本机，不上传任何服务器',
              style: pw.TextStyle(fontSize: 11, color: _muted)),
          pw.Divider(height: 16, color: _rose),
          pw.SizedBox(height: 8),

          // 概览
          _sectionTitle('概览'),
          pw.Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _stat('平均周期',
                  '${prediction?.averageCycleLength ?? settings.defaultCycleLength} 天'),
              _stat('平均经期',
                  '${svc.periodStats?.averageLength ?? '—'}${svc.periodStats?.averageLength != null ? ' 天' : ''}'),
              _stat('当前阶段', svc.currentPhase.label),
              _stat('预计下次经期',
                  prediction != null ? dateFmt.format(prediction.estimatedStartDate) : '记录两次后预测'),
            ],
          ),
          pw.SizedBox(height: 14),

          // 周期趋势
          _sectionTitle('周期长度趋势'),
          if (trend.isEmpty)
            _empty('记录两次以上经期后展示趋势')
          else
            pw.TableHelper.fromTextArray(
              border: null,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _rose),
              cellStyle: pw.TextStyle(fontSize: 11, color: _ink),
              headerDecoration: pw.BoxDecoration(color: PdfColors.pink50),
              cellPadding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
              headers: ['月份', '周期长度(天)'],
              data: trend
                  .map((e) => [e.$1, e.$2.toString()])
                  .toList(),
            ),
          pw.SizedBox(height: 14),

          // 分布（症状 / 情绪 / 痛感）— 使用水平柱状图与 App 色彩保持一致
          _barDistBlock(
            '常见症状',
            symptoms.map((e) {
              final (label, color) = resolveSymptom(e.$1);
              return (label: label, count: e.$2, color: _pdfColor(color));
            }).toList(),
          ),
          _barDistBlock(
            '情绪分布',
            moods.map((e) {
              final (label, color) = resolveMood(e.$1);
              return (label: label, count: e.$2, color: _pdfColor(color));
            }).toList(),
          ),
          _barDistBlock(
            '痛感分布',
            pains
                .map((e) => (label: e.$1.label, count: e.$2, color: _pdfColor(e.$1.color)))
                .toList(),
          ),
          pw.SizedBox(height: 14),

          // 体重与 BMI
          _sectionTitle('体重与 BMI'),
          if (weightTrend.isEmpty)
            _empty('在「症状」页记录体重后展示')
          else ...[
            pw.Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _stat('最新体重', '${weightTrend.last.$2.toStringAsFixed(1)} kg'),
                _stat(
                  '平均体重',
                  '${(weightTrend.fold<double>(0, (s, e) => s + e.$2) / weightTrend.length).toStringAsFixed(1)} kg',
                ),
                if (bmi != null)
                  _stat('BMI', '${bmi.value.toStringAsFixed(1)} · ${bmi.category}'),
                if (bmi == null) _stat('BMI', '设置身高后计算'),
              ],
            ),
            if (pc != null)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: pw.Text(
                  '排卵日约 ${dateFmt.format(pc.ovulationDay)}，易孕期 ${pc.fertileWindowStart.month}月${pc.fertileWindowStart.day}日–${pc.ovulationDay.month}月${pc.ovulationDay.day}日',
                  style: pw.TextStyle(fontSize: 11, color: _muted),
                ),
              ),
          ],
          pw.SizedBox(height: 14),

          // 异常提醒
          _sectionTitle('周期异常提醒'),
          if (anomalies.isEmpty)
            _empty('未检测到明显异常')
          else
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: anomalies
                  .map((a) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 6),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Container(
                              width: 6,
                              height: 6,
                              margin: const pw.EdgeInsets.only(top: 4),
                              decoration: pw.BoxDecoration(
                                color: a.serious ? _rose : PdfColors.amber,
                                shape: pw.BoxShape.circle,
                              ),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(a.title,
                                      style: pw.TextStyle(
                                          fontSize: 12,
                                          fontWeight: pw.FontWeight.bold,
                                          color: _ink)),
                                  pw.Text(a.detail,
                                      style: pw.TextStyle(fontSize: 10, color: _muted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          pw.SizedBox(height: 10),

          // 免责声明
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 6),
          pw.Text(
            '免责声明：本报告由 知序 依据你本机的记录自动生成，仅供个人健康参考，'
            '不构成任何医疗诊断或治疗建议。如有不适或异常，请及时咨询专业医生。',
            style: pw.TextStyle(fontSize: 9, color: _muted),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// 生成 PDF 并写入设备外部存储的 `Documents/luna/menstrudel`，返回文件绝对路径。
  ///
  /// 不依赖系统打印框架或第三方分享目标（模拟器常缺失，会抛
  /// `ActivityNotFoundException` / 「没有应用可以执行此操作」），
  /// 写文件在所有设备上都能稳定成功。调用方拿到路径后再自行打开 / 分享。
  /// 外部存储（`getExternalStorageDirectory()`）对用户可见，且无需存储权限；
  /// 若外部存储不可用则回退到应用私有目录。
  static Future<String> saveReportToFile() async {
    final bytes = await buildPdfBytes();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final base =
        await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Documents/luna/menstrudel');
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File('${dir.path}/Zhixu_周期报告_$stamp.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static pw.Widget _sectionTitle(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(text,
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold, color: _rose)),
      );

  static pw.Widget _empty(String text) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Text(text, style: pw.TextStyle(fontSize: 11, color: _muted)),
      );

  static pw.Widget _stat(String label, String value) => pw.Container(
        width: 150,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.pink50,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 10, color: _muted)),
            pw.SizedBox(height: 3),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold, color: _ink)),
          ],
        ),
      );

  /// 水平柱状图：标签 + 彩色进度条 + 计数，与 App 分析页配色保持一致。
  static pw.Widget _barDistBlock(
    String title,
    List<({String label, int count, PdfColor color})> items,
  ) {
    final list = items.take(8).toList();
    if (list.isEmpty) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _sectionTitle(title),
          _empty('暂无记录'),
          pw.SizedBox(height: 14),
        ],
      );
    }
    final maxCount = list.fold<int>(0, (m, e) => e.count > m ? e.count : m);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        pw.SizedBox(height: 6),
        ...list.map((e) {
          final isFull = e.count == maxCount;
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 70,
                  child: pw.Text(e.label,
                      style: pw.TextStyle(fontSize: 10, color: _ink)),
                ),
                pw.Expanded(
                  child: pw.Container(
                    height: 14,
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(7)),
                    ),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: e.count,
                          child: pw.Container(
                            height: 14,
                            decoration: pw.BoxDecoration(
                              color: e.color,
                              borderRadius: isFull
                                  ? const pw.BorderRadius.all(
                                      pw.Radius.circular(7))
                                  : const pw.BorderRadius.only(
                                      topLeft: pw.Radius.circular(7),
                                      bottomLeft: pw.Radius.circular(7),
                                    ),
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: maxCount - e.count,
                          child: pw.SizedBox(),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.SizedBox(
                  width: 24,
                  child: pw.Text('${e.count}',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink)),
                ),
              ],
            ),
          );
        }),
        pw.SizedBox(height: 14),
      ],
    );
  }
}
