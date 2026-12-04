import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../i18n.dart';
import 'store.dart';

/// Country calling codes by currency (used when a phone number has no country code)
const _dial = {
  'PKR': '92', 'INR': '91', 'BDT': '880', 'AED': '971', 'SAR': '966', 'QAR': '974', 'KWD': '965', 'OMR': '968', 'BHD': '973',
  'GBP': '44', 'USD': '1', 'CAD': '1', 'AUD': '61', 'EUR': '49', 'TRY': '90', 'MYR': '60', 'AFN': '93', 'NPR': '977',
  'LKR': '94', 'EGP': '20', 'NGN': '234', 'KES': '254', 'ZAR': '27', 'IDR': '62', 'PHP': '63', 'CNY': '86', 'JPY': '81',
};

String intlPhone(String phone) {
  var d = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (d.startsWith('+')) return d.substring(1);
  if (d.startsWith('00')) return d.substring(2);
  final cc = _dial[Store.I.cur.code] ?? '';
  if (d.startsWith('0')) return '$cc${d.substring(1)}';
  return d;
}

String reminderText(Party p) {
  final s = Store.I;
  final bal = s.balanceOf(p.id);
  final biz = s.biz?.name ?? 'Kredo';
  final t = bal > 0
      ? tr('Hello {name}, this is a friendly reminder from {biz}. Your balance of {amount} is due. Please pay at your earliest convenience. Thank you!')
      : tr('Hello {name}, this is {biz}. As per our records, the balance between us is {amount}. Thank you!');
  return t.replaceAll('{name}', p.name).replaceAll('{biz}', biz).replaceAll('{amount}', s.money(bal));
}

Future<bool> _open(Uri u) async {
  try {
    return await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<void> remindWhatsApp(Party p) async {
  final text = reminderText(p);
  if (p.phone.trim().isNotEmpty) {
    final ok = await _open(Uri.parse('https://wa.me/${intlPhone(p.phone)}?text=${Uri.encodeComponent(text)}'));
    if (ok) return;
  }
  await Share.share(text);
}

Future<void> remindSms(Party p) async {
  final text = reminderText(p);
  final ok = await _open(Uri(scheme: 'sms', path: p.phone.trim(), queryParameters: {'body': text}));
  if (!ok) await Share.share(text);
}

Future<bool> callParty(Party p) => _open(Uri(scheme: 'tel', path: p.phone.trim()));

// ───────────────────────── PDF ─────────────────────────

Future<(pw.Font, pw.Font)> _fonts() async {
  final r = await rootBundle.load('assets/fonts/Poppins-Regular.ttf');
  final b = await rootBundle.load('assets/fonts/Poppins-Bold.ttf');
  return (pw.Font.ttf(r), pw.Font.ttf(b));
}

const _green = PdfColor.fromInt(0xFF0E6B5C);
const _red = PdfColor.fromInt(0xFFE5484D);
const _gold = PdfColor.fromInt(0xFFF4B740);
const _soft = PdfColor.fromInt(0xFFF6F1E8);

pw.Widget _brand(String title, String subtitle, pw.Font bold) => pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: const pw.BoxDecoration(color: _green, borderRadius: pw.BorderRadius.all(pw.Radius.circular(14))),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(Store.I.biz?.name ?? 'Kredo', style: pw.TextStyle(font: bold, color: PdfColors.white, fontSize: 18)),
            if ((Store.I.biz?.phone ?? '').isNotEmpty)
              pw.Text(Store.I.biz!.phone, style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
          ]),
        ),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text(title, style: pw.TextStyle(font: bold, color: _gold, fontSize: 14)),
          pw.Text(subtitle, style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
        ]),
      ]),
    );

pw.Widget _footer(pw.Context c) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text('Made with Kredo · Developed by Israr', style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 8)),
      pw.Text('${c.pageNumber} / ${c.pagesCount}', style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 8)),
    ]);

Future<File> _savePdf(pw.Document doc, String name) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$name.pdf');
  await f.writeAsBytes(await doc.save());
  return f;
}

String _safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');

/// Ledger statement of one party
Future<void> sharePartyStatement(Party p) async {
  final s = Store.I;
  final (reg, bold) = await _fonts();
  final es = s.entriesOf(p.id);
  final df = DateFormat('dd MMM yyyy');
  var run = 0.0;
  final rows = <List<String>>[];
  for (final e in es) {
    run += e.signed;
    rows.add([
      df.format(e.date),
      e.note,
      e.gave ? s.money(e.amount) : '',
      e.gave ? '' : s.money(e.amount),
      s.money(run, sign: true),
    ]);
  }
  final gave = es.where((e) => e.gave).fold(0.0, (a, e) => a + e.amount);
  final got = es.where((e) => !e.gave).fold(0.0, (a, e) => a + e.amount);
  final bal = s.balanceOf(p.id);
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: reg, bold: bold));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: _footer,
    build: (c) => [
      _brand(tr('Account statement'), df.format(DateTime.now()), bold),
      pw.SizedBox(height: 16),
      pw.Row(children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(p.name, style: pw.TextStyle(font: bold, fontSize: 16)),
            if (p.phone.isNotEmpty) pw.Text(p.phone, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10)),
          ]),
        ),
        _box(tr('Balance'), s.money(bal), bal >= 0 ? _green : _red, bold),
      ]),
      pw.SizedBox(height: 10),
      pw.Row(children: [
        pw.Expanded(child: _box(tr('Total you gave'), s.money(gave), _red, bold)),
        pw.SizedBox(width: 10),
        pw.Expanded(child: _box(tr('Total you got'), s.money(got), _green, bold)),
      ]),
      pw.SizedBox(height: 16),
      pw.TableHelper.fromTextArray(
        headers: [tr('Date'), tr('Note'), tr('You gave'), tr('You got'), tr('Balance')],
        data: rows,
        headerStyle: pw.TextStyle(font: bold, color: PdfColors.white, fontSize: 9),
        headerDecoration: const pw.BoxDecoration(color: _green),
        cellStyle: const pw.TextStyle(fontSize: 9),
        oddRowDecoration: const pw.BoxDecoration(color: _soft),
        cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft, 2: pw.Alignment.centerRight, 3: pw.Alignment.centerRight, 4: pw.Alignment.centerRight},
        columnWidths: {0: const pw.FixedColumnWidth(70), 1: const pw.FlexColumnWidth(2), 2: const pw.FlexColumnWidth(1.2), 3: const pw.FlexColumnWidth(1.2), 4: const pw.FlexColumnWidth(1.3)},
      ),
    ],
  ));
  final f = await _savePdf(doc, 'Statement_${_safe(p.name)}');
  await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')], text: '${tr('Account statement')} · ${p.name}');
}

pw.Widget _box(String label, String value, PdfColor c, pw.Font bold) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: c, width: 1), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10))),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 9)),
        pw.Text(value, style: pw.TextStyle(font: bold, color: c, fontSize: 13)),
      ]),
    );

/// Business report: every party with its balance + totals for the period
Future<void> shareBusinessReport(DateTime from, DateTime to, String periodLabel) async {
  final s = Store.I;
  final (reg, bold) = await _fonts();
  final df = DateFormat('dd MMM yyyy');
  final inRange = s.entries.where((e) => !e.date.isBefore(from) && !e.date.isAfter(to)).toList();
  final gave = inRange.where((e) => e.gave).fold(0.0, (a, e) => a + e.amount);
  final got = inRange.where((e) => !e.gave).fold(0.0, (a, e) => a + e.amount);
  final parties = s.parties..sort((a, b) => s.balanceOf(b.id).compareTo(s.balanceOf(a.id)));
  final rows = [
    for (final p in parties)
      [
        p.name,
        p.type == PartyType.customer ? tr('Customer') : tr('Supplier'),
        p.phone,
        s.balanceOf(p.id) > 0 ? s.money(s.balanceOf(p.id)) : '',
        s.balanceOf(p.id) < 0 ? s.money(s.balanceOf(p.id)) : '',
      ]
  ];
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: reg, bold: bold));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: _footer,
    build: (c) => [
      _brand(tr('Business report'), '$periodLabel · ${df.format(from)} - ${df.format(to)}', bold),
      pw.SizedBox(height: 16),
      pw.Row(children: [
        pw.Expanded(child: _box(tr('You will get'), s.money(s.totalGet()), _green, bold)),
        pw.SizedBox(width: 8),
        pw.Expanded(child: _box(tr('You will give'), s.money(s.totalGive()), _red, bold)),
        pw.SizedBox(width: 8),
        pw.Expanded(child: _box(tr('Cash in hand'), s.money(s.cashInHand, sign: true), _green, bold)),
      ]),
      pw.SizedBox(height: 8),
      pw.Row(children: [
        pw.Expanded(child: _box('${tr('You gave')} ($periodLabel)', s.money(gave), _red, bold)),
        pw.SizedBox(width: 8),
        pw.Expanded(child: _box('${tr('You got')} ($periodLabel)', s.money(got), _green, bold)),
        pw.SizedBox(width: 8),
        pw.Expanded(child: _box(tr('Entries'), '${inRange.length}', _green, bold)),
      ]),
      pw.SizedBox(height: 16),
      pw.TableHelper.fromTextArray(
        headers: [tr('Name'), tr('Type'), tr('Phone'), tr('You will get'), tr('You will give')],
        data: rows,
        headerStyle: pw.TextStyle(font: bold, color: PdfColors.white, fontSize: 9),
        headerDecoration: const pw.BoxDecoration(color: _green),
        cellStyle: const pw.TextStyle(fontSize: 9),
        oddRowDecoration: const pw.BoxDecoration(color: _soft),
        cellAlignments: {3: pw.Alignment.centerRight, 4: pw.Alignment.centerRight},
      ),
    ],
  ));
  final f = await _savePdf(doc, 'Kredo_Report_${DateFormat('yyyyMMdd').format(DateTime.now())}');
  await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')], text: tr('Business report'));
}

// ───────────────────────── Backup ─────────────────────────

Future<void> shareBackup() async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/Kredo_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json');
  await f.writeAsString(const JsonEncoder.withIndent(' ').convert(Store.I.exportAll()));
  await Share.shareXFiles([XFile(f.path, mimeType: 'application/json')], text: tr('Kredo backup file. Keep it safe.'));
}
