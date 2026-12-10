import 'dart:convert';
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

class _Br {
  _Br(this.type, this.marks, this.items);
  final QType type;
  final int marks;
  final List<_Item> items;
}

class _Q {
  _Q(this.branches);
  final List<_Br> branches;
  int get marks => branches.fold<int>(0, (a, b) => a + b.marks);
}

/// يبني ملف PDF للامتحان: نموذج A، ونموذج B (إن طُلب)، وصفحات الإجابات (إن طُلبت).
class PdfBuilder {
  PdfBuilder(this.draft, {required this.fontPt, this.logoB64});

  final ExamDraft draft;
  final double fontPt;

  /// شعار اختياري (base64). يظهر فقط إذا فعّل المدرس خيار الشعار.
  final String? logoB64;
  pw.MemoryImage? _logo;

  late final pw.Font _regular;
  late final pw.Font _bold;

  Future<void> _loadFonts() async {
    final l = logoB64;
    if (l != null && l.isNotEmpty && draft.header.logo) {
      try {
        _logo = pw.MemoryImage(base64Decode(l));
      } catch (_) {
        _logo = null;
      }
    }
    _regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Regular.ttf'));
    _bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
  }

  /// ترتيب الأسئلة للنموذج. النموذج A بالترتيب الأصلي، والنموذج B مخلوط بشكل ثابت.
  List<_Q> _questions(bool shuffled) {
    final rnd = Random(draft.id.hashCode ^ 0x5bd1e995);
    final out = <_Q>[];
    for (final q in draft.questions) {
      final brs = <_Br>[];
      for (final b in q.branches) {
        final qs = List<Question>.of(b.picked);
        if (shuffled) qs.shuffle(rnd);
        final items = <_Item>[];
        for (final item in qs) {
          if (item.type != QType.mcq || item.options.isEmpty || !shuffled) {
            items.add(_Item(item, item.options, item.correct));
          } else {
            final idx = List<int>.generate(item.options.length, (k) => k)
              ..shuffle(rnd);
            items.add(_Item(
              item,
              idx.map((k) => item.options[k]).toList(),
              idx.indexOf(item.correct),
            ));
          }
        }
        brs.add(_Br(b.type, b.marks, items));
      }
      out.add(_Q(brs));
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
    doc.addPage(_examPage(_questions(false), draft.twoModels ? 'نموذج A' : ''));
    if (draft.twoModels) {
      doc.addPage(_examPage(_questions(true), 'نموذج B'));
    }
    if (draft.withAnswers) {
      doc.addPage(_answersPage(_questions(false),
          modelLabel: draft.twoModels ? 'نموذج A' : ''));
      if (draft.twoModels) {
        doc.addPage(_answersPage(_questions(true), modelLabel: 'نموذج B'));
      }
    }
    return doc.save();
  }

  // ------------------------------------------------------------------ pages

  pw.MultiPage _examPage(List<_Q> questions, String modelLabel) {
    final h = draft.header;
    final base = pw.TextStyle(fontSize: fontPt, lineSpacing: 2);
    final titleSize = fontPt + const [3.0, 5.0, 7.0][h.scale.clamp(0, 2).toInt()];
    final head = _headerBlock(modelLabel);
    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      margin: const pw.EdgeInsets.fromLTRB(36, 24, 36, 28),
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
                  pw.Text(
                      draft.titleText +
                          (modelLabel.isEmpty ? '' : ' · $modelLabel'),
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
        if (head != null)
          head
        else ...[
          if (modelLabel.isNotEmpty)
            pw.Align(alignment: pw.Alignment.centerLeft, child: _modelBox(modelLabel)),
          if (h.title)
            pw.Center(
              child: pw.Text(draft.titleText,
                  style: pw.TextStyle(fontSize: titleSize, font: _bold)),
            ),
        ],
        if (h.instruction && h.note.trim().isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 3),
            child: pw.Center(
              child: pw.Text(h.note.trim(),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: fontPt - 2)),
            ),
          ),
        pw.SizedBox(height: 4),
        ...List.generate(
            questions.length, (i) => _questionBlock(i, questions[i], base)),
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text('انتهت الأسئلة · مع تمنياتنا لكم بالتوفيق',
              style: pw.TextStyle(fontSize: fontPt - 1, font: _bold)),
        ),
      ],
    );
  }

  pw.Widget _modelBox(String label) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Text(label, style: pw.TextStyle(fontSize: 10.5, font: _bold)),
      );

  /// ترويسة مضغوطة (أقل من نحو 15% من الصفحة) من ثلاثة أعمدة فوق خط واحد:
  /// يمين: الجهة والمديرية والمدرسة. وسط: الشعار ونوع الامتحان ونموذج A/B.
  /// يسار: المادة والصف والزمن والدرجة. وتحتها سطر اسم الطالب والشعبة والتاريخ.
  /// كل جزء اختياري، والأجزاء المحذوفة لا تترك فراغاً.
  pw.Widget? _headerBlock(String modelLabel) {
    final h = draft.header;
    if (!h.show) return null;
    final size = const [9.0, 10.5, 12.0][h.scale.clamp(0, 2).toInt()];
    final st = pw.TextStyle(fontSize: size, font: _bold);
    pw.Widget line(String s, pw.TextAlign a) =>
        pw.Text(s, style: st, textAlign: a);

    final right = <String>[
      if (h.ministry && draft.ministry.trim().isNotEmpty) draft.ministry.trim(),
      if (h.directorate && draft.directorate.trim().isNotEmpty)
        draft.directorate.trim(),
      if (h.school && draft.school.trim().isNotEmpty) draft.school.trim(),
    ];
    final left = <String>[
      if (h.subject) 'المادة: ${draft.subject}',
      if (h.grade) 'الصف: ${draft.grade}',
      if (h.time) 'الزمن: ${_ar(draft.minutes)} دقيقة',
      if (h.marks) 'الدرجة: ${_ar(draft.totalMarks)}',
    ];
    final title = h.title ? draft.titleText.trim() : '';
    final center = <pw.Widget>[
      if (_logo != null)
        pw.SizedBox(
            width: 46,
            height: 46,
            child: pw.Image(_logo!, fit: pw.BoxFit.contain)),
      if (title.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2),
          child: line(title, pw.TextAlign.center),
        ),
      if (modelLabel.isNotEmpty)
        pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: _modelBox(modelLabel)),
    ];

    final rows = <pw.Widget>[];
    if (right.isNotEmpty || left.isNotEmpty || center.isNotEmpty) {
      rows.add(pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 3,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                for (final s in right)
                  pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 1.5),
                      child: line(s, pw.TextAlign.right)),
              ],
            ),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: center,
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                for (final s in left)
                  pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 1.5),
                      child: line(s, pw.TextAlign.left)),
              ],
            ),
          ),
        ],
      ));
    }
    final student = <String>[
      if (h.studentName) 'اسم الطالب: ............................................',
      if (h.section) 'الشعبة: ........',
      if (h.date) 'التاريخ: ....../....../......',
    ];
    if (student.isNotEmpty) {
      if (rows.isNotEmpty) rows.add(pw.SizedBox(height: 3));
      rows.add(pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [for (final s in student) line(s, pw.TextAlign.right)],
      ));
    }
    if (rows.isEmpty) return null;
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(width: 1.4)),
      ),
      child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: rows),
    );
  }

  pw.Widget _bar(String title, int marks, {bool sub = false}) {
    return pw.Container(
      margin: pw.EdgeInsets.only(top: sub ? 4 : 8, bottom: 3),
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: pw.BoxDecoration(
        color: sub ? null : PdfColor.fromHex('#EEF2F1'),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(title,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                    fontSize: sub ? fontPt : fontPt + 0.5, font: _bold)),
          ),
          pw.Text(marksLabel(marks),
              style: pw.TextStyle(fontSize: fontPt - 1.5)),
        ],
      ),
    );
  }

  pw.Widget _questionBlock(int index, _Q q, pw.TextStyle base) {
    final children = <pw.Widget>[];
    if (q.branches.length == 1) {
      final b = q.branches.first;
      children.add(_bar(
          'س${_ar(index + 1)}: ${b.type.instruction(b.items.length)}', b.marks));
      children.addAll(_branchItems(b, base));
    } else {
      children.add(_bar('س${_ar(index + 1)}:', q.marks));
      for (var bi = 0; bi < q.branches.length; bi++) {
        final b = q.branches[bi];
        children.add(_bar(
            '${branchLetter(bi)}) ${b.type.instruction(b.items.length)}',
            b.marks,
            sub: true));
        children.addAll(_branchItems(b, base));
      }
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: children,
    );
  }

  List<pw.Widget> _branchItems(_Br b, pw.TextStyle base) {
    if (b.items.isEmpty) {
      return [pw.Text('(لم تُكتب أسئلة لهذا الفرع)', style: base)];
    }
    return [
      for (var k = 0; k < b.items.length; k++)
        _itemBlock(k + 1, b.type, b.items[k], base),
    ];
  }

  pw.Widget _itemBlock(int n, QType type, _Item it, pw.TextStyle base) {
    final num = '${_ar(n)}- ';
    const pad = pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2);
    switch (type) {
      case QType.mcq:
        final opts = <pw.Widget>[];
        for (var i = 0; i < it.options.length; i++) {
          opts.add(pw.Text(
              '${_optionLetters[i % _optionLetters.length]}- ${it.options[i]}',
              style: base));
        }
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text('$num${it.q.text}',
                  style: base, textAlign: pw.TextAlign.right),
              pw.Padding(
                padding: const pw.EdgeInsets.only(right: 14, top: 1),
                child: pw.Wrap(spacing: 22, runSpacing: 1, children: opts),
              ),
            ],
          ),
        );
      case QType.trueFalse:
        return pw.Padding(
          padding: pad,
          child: pw.Text('$num${it.q.text}   ( ................ )',
              style: base, textAlign: pw.TextAlign.right),
        );
      case QType.fillBlank:
        return pw.Padding(
          padding: pad,
          child: pw.Text('$num${it.q.text}',
              style: base, textAlign: pw.TextAlign.right),
        );
      case QType.explain:
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text('$num${it.q.text}',
                  style: base, textAlign: pw.TextAlign.right),
              pw.SizedBox(height: fontPt * 2.2),
            ],
          ),
        );
      case QType.problem:
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text('$num${it.q.text}',
                  style: base, textAlign: pw.TextAlign.right),
              pw.SizedBox(height: fontPt * 4.5),
            ],
          ),
        );
    }
  }

  pw.MultiPage _answersPage(List<_Q> questions, {String modelLabel = ''}) {
    final base = pw.TextStyle(fontSize: fontPt - 0.5, lineSpacing: 2);
    final children = <pw.Widget>[
      pw.Center(
        child: pw.Text(
          'الإجابات النموذجية · ${draft.titleText}${modelLabel.isEmpty ? '' : ' · $modelLabel'}',
          style: pw.TextStyle(fontSize: fontPt + 3, font: _bold),
        ),
      ),
      pw.Center(
        child: pw.Text('${draft.subject} · ${draft.grade} · للمدرس فقط',
            style: pw.TextStyle(fontSize: fontPt - 1)),
      ),
      pw.SizedBox(height: 8),
    ];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      children.add(pw.Container(
        margin: const pw.EdgeInsets.only(top: 8, bottom: 3),
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        color: PdfColor.fromHex('#EEF2F1'),
        child: pw.Text('س${_ar(i + 1)} (${marksLabel(q.marks)})',
            style: pw.TextStyle(fontSize: fontPt, font: _bold)),
      ));
      for (var bi = 0; bi < q.branches.length; bi++) {
        final b = q.branches[bi];
        if (q.branches.length > 1) {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 3, 6, 1),
            child: pw.Text(
                '${branchLetter(bi)}) ${b.type.label} (${marksLabel(b.marks)})',
                style: pw.TextStyle(fontSize: fontPt - 0.5, font: _bold)),
          ));
        } else {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 1, 6, 1),
            child: pw.Text(b.type.label,
                style: pw.TextStyle(fontSize: fontPt - 1.5)),
          ));
        }
        for (var k = 0; k < b.items.length; k++) {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: pw.Text('${_ar(k + 1)}- ${_answerText(b.type, b.items[k])}',
                style: base),
          ));
        }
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

  static String _ar(int n) => n.toString().split('').map((c) {
        final d = int.tryParse(c);
        return d == null ? c : _arabicDigits[d];
      }).join();
}
