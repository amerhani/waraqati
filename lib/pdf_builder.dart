import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'mathfmt.dart';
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
  _Br(this.type, this.marks, this.items,
      {this.instruction = '', this.words = '', this.lines = 0});
  final QType type;
  final int marks;
  final List<_Item> items;
  final String instruction;
  final String words;
  final int lines;
}

class _Q {
  _Q(this.branches, [this.title = '']);
  final List<_Br> branches;
  final String title;
  int get marks => branches.fold<int>(0, (a, b) => a + b.marks);
}

/// يبني ملف PDF للامتحان: نموذج A، ونموذج B (إن طُلب)، وصفحات الإجابات (إن طُلبت).
class PdfBuilder {
  PdfBuilder(this.draft,
      {required this.fontPt, this.logoB64, this.fitted = false});

  /// true عندما حُسب الخط مسبقاً ولا حاجة لإعادة القياس.
  final bool fitted;

  final ExamDraft draft;
  final double fontPt;

  /// شعار اختياري (base64). يظهر فقط إذا فعّل المدرس خيار الشعار.
  final String? logoB64;
  pw.MemoryImage? _logo;

  bool get en => draft.isEn;

  static final _arabicChars = RegExp(r'[\u0600-\u06FF\u0750-\u077F]');

  /// نص بحسب لغته: ما فيه حروف عربية يُرسم من اليمين، وغيره من اليسار.
  /// (في الورقة الإنكليزية يظهر العربي معكوساً إن لم نحدد اتجاهه.)
  pw.Widget _t(String s, {pw.TextStyle? style, pw.TextAlign? textAlign}) {
    final ar = _arabicChars.hasMatch(s);
    return pw.Text(
      s,
      style: style,
      textAlign: textAlign,
      textDirection: ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
    );
  }
  pw.TextAlign get _al => en ? pw.TextAlign.left : pw.TextAlign.right;
  pw.TextAlign get _alEnd => en ? pw.TextAlign.right : pw.TextAlign.left;
  pw.TextDirection get _dir => en ? pw.TextDirection.ltr : pw.TextDirection.rtl;

  String _marks(int m) {
    if (!en) return marksLabel(m);
    return m == 1 ? '1 mark' : '$m marks';
  }

  String _letter(int i) =>
      en ? 'ABCDEF'[i % 6] : branchLetter(i);

  String _typeLabel(QType t) => en ? t.labelEn : t.label;

  String get _title {
    if (draft.customTitle.trim().isNotEmpty) return draft.customTitle.trim();
    if (!en) return draft.titleText;
    switch (draft.kind) {
      case 'يومي':
        return 'Daily Quiz';
      case 'ملزمة':
        return 'Handout';
      case 'نصف السنة':
        return 'Mid-Year Exam';
      case 'نهائي':
        return 'Final Exam';
      default:
        return 'Monthly Exam';
    }
  }

  static const _gradesEn = {
    'الأول متوسط': 'First Intermediate',
    'الثاني متوسط': 'Second Intermediate',
    'الثالث متوسط': 'Third Intermediate',
    'الرابع إعدادي': 'Fourth Preparatory',
    'الخامس إعدادي': 'Fifth Preparatory',
    'السادس إعدادي': 'Sixth Preparatory',
  };

  String get _grade => en ? (_gradesEn[draft.grade] ?? draft.grade) : draft.grade;

  String _known(String v) {
    if (!en) return v;
    switch (v.trim()) {
      case 'وزارة التربية':
        return 'Ministry of Education';
      case 'مديرية تربية البصرة':
      case 'المديرية العامة لتربية البصرة':
        return 'General Directorate of Education in Basra';
      default:
        return v.trim();
    }
  }

  late final pw.Font _regular;
  late final pw.Font _symbols;
  late final pw.Font _symbolsBold;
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
    // خط احتياطي للرموز الرياضية التي لا يحتويها خط القاهرة.
    _symbols = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    _symbolsBold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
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
        brs.add(_Br(b.type, b.marks, items,
            instruction: b.instruction.trim(),
            words: b.words.trim(),
            lines: draft.answerOnPaper ? b.lineCount : 0));
      }
      out.add(_Q(brs, q.title.trim()));
    }
    return out;
  }

  /// عدد صفحات الورقة الأولى فقط (للتحقق من أنها تتسع في صفحة).
  Future<int> _countExamPages() async {
    await _loadFonts();
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: _regular,
        bold: _bold,
        fontFallback: [_symbols, _symbolsBold],
      ),
    );
    doc.addPage(_examPage(_questions(draft.model == 'B'), draft.twoModels ? 'A' : draft.model));
    final bytes = await doc.save();
    final s = String.fromCharCodes(bytes);
    return RegExp(r'/Type\s*/Page(?![s\w])').allMatches(s).length;
  }

  Future<Uint8List> build() async {
    if (draft.fitOnePage && !fitted) {
      // نصغّر الخط نصف نقطة في كل مرة حتى تتسع الورقة (نموذج واحد) في صفحة.
      var fp = fontPt;
      while (fp > 8.0) {
        final n = await PdfBuilder(draft, fontPt: fp, logoB64: logoB64)
            ._countExamPages();
        if (n <= 1) break;
        fp -= 0.5;
      }
      if (fp != fontPt) {
        return PdfBuilder(draft, fontPt: fp, logoB64: logoB64, fitted: true)
            .build();
      }
    }
    await _loadFonts();
    final doc = pw.Document(
      title: _title,
      author: draft.school,
      theme: pw.ThemeData.withFont(
        base: _regular,
        bold: _bold,
        fontFallback: [_symbols, _symbolsBold],
      ),
    );
    if (draft.twoModels) {
      doc.addPage(_examPage(_questions(false), 'A'));
      doc.addPage(_examPage(_questions(true), 'B'));
    } else {
      // نموذج واحد: A بالترتيب الأصلي أو B بترتيب مخلوط، وتظهر علامته على الورقة.
      doc.addPage(_examPage(_questions(draft.model == 'B'), draft.model));
    }
    if (draft.withAnswers) {
      if (draft.twoModels) {
        doc.addPage(_answersPage(_questions(false), modelLabel: 'A'));
        doc.addPage(_answersPage(_questions(true), modelLabel: 'B'));
      } else {
        doc.addPage(_answersPage(_questions(draft.model == 'B'),
            modelLabel: draft.model));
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
      textDirection: _dir,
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
                  _t('${draft.subject} · $_grade',
                      style: pw.TextStyle(fontSize: 10, font: _bold)),
                  _t(
                      _title +
                          (modelLabel.isEmpty ? '' : ' · $modelLabel'),
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          _t(
              en
                  ? 'Page ${ctx.pageNumber} of ${ctx.pagesCount}'
                  : 'صفحة ${_n(ctx.pageNumber)} من ${_n(ctx.pagesCount)}',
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
              child: _t(_title,
                  style: pw.TextStyle(fontSize: titleSize, font: _bold)),
            ),
        ],
        if (h.instruction && h.note.trim().isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 3),
            child: pw.Center(
              child: _t(h.note.trim(),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: fontPt - 2)),
            ),
          ),
        pw.SizedBox(height: 4),
        ...List.generate(
            questions.length, (i) => _questionBlock(i, questions[i], base)),
        pw.SizedBox(height: 10),
        pw.Center(
          child: _t(
              en
                  ? '~ Do your best, and success will follow ~'
                  : 'انتهت الأسئلة · مع تمنياتنا لكم بالنجاح والتوفيق',
              style: pw.TextStyle(fontSize: fontPt - 1, font: _bold)),
        ),
        if (_signatures() != null) ...[
          pw.SizedBox(height: 14),
          _signatures()!,
        ],
      ],
    );
  }

  /// أسماء مدرس المادة ومدير المدرسة أسفل الورقة (إن كُتبت وفُعّلت).
  pw.Widget? _signatures() {
    final h = draft.header;
    final t = h.teacher ? draft.teacherName.trim() : '';
    final pr = h.principal ? draft.principalName.trim() : '';
    if (t.isEmpty && pr.isEmpty) return null;
    final st = pw.TextStyle(fontSize: fontPt - 1, font: _bold);
    pw.Widget col(String label, String name) => pw.Column(
          children: [
            _t(label, style: st),
            pw.SizedBox(height: 2),
            _t(name, style: pw.TextStyle(fontSize: fontPt - 1)),
          ],
        );
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
      children: [
        if (t.isNotEmpty) col(en ? 'Prepared by' : 'مدرس المادة', t),
        if (pr.isNotEmpty) col(en ? 'School principal' : 'مدير المدرسة', pr),
      ],
    );
  }

  /// نص عادي، أو نص فيه كسور وجذور وأسس يُرسم بعناصر مرتبة.
  pw.Widget _rich(String s, pw.TextStyle st) {
    if (!hasMath(s)) {
      return _t(s, style: st, textAlign: _al);
    }
    return pw.Wrap(
      spacing: 3,
      runSpacing: 2,
      crossAxisAlignment: pw.WrapCrossAlignment.center,
      children: _mathKids(parseMath(s), st),
    );
  }

  List<pw.Widget> _mathKids(List<MNode> nodes, pw.TextStyle st) {
    final fs = st.fontSize ?? fontPt;
    pw.TextStyle small(double k) => st.copyWith(fontSize: fs * k);
    final out = <pw.Widget>[];
    for (final n in nodes) {
      if (n is MText) {
        for (final w in n.text.split(' ')) {
          if (w.isEmpty) continue;
          out.add(_t(w, style: st));
        }
      } else if (n is MFrac) {
        final ns = small(0.9);
        out.add(pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 2),
          child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
            pw.Wrap(
                spacing: 3,
                crossAxisAlignment: pw.WrapCrossAlignment.center,
                children: _mathKids(n.top, ns)),
            pw.Container(
              height: 0.8,
              margin: const pw.EdgeInsets.symmetric(vertical: 1),
              color: PdfColors.black,
              constraints: pw.BoxConstraints(minWidth: fs * 1.2),
            ),
            pw.Wrap(
                spacing: 3,
                crossAxisAlignment: pw.WrapCrossAlignment.center,
                children: _mathKids(n.bottom, ns)),
          ]),
        ));
      } else if (n is MRoot) {
        out.add(pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
          if (n.index == 3) _t('3', style: small(0.6)),
          _t('√', style: small(1.15)),
          pw.Container(
            padding: const pw.EdgeInsets.only(top: 1),
            decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(width: 0.8))),
            child: pw.Wrap(
                spacing: 3,
                crossAxisAlignment: pw.WrapCrossAlignment.center,
                children: _mathKids(n.body, st)),
          ),
        ]));
      } else if (n is MSup) {
        out.add(pw.Transform.translate(
            offset: PdfPoint(0, fs * 0.35),
            child: pw.Wrap(children: _mathKids(n.body, small(0.65)))));
      } else if (n is MSub) {
        out.add(pw.Transform.translate(
            offset: PdfPoint(0, -fs * 0.25),
            child: pw.Wrap(children: _mathKids(n.body, small(0.65)))));
      }
    }
    return out;
  }

  pw.Widget _modelBox(String label) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(width: 1),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: _t(label, style: pw.TextStyle(fontSize: 10.5, font: _bold)),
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
        _t(s, style: st, textAlign: a);

    final right = <String>[
      if (h.ministry && draft.ministry.trim().isNotEmpty) _known(draft.ministry),
      if (h.directorate && draft.directorate.trim().isNotEmpty)
        _known(draft.directorate),
      if (h.school && draft.school.trim().isNotEmpty) draft.school.trim(),
    ];
    final left = <String>[
      if (h.subject) '${en ? 'Subject' : 'المادة'}: ${draft.subject}',
      if (h.grade) '${en ? 'Grade' : 'الصف'}: $_grade',
      if (h.time)
        en
            ? 'Time: ${draft.minutes} minutes'
            : 'الزمن: ${_n(draft.minutes)} دقيقة',
      if (h.marks) '${en ? 'Marks' : 'الدرجة'}: ${_n(draft.totalMarks)}',
    ];
    final title = h.title ? _title : '';
    final yr = h.year && draft.year.trim().isNotEmpty
        ? (en ? 'Year ${draft.year.trim()}' : 'العام الدراسي ${draft.year.trim()}')
        : '';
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
      if (yr.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 1),
          child: line(yr, pw.TextAlign.center),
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
                      child: line(s, _al)),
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
                      child: line(s, _alEnd)),
              ],
            ),
          ),
        ],
      ));
    }
    final student = <String>[
      if (h.studentName)
        '${en ? 'Student name' : 'اسم الطالب'}: ............................................',
      if (h.section) '${en ? 'Section' : 'الشعبة'}: ........',
      if (h.date) '${en ? 'Date' : 'التاريخ'}: ....../....../......',
    ];
    if (student.isNotEmpty) {
      if (rows.isNotEmpty) rows.add(pw.SizedBox(height: 3));
      rows.add(pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [for (final s in student) line(s, _al)],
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

  pw.Widget _bar(String title, int marks, {bool sub = false, bool showMarks = true}) {
    // الورقة الإنكليزية بنمط بسيط: عنوان غامق بلا تظليل، والدرجة بين قوسين.
    final shaded = !en && !sub;
    return pw.Container(
      margin: pw.EdgeInsets.only(
          top: sub ? 4 : 8, bottom: 3, left: en && sub ? 14 : 0),
      padding: pw.EdgeInsets.symmetric(horizontal: en ? 2 : 6, vertical: 2),
      decoration: pw.BoxDecoration(
        color: shaded ? PdfColor.fromHex('#EEF2F1') : null,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: _t(title,
                textAlign: _al,
                style: pw.TextStyle(
                    fontSize: sub ? fontPt : fontPt + 0.5, font: _bold)),
          ),
          if (showMarks)
            _t(en ? '(${_marks(marks)})' : _marks(marks),
                style: pw.TextStyle(
                    fontSize: en ? fontPt : fontPt - 1.5,
                    font: en ? _bold : null)),
        ],
      ),
    );
  }

  String _instr(_Br b) => b.instruction.isNotEmpty
      ? b.instruction
      : (en
          ? b.type.instructionEn(b.items.length)
          : b.type.instruction(b.items.length));

  pw.Widget _questionBlock(int index, _Q q, pw.TextStyle base) {
    final children = <pw.Widget>[];
    if (en && index > 0) {
      children.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6),
        child: pw.Divider(thickness: 0.8, height: 2),
      ));
    }
    final pre = en ? 'Q${index + 1}/' : 'س${_n(index + 1)}:';
    if (q.branches.length == 1) {
      final b = q.branches.first;
      if (q.title.isEmpty) {
        children.add(_bar('$pre ${_instr(b)}', b.marks));
      } else {
        // عنوان السؤال في سطر، وصيغة الفرع في سطر تحته مع الدرجة.
        children.add(_bar('$pre ${q.title}', q.marks, showMarks: false));
        children.add(_bar(_instr(b), b.marks, sub: true));
      }
      children.addAll(_wordsBox(b));
      children.addAll(_branchItems(b, base));
    } else {
      children.add(_bar(q.title.isEmpty ? pre : '$pre ${q.title}', q.marks,
          showMarks: !en));
      for (var bi = 0; bi < q.branches.length; bi++) {
        final b = q.branches[bi];
        children.add(_bar(
            en ? '${_letter(bi)}/ ${_instr(b)}' : '${_letter(bi)}) ${_instr(b)}',
            b.marks,
            sub: true));
        children.addAll(_wordsBox(b));
        children.addAll(_branchItems(b, base));
      }
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: children,
    );
  }

  /// كلمات الإسقاط فوق فقرات الفرع.
  List<pw.Widget> _wordsBox(_Br b) {
    if (b.words.isEmpty) return const [];
    final parts = b.words.contains(RegExp(r'[,،\n]'))
        ? b.words.split(RegExp(r'[,،\n]+'))
        : b.words.split(RegExp(r'\s+'));
    final ws = parts.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (ws.isEmpty) return const [];
    return [
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: pw.Wrap(
          alignment: pw.WrapAlignment.center,
          spacing: 16,
          runSpacing: 3,
          children: [
            for (final w in ws)
              _t(w, style: pw.TextStyle(fontSize: fontPt, font: _bold)),
          ],
        ),
      ),
    ];
  }

  List<pw.Widget> _branchItems(_Br b, pw.TextStyle base) {
    if (b.items.isEmpty) {
      return [_t(en ? '(No questions in this part)' : '(لم تُكتب أسئلة لهذا الفرع)',
          style: base)];
    }
    return [
      for (var k = 0; k < b.items.length; k++)
        _itemBlock(k + 1, b.type, b.items[k], base, b.lines),
    ];
  }

  /// الصورة والجدول المرفقان بالسؤال (إن وُجدا) تحت نصه.
  List<pw.Widget> _attach(_Item it) {
    final out = <pw.Widget>[];
    final img = it.q.image;
    if (img != null && img.isNotEmpty) {
      try {
        out.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3, bottom: 3),
          child: pw.Center(
            child: pw.Container(
              constraints: const pw.BoxConstraints(maxHeight: 130, maxWidth: 300),
              child: pw.Image(pw.MemoryImage(base64Decode(img)),
                  fit: pw.BoxFit.contain),
            ),
          ),
        ));
      } catch (_) {}
    }
    final t = it.q.table;
    if (t != null && t.isNotEmpty) {
      out.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 3, bottom: 3),
        child: pw.Table(
          border: pw.TableBorder.all(width: 0.7),
          children: [
            for (var r = 0; r < t.length; r++)
              pw.TableRow(
                decoration: r == 0
                    ? pw.BoxDecoration(color: PdfColor.fromHex('#EEF2F1'))
                    : null,
                children: [
                  for (final c in t[r])
                    pw.Container(
                      height: r == 0 ? null : fontPt * 1.9,
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      alignment: pw.Alignment.center,
                      child: _t(c,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                              fontSize: fontPt - 1,
                              font: r == 0 ? _bold : _regular)),
                    ),
                ],
              ),
          ],
        ),
      ));
    }
    return out;
  }

  /// أسطر منقّطة لكتابة الإجابة.
  pw.Widget _lines(int n) => pw.Column(children: [
        for (var i = 0; i < n; i++)
          pw.Container(
            height: fontPt * 1.9,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(
                    width: 0.6, style: pw.BorderStyle.dotted),
              ),
            ),
          ),
      ]);

  pw.Widget _itemBlock(
      int n, QType type, _Item it, pw.TextStyle base, int lines) {
    final inner = _itemCore(n, type, it, base);
    final a = _attach(it);
    if (a.isEmpty && lines == 0) return _indent(inner);
    return _indent(pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          inner,
          ...a,
          if (lines > 0)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6),
              child: _lines(lines),
            ),
        ]));
  }

  pw.Widget _indent(pw.Widget w) => en
      ? pw.Padding(padding: const pw.EdgeInsets.only(left: 26), child: w)
      : w;

  pw.Widget _itemCore(int n, QType type, _Item it, pw.TextStyle base) {
    final num = type == QType.free ? '' : (en ? '$n. ' : '${_n(n)}- ');
    const pad = pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2);
    switch (type) {
      case QType.mcq:
        final opts = <pw.Widget>[];
        for (var i = 0; i < it.options.length; i++) {
          opts.add(_rich('${_optLetter(i)}- ${it.options[i]}', base));
        }
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _rich('$num${it.q.text}', base),
              pw.Padding(
                padding: en
                    ? const pw.EdgeInsets.only(left: 14, top: 1)
                    : const pw.EdgeInsets.only(right: 14, top: 1),
                child: pw.Wrap(spacing: 22, runSpacing: 1, children: opts),
              ),
            ],
          ),
        );
      case QType.trueFalse:
        return pw.Padding(
          padding: pad,
          child: _rich(
              draft.answerOnPaper
                  ? '$num${it.q.text}   ( ................ )'
                  : '$num${it.q.text}',
              base),
        );
      case QType.fillBlank:
        return pw.Padding(
          padding: pad,
          child: _rich('$num${it.q.text}', base),
        );
      case QType.explain:
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _rich('$num${it.q.text}', base),
            ],
          ),
        );
      case QType.free:
        return pw.Padding(
          padding: pad,
          child: _rich('$num${it.q.text}', base),
        );
      case QType.problem:
        return pw.Padding(
          padding: pad,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _rich('$num${it.q.text}', base),
            ],
          ),
        );
    }
  }

  pw.MultiPage _answersPage(List<_Q> questions, {String modelLabel = ''}) {
    final base = pw.TextStyle(fontSize: fontPt - 0.5, lineSpacing: 2);
    final children = <pw.Widget>[
      pw.Center(
        child: _t(
          '${en ? 'Model answers' : 'الإجابات النموذجية'} · $_title${modelLabel.isEmpty ? '' : ' · $modelLabel'}',
          style: pw.TextStyle(fontSize: fontPt + 3, font: _bold),
        ),
      ),
      pw.Center(
        child: _t('${draft.subject} · $_grade · ${en ? 'Teacher only' : 'للمدرس فقط'}',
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
        child: _t('${en ? 'Q' : 'س'}${_n(i + 1)} (${_marks(q.marks)})',
            style: pw.TextStyle(fontSize: fontPt, font: _bold)),
      ));
      for (var bi = 0; bi < q.branches.length; bi++) {
        final b = q.branches[bi];
        if (q.branches.length > 1) {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 3, 6, 1),
            child: _t(
                '${_letter(bi)}) ${_typeLabel(b.type)} (${_marks(b.marks)})',
                style: pw.TextStyle(fontSize: fontPt - 0.5, font: _bold)),
          ));
        } else {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(6, 1, 6, 1),
            child: _t(_typeLabel(b.type),
                style: pw.TextStyle(fontSize: fontPt - 1.5)),
          ));
        }
        for (var k = 0; k < b.items.length; k++) {
          children.add(pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: _t('${_n(k + 1)}- ${_answerText(b.type, b.items[k])}',
                style: base),
          ));
        }
      }
    }
    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: _dir,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      maxPages: 20,
      build: (ctx) => children,
    );
  }

  String _optLetter(int i) => en ? 'ABCDEF'[i % 6] : _optionLetters[i % _optionLetters.length];

  String _answerText(QType type, _Item it) {
    switch (type) {
      case QType.mcq:
        if (it.options.isEmpty) return '—';
        final c = it.correct.clamp(0, it.options.length - 1).toInt();
        return '${_optLetter(c)}- ${it.options[c]}';
      default:
        return it.q.answer.isEmpty ? '—' : it.q.answer;
    }
  }

  String _n(int n) => draft.isEn ? '$n' : n.toString().split('').map((c) {
        final d = int.tryParse(c);
        return d == null ? c : _arabicDigits[d];
      }).join();
}
