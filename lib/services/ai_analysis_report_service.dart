import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../l10n/l10n.dart';
import '../utils/ai_analysis_engine.dart';

/// AI 智能分析报告导出（完全离线）。
///
/// 与 `ReportService` 使用同一份嵌入字体；内容只包含聚合结论与免责声明，
/// 不含逐日记录、日期、备注、精确体重或任何凭据。
class AiAnalysisReportService {
  static const String _fontAsset = 'assets/fonts/NotoSansSC-Regular.ttf';
  static final PdfColor _rose = PdfColor.fromHex('#E15F86');
  static final PdfColor _ink = PdfColor.fromHex('#2A2130');
  static final PdfColor _muted = PdfColor.fromHex('#8A7F8C');
  static final PdfColor _amber = PdfColor.fromHex('#C98A2E');
  static final PdfColor _sage = PdfColor.fromHex('#3F7A63');
  static final PdfColor _periwinkle = PdfColor.fromHex('#5A6FA8');

  static PdfColor _levelColor(AiAnalysisLevel level) {
    switch (level) {
      case AiAnalysisLevel.good:
        return _sage;
      case AiAnalysisLevel.info:
        return _periwinkle;
      case AiAnalysisLevel.watch:
        return _amber;
      case AiAnalysisLevel.alert:
        return _rose;
    }
  }

  /// 生成 PDF 字节（供分享 / 测试使用）。
  static Future<Uint8List> buildPdfBytes({
    required AiAnalysisReport report,
    String? cloudText,
  }) async {
    final fontData = await rootBundle.load(_fontAsset);
    final ttf = pw.Font.ttf(fontData.buffer.asByteData());
    final pdf = pw.Document(
      title: tr('AI 智能分析报告'),
      theme: pw.ThemeData.withFont(
        base: ttf,
        bold: ttf,
        italic: ttf,
        boldItalic: ttf,
      ),
    );
    final dateText = _formatDateTime(report.generatedAt);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => <pw.Widget>[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                tr('AI 智能分析报告'),
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: _rose,
                ),
              ),
              pw.Text(
                tr('生成于 {date}', {'date': dateText}),
                style: pw.TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            tr('本机记录 · 数据仅存储在本机，不上传任何服务器'),
            style: pw.TextStyle(fontSize: 11, color: _muted),
          ),
          pw.Text(
            tr('分析置信度：{level}', {'level': report.confidenceLabel}),
            style: pw.TextStyle(fontSize: 11, color: _muted),
          ),
          pw.Divider(height: 16, color: _rose),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FFF6F4'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Text(
              report.summary,
              style: pw.TextStyle(fontSize: 11, color: _ink, height: 1.5),
            ),
          ),
          pw.SizedBox(height: 12),
          for (final section in report.sections) ...<pw.Widget>[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Container(
                  width: 8,
                  height: 8,
                  margin: const pw.EdgeInsets.only(top: 4, right: 6),
                  decoration: pw.BoxDecoration(
                    color: _levelColor(section.level),
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    section.title,
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: _levelColor(section.level),
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              section.body,
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5),
            ),
            if (section.chips.isNotEmpty) ...<pw.Widget>[
              pw.SizedBox(height: 3),
              pw.Text(
                section.chips.join('  ·  '),
                style: pw.TextStyle(fontSize: 9, color: _muted),
              ),
            ],
            pw.SizedBox(height: 10),
          ],
          if (cloudText != null && cloudText.trim().isNotEmpty) ...<pw.Widget>[
            pw.Divider(height: 12, color: _rose),
            pw.Text(
              tr('云端深度分析'),
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: _rose,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              cloudText.trim(),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              tr('AI 生成，仅供参考；如有不适请咨询医生。'),
              style: pw.TextStyle(fontSize: 9, color: _muted),
            ),
          ],
          pw.SizedBox(height: 6),
          pw.Divider(height: 12, color: _rose),
          pw.Text(
            report.disclaimer,
            style: pw.TextStyle(fontSize: 9, color: _muted, height: 1.5),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  /// 保存到与周期报告相同的本机目录，返回文件路径。
  static Future<String> saveToFile({
    required AiAnalysisReport report,
    String? cloudText,
  }) async {
    final (_, path) = await _buildAndSave(report, cloudText);
    return path;
  }

  /// 分享分析报告；返回已保存的文件路径作为兜底。
  static Future<String> share({
    required AiAnalysisReport report,
    String? cloudText,
  }) async {
    final (bytes, path) = await _buildAndSave(report, cloudText);
    await Printing.sharePdf(
      bytes: bytes,
      filename: path.split(Platform.pathSeparator).last,
    );
    return path;
  }

  static Future<(Uint8List, String)> _buildAndSave(
    AiAnalysisReport report,
    String? cloudText,
  ) async {
    final bytes = await buildPdfBytes(report: report, cloudText: cloudText);
    final stamp = _stamp(DateTime.now());
    final base =
        await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Documents/luna/menstrudel');
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File('${dir.path}/Zhixu_AI分析报告_$stamp.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return (bytes, file.path);
  }

  /// 不依赖 intl 日期符号，避免后台 / 测试环境未初始化 locale 数据。
  static String _formatDateTime(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(d.hour)}:${two(d.minute)}';
    if (L10n.isEnglish) {
      const months = <String>[
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[d.month - 1]} ${d.day}, ${d.year} $time';
    }
    return '${d.year}年${d.month}月${d.day}日 $time';
  }

  static String _stamp(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}${two(d.month)}${two(d.day)}_'
        '${two(d.hour)}${two(d.minute)}';
  }
}
