import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'models.dart';
import 'util.dart';

const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
const _optionLetters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];

/// عنصر مرتب داخل نموذج الامتحان: السؤال ومعه خياراته بالترتيب النهائي.
class _Item {
  _Item(this.q, this.options, this.correct);
  final Question q;
  final List<String> options;
  final int correct;
}

class _Section {
  _Section(this.type, this.marks, this.items);
  final QType type;
  final int marks;
  final List<_Item> items;
}

/// يبني ملف PDF للامتحان: نموذج A، ونموذج B (إن طُلب)، وصفحة الإجابات (إن طُلبت).
class PdfBuilder {
  PdfBuilder(this.draft, {required this.fontPt});

  final ExamDraft draft;
  final double fontPt;

  late final pw.Font _regular;
  late final pw.Font _bold;

  Future<void> _loadFonts() async {
    _regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Regular.ttf'));
    _bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
  }

  /// ترتيب الأسئلة للنموذج. النموذج A بالترتيب الأصلي، والنموذج B مخلوط بشكل ثابت.
  List<_Section> _sections(bool shuffled) {
    final rnd = Random(draft.id.hashCode ^ 0x5bd1e995);
    final out = <_Section>[];
    for (var i = 0; i < draft.count; i++) {
      var qs = List<Question>.of(draft.picked[i]);
      if (shuffled) qs.shuffle(rnd);
      final items = qs.map((q) {
        if (q.type != QType.mcq || q.options.isEmpty) {
          return _Item(q, q.options, q.correct);
        }
        if (!shuffled) return _Item(q, q.options, q.correct);
        final idx = List<int>.generate(q.options.length, (k) => k)
          ..shuffle(rnd);
        return _Item(
          q,
          idx.map((k) => q.options[k]).toList(),
          idx.indexOf(q.correct),
        );
      }).toList();
      out.add(_Section(draft.types[i], draft.marks[i], items));
    }
    return out;
  }

  Future<Uint8List> build() async {
    await _loadFonts();
    final doc = pw.Document(
      title: draft.titleText,
      author: draft.school,
      theme: pw.ThemeData.withFont(base: _regular, bold: _bold),
    );
    doc.addPage(_examPage(_sections(false), draft.twoModels ? 'نموذج A' : ''));
    if (draft.twoModels) {
      doc.addPage(_examPage(_sections(true), 'نموذج B'));
    }
    if (draft.withAnswers) {
      doc.addPage(_answersPage(_sections(false)));
      if (draft.twoModels) {
        doc.addPage(_answersPage(_sections(true), modelLabel: 'نموذج B'));
      }
    }
    return doc.save();
  }

  // ------------------------------------------------------------------ pages

  pw.MultiPage _examPage(List<_Section> sections, String modelLabel) {
    final base = pw.TextStyle(fontSize: fontPt, lineSpacing: 2);
    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      maxPages: 40,
      header: (ctx) => ctx.pageNumber == 1
          ? pw.SizedBox()
          : pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 4),
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(width: 0.6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('${draft.subject} · ${draft.grade}',
                      style: pw.TextStyle(fontSize: 10, font: _bold)),
                  pw.Text(draft.titleText + (modelLabel.isEmpty ? '' : ' · $modelLabel'),
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text('صفحة ${_ar(ctx.pageNumber)} من ${_ar(ctx.pagesCount)}',
              style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
      build: (ctx) => [
        _headerBlock(modelLabel),
        pw.SizedBox(height: 6),
        pw.Center(
          child: pw.Text(draft.titleText,
              style: pw.TextStyle(fontSize: fontPt + 5, font: _bold)),
        ),
        pw.Center(
          child: pw.Text('أجب عن جميع الأسئلة الآتية.',
              style: pw.TextStyle(fontSize: fontPt - 1)),
        ),
        pw.SizedBox(height: 8),
        ...List.generate(sections.length, (i) => _sectionBlock(i, sections[i], base)),
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text('انتهت الأسئلة · مع تمنياتنا لكم بالتوفيق',
              style: pw.TextStyle(fontSize: fontPt - 1, font: _bold)),
        ),
      ],
    );
  }

  pw.Widget _headerBlock(String modelLabel) {
    final small = pw.TextStyle(fontSize: 11, font: _bold);
    pw.Widget col(List<String> lines) => pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: lines
                .where((l) => l.trim().isNotEmpty)
                .map((l) => pw.Text(l, style: small))
                .toList(),
          ),
        );
    return pw.Column(children: [
      pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(width: 1.6)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            col([
              draft.ministry,
              draft.directorate.isEmpty ? '' : 'مديرية ${draft.directorate}',
              draft.school,
              modelLabel,
            ]),
            pw.SizedBox(width: 10),
            col([
              'المادة: ${draft.subject}',
              'الصف: ${draft.grade}',
              'الزمن: ${_ar(draft.minutes)} دقيقة',
              'الدرجة: ${_ar(draft.totalMarks)}',
            ]),
          ],
        ),
      ),
      pw.SizedBox(height: 8),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('اسم الطالب: ........................................',
              style: small),
          pw.Text('الشعبة: ..........', style: small),
          pw.Text('التاريخ: ....../....../......', style: small),
        ],
      ),
    ]);
  }

  pw.Widget _sectionBlock(int index, _Section s, pw.TextStyle base) {
    final title = 'س${_ar(index + 1)}: ${s.type.instruction(s.items.length)}';
    final children = <pw.Widget>[
      pw.Container(
        margin: const pw.EdgeInsets.only(top: 8, bottom: 3),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#EEF2F1'),
          borderRadius: pw.BorderRadius.circular(3),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(title,
                  style: pw.TextStyle(fontSize: fontPt + 0.5, font: _bold)),
            ),
            pw.Text(marksLabel(s.marks),
                style: pw.TextStyle(fontSize: fontPt - 1.5)),
          ],
        ),
      ),
    ];
    for (var k = 0; k < s.items.length; k++) {
      children.add(_itemBlock(k + 1, s.type, s.items[k], base));
    }
    if (s.items.isEmpty) {
      children.add(pw.Text('(لم تُختر أسئلة لهذا السؤال)', style: base));
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: children,
    );
  }

  pw.Widget _itemBlock(int n, QType type, _Item it, pw.TextStyle base) {
    final num = '${_ar(n)}- ';
    switch (type) {
      case QType.mcq:
        final opts = <pw.Widget>[];
        for (var i = 0; i < it.options.length; i++) {
          opts.add(pw.Text('${_optionLetters[i % _optionLetters.length]}- ${it.options[i]}',
              style: base));
        }
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('$num${it.q.text}', style: base),
              pw.Padding(
                padding: const pw.EdgeInsets.only(right: 14, top: 1),
                child: pw.Wrap(spacing: 22, runSpacing: 1, children: opts),
              ),
            ],
          ),
        );
      case QType.trueFalse:
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: pw.Text('$num${it.q.text}   ( ................ )', style: base),
        );
      case QType.fillBlank:
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: pw.Text('$num${it.q.text}', style: base),
        );
      case QType.explain:
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('$num${it.q.text}', style: base),
              pw.SizedBox(height: fontPt * 2.2),
            ],
          ),
        );
      case QType.problem:
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('$num${it.q.text}', style: base),
              pw.SizedBox(height: fontPt * 4.5),
            ],
          ),
        );
    }
  }

  pw.MultiPage _answersPage(List<_Section> sections, {String modelLabel = ''}) {
    final base = pw.TextStyle(fontSize: fontPt - 0.5, lineSpacing: 2);
    final children = <pw.Widget>[
      pw.Center(
        child: pw.Text(
          'الإجابات النموذجية · ${draft.titleText}${modelLabel.isEmpty ? (draft.twoModels ? ' · نموذج A' : '') : ' · $modelLabel'}',
          style: pw.TextStyle(fontSize: fontPt + 3, font: _bold),
        ),
      ),
      pw.Center(
        child: pw.Text('${draft.subject} · ${draft.grade} · للمدرس فقط',
            style: pw.TextStyle(fontSize: fontPt - 1)),
      ),
      pw.SizedBox(height: 8),
    ];
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      children.add(pw.Container(
        margin: const pw.EdgeInsets.only(top: 8, bottom: 3),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        color: PdfColor.fromHex('#EEF2F1'),
        child: pw.Text(
            'س${_ar(i + 1)} (${marksLabel(s.marks)}): ${s.type.label}',
            style: pw.TextStyle(fontSize: fontPt, font: _bold)),
      ));
      for (var k = 0; k < s.items.length; k++) {
        children.add(pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          child: pw.Text('${_ar(k + 1)}- ${_answerText(s.type, s.items[k])}',
              style: base),
        ));
      }
    }
    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      maxPages: 20,
      build: (ctx) => children,
    );
  }

  String _answerText(QType type, _Item it) {
    switch (type) {
      case QType.mcq:
        if (it.options.isEmpty) return '—';
        final c = it.correct.clamp(0, it.options.length - 1).toInt();
        return '${_optionLetters[c % _optionLetters.length]}- ${it.options[c]}';
      default:
        return it.q.answer.isEmpty ? '—' : it.q.answer;
    }
  }

  static String _ar(int n) =>
      n.toString().split('').map((c) {
        final d = int.tryParse(c);
        return d == null ? c : _arabicDigits[d];
      }).join();
}
