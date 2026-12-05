import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../models/cycle_models.dart';

/// 报告时间范围：近 3 周期 / 近 6 个月 / 全部。
enum ReportRange { last3Cycles, last6Months, all }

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

  /// PDF 恒浅色：颜色常量固定，不读取 themeMode / Theme.of（裁决 4）。
  /// 字段白名单：不写入 PIN / 凭据 / API Key / 昵称原文 / 逐日 note。
  static Future<Uint8List> buildPdfBytes({
    ReportRange range = ReportRange.all,
  }) async {
    final fontData = await rootBundle.load(_fontAsset);
    final ttf = pw.Font.ttf(fontData.buffer.asByteData());
    final pdf = pw.Document(
      title: tr('知序 周期健康报告'),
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
    // 安全红线：报告不含昵称原文 / PIN / 凭据 / API Key，统一用「本机记录」。
    final now = DateTime.now();
    final dateFmt = DateFormat(
      L10n.isEnglish ? 'MMM d, yyyy' : 'yyyy年M月d日',
      L10n.localeTag,
    );
    final rangeLabel = _rangeLabel(range);

    // 依据所选范围计算起始日；五个统计全部使用该 cutoff，避免「标题换了、
    // 数据还是全量」。all 的 cutoff 为 null，行为与旧版完全一致。
    final cutoff = rangeCutoff(range, svc.periods, now);
    final trend = svc.cycleLengthTrend(from: cutoff);
    final symptoms = svc.symptomFrequencies(from: cutoff);
    final moods = svc.moodFrequencies(from: cutoff);
    final pains = svc.painFrequencies(from: cutoff);
    final weightTrend = svc.weightTrend(from: cutoff);
    final bmi = svc.currentBmi;
    final anomalies = svc.anomalies;
    final prediction = svc.prediction;
    final pc = svc.predictedCycle;
    // 周期计数同样按范围过滤（用已过滤的趋势段数，而非全量 cycleStats）。
    final cycleCountInRange = trend.length;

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
              pw.Text(tr('知序 周期健康报告'),
                  style: pw.TextStyle(
                      fontSize: 22, fontWeight: pw.FontWeight.bold, color: _rose)),
              pw.Text(tr('生成于 {date}', {'date': dateFmt.format(now)}),
                  style: pw.TextStyle(fontSize: 11, color: _muted)),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(tr('本机记录 · 数据仅存储在本机，不上传任何服务器'),
              style: pw.TextStyle(fontSize: 11, color: _muted)),
          pw.Text(tr('报告范围：{range}', {'range': rangeLabel}),
              style: pw.TextStyle(fontSize: 11, color: _muted)),
          pw.Divider(height: 16, color: _rose),
          pw.SizedBox(height: 8),

          // 就医摘要（结构化，供医生快速扫读）
          buildMedicalSummary(
            averageCycle: prediction?.averageCycleLength ??
                settings.defaultCycleLength,
            averagePeriod: svc.periodStats?.averageLength,
            phase: svc.currentPhase.l10nLabel,
            cycleCount: cycleCountInRange,
            symptoms: symptoms,
            moods: moods,
            pains: pains,
            anomalies: anomalies,
            bmiBand: bmi?.category,
          ),
          pw.SizedBox(height: 14),

          // 概览
          _sectionTitle(tr('概览')),
          pw.Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _stat(
                  tr('平均周期'),
                  tr('{n} 天', {
                    'n':
                        prediction?.averageCycleLength ??
                        settings.defaultCycleLength,
                  })),
              _stat(
                  tr('平均经期'),
                  svc.periodStats?.averageLength != null
                      ? tr('{n} 天', {
                          'n': svc.periodStats!.averageLength,
                        })
                      : '—'),
              _stat(tr('当前阶段'), svc.currentPhase.l10nLabel),
              _stat(
                  tr('预计下次经期'),
                  prediction != null
                      ? dateFmt.format(prediction.estimatedStartDate)
                      : tr('记录两次后预测')),
            ],
          ),
          pw.SizedBox(height: 14),

          // 周期趋势
          _sectionTitle(tr('周期长度趋势')),
          if (trend.isEmpty)
            _empty(tr('记录两次以上经期后展示趋势'))
          else
            pw.TableHelper.fromTextArray(
              border: null,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _rose),
              cellStyle: pw.TextStyle(fontSize: 11, color: _ink),
              headerDecoration: pw.BoxDecoration(color: PdfColors.pink50),
              cellPadding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
              headers: [tr('月份'), tr('周期长度(天)')],
              data: trend
                  .map((e) => [e.$1, e.$2.toString()])
                  .toList(),
            ),
          pw.SizedBox(height: 14),

          // 分布（症状 / 情绪 / 痛感）— 使用水平柱状图与 App 色彩保持一致
          _barDistBlock(
            tr('常见症状'),
            symptoms.map((e) {
              final (label, color) = resolveSymptom(e.$1);
              return (label: tr(label), count: e.$2, color: _pdfColor(color));
            }).toList(),
          ),
          _barDistBlock(
            tr('情绪分布'),
            moods.map((e) {
              final (label, color) = resolveMood(e.$1);
              return (label: tr(label), count: e.$2, color: _pdfColor(color));
            }).toList(),
          ),
          _barDistBlock(
            tr('痛感分布'),
            pains
                .map((e) => (label: e.$1.l10nLabel, count: e.$2, color: _pdfColor(e.$1.color)))
                .toList(),
          ),
          pw.SizedBox(height: 14),

          // 体重与 BMI
          _sectionTitle(tr('体重与 BMI')),
          if (weightTrend.isEmpty)
            _empty(tr('在「症状」页记录体重后展示'))
          else ...[
            pw.Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _stat(tr('最新体重'), '${weightTrend.last.$2.toStringAsFixed(1)} kg'),
                _stat(
                  tr('平均体重'),
                  '${(weightTrend.fold<double>(0, (s, e) => s + e.$2) / weightTrend.length).toStringAsFixed(1)} kg',
                ),
                if (bmi != null)
                  _stat('BMI', '${bmi.value.toStringAsFixed(1)} · ${tr(bmi.category)}'),
                if (bmi == null) _stat('BMI', tr('设置身高后计算')),
              ],
            ),
            if (pc != null)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: pw.Text(
                  tr('排卵日约 {ovulation}，易孕期 {startMonth}月{startDay}日–{endMonth}月{endDay}日', {
                    'ovulation': dateFmt.format(pc.ovulationDay),
                    'startMonth': pc.fertileWindowStart.month,
                    'startDay': pc.fertileWindowStart.day,
                    'endMonth': pc.ovulationDay.month,
                    'endDay': pc.ovulationDay.day,
                  }),
                  style: pw.TextStyle(fontSize: 11, color: _muted),
                ),
              ),
          ],
          pw.SizedBox(height: 14),

          // 异常提醒
          _sectionTitle(tr('周期异常提醒')),
          if (anomalies.isEmpty)
            _empty(tr('未检测到明显异常'))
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
            tr('免责声明：本报告由 知序 依据你本机的记录自动生成，仅供个人健康参考，'
                '不构成任何医疗诊断或治疗建议。如有不适或异常，请及时咨询专业医生。'),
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
  static Future<String> saveReportToFile({
    ReportRange range = ReportRange.all,
  }) async {
    final bytes = await buildPdfBytes(range: range);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final base =
        await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Documents/luna/menstrudel');
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File('${dir.path}/Zhixu_周期报告_$stamp.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// 一键分享：复用 `printing.sharePdf`（不新增 share_plus 依赖）。
  ///
  /// 先落盘保存（路径兜底），再调起系统分享；若系统无分享目标抛异常，
  /// 由调用方捕获后展示已保存的文件路径，绝不因分享失败让用户丢失报告。
  static Future<void> sharePdf({
    ReportRange range = ReportRange.all,
  }) async {
    // 先落盘作为兜底：任何分享失败都能给出可用路径。
    await saveReportToFile(range: range);
    final bytes = await buildPdfBytes(range: range);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Zhixu_周期报告_$stamp.pdf',
    );
  }

  static String _rangeLabel(ReportRange range) {
    switch (range) {
      case ReportRange.last3Cycles:
        return tr('近 3 个周期');
      case ReportRange.last6Months:
        return tr('近 6 个月');
      case ReportRange.all:
        return tr('全部记录');
    }
  }

  /// 依据 [range] 计算统计起始日（含）。公开为 static 便于测试直接验证：
  /// 「近 3 周期」的 cutoff 应晚于全部记录，过滤后条目数更少。
  ///
  /// - last3Cycles：最近 3 个经期中「最早一轮」的首日；不足 3 轮取最早一轮。
  /// - last6Months：当前日期往前推 6 个月的同一日。
  /// - all：null（不过滤，行为与旧版一致）。
  static DateTime? rangeCutoff(
    ReportRange range,
    List<Period> periods,
    DateTime now,
  ) {
    switch (range) {
      case ReportRange.all:
        return null;
      case ReportRange.last6Months:
        return DateTime(now.year, now.month - 6, now.day);
      case ReportRange.last3Cycles:
        if (periods.isEmpty) return null;
        final sorted = List<Period>.from(periods)
          ..sort((a, b) => a.startDate.compareTo(b.startDate));
        final index = (sorted.length - 3).clamp(0, sorted.length - 1);
        return sorted[index].startDate;
    }
  }

  /// 就医摘要结构化区块：周期概览 / 症状·情绪·痛感频率 / 异常 / 时间范围，
  /// 供医生快速扫读。所有字段为聚合值，不含逐日记录或任何凭据。
  static pw.Widget buildMedicalSummary({
    required int averageCycle,
    required int? averagePeriod,
    required String phase,
    required int cycleCount,
    required List<(String, int)> symptoms,
    required List<(String, int)> moods,
    required List<(PainLevel, int)> pains,
    required List<CycleAnomaly> anomalies,
    required String? bmiBand,
  }) {
    String top(List<(String, int)> src) => src.isEmpty
        ? tr('无记录')
        : src.take(3)
            .map((e) {
              final (label, _) = resolveSymptom(e.$1);
              return tr('{label} {days}天', {
                'label': tr(label),
                'days': e.$2,
              });
            })
            .join(tr('、'));
    final painText = pains.isEmpty
        ? tr('无记录')
        : pains
            .take(3)
            .map((e) => tr('{label} {days}天', {
                  'label': e.$1.l10nLabel,
                  'days': e.$2,
                }))
            .join(tr('、'));
    final anomalyText =
        anomalies.isEmpty ? tr('未检测到明显异常') : anomalies.map((a) => a.title).join(tr('、'));
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.pink50,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(tr('就医摘要'),
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold, color: _rose)),
          pw.SizedBox(height: 6),
          pw.Text(
              tr('· 周期概览：平均周期 {avg} 天，平均经期 {period} 天，已记录 {count} 轮，当前阶段 {phase}。',
                  {
                    'avg': averageCycle,
                    'period': averagePeriod ?? '—',
                    'count': cycleCount,
                    'phase': phase,
                  }),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.Text(tr('· 高频症状：{list}', {'list': top(symptoms)}),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.Text(tr('· 高频情绪：{list}', {'list': top(moods)}),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.Text(tr('· 痛感分布：{list}', {'list': painText}),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.Text(tr('· BMI 区间：{band}', {
                'band': bmiBand == null
                    ? tr('未设置身高 / 体重')
                    : tr(bmiBand),
              }),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.Text(tr('· 异常提醒：{list}', {'list': anomalyText}),
              style: pw.TextStyle(fontSize: 10.5, color: _ink, height: 1.5)),
          pw.SizedBox(height: 6),
          pw.Text(tr('（本报告不含 PIN、密码或 API Key，数据仅存本机）'),
              style: pw.TextStyle(fontSize: 9, color: _muted)),
        ],
      ),
    );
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
          _empty(tr('暂无记录')),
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
