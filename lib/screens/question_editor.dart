import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../mathfmt.dart';
import '../widgets/common.dart';
import '../widgets/math_text.dart';

/// رموز رياضية يضيفها المدرس بضغطة واحدة.
/// قوالب: (النص على الزر، ما يُدرج، موضع المؤشر بعد الإدراج).
const kMathTemplates = <(String, String, int)>[
  ('كسر', '{|}', 1),
  ('√', '√{}', 2),
  ('∛', '∛{}', 2),
  ('أس', '^{}', 2),
  ('دليل', '_{}', 2),
];

const kMathSymbols = [
  '+', '−', '×', '÷', '=', '≠', '≈', '<', '>', '≤', '≥', '±',
  '²', '³', 'ⁿ', '½', '⅓', '¼', '¾', '%', '°', 'π', '∞',
  '(', ')', '[', ']', '{', '}', '|', '∑', '∫', '∆', 'θ', 'α', 'β',
  '∠', '⊥', '∥', '△', '∈', '∉', '⊂', '∪', '∩', '∅', 'ℕ', 'ℤ', 'ℚ',
  'ℝ', '→', '⇒', '⇔', '∴', '∵', '·', '′', '″',
];

class EditorResult {
  const EditorResult(this.question, {this.another = false});
  final Question question;
  final bool another;
}

/// نافذة كتابة سؤال جديد أو تعديل سؤال موجود. تُرجع السؤال أو null عند الإلغاء.
Future<EditorResult?> showQuestionEditor(
  BuildContext context, {
  Question? existing,
  QType? type,
  String subject = '',
  bool ltr = false,
}) {
  return showModalBottomSheet<EditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        _Editor(existing: existing, type: type, subject: subject, ltr: ltr),
  );
}

class _Editor extends StatefulWidget {
  const _Editor(
      {this.existing, this.type, required this.subject, this.ltr = false});

  final bool ltr;

  final Question? existing;
  final QType? type;
  final String subject;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late QType _type;
  late int _correct;
  late String _tf;
  final _text = TextEditingController();
  final _answer = TextEditingController();
  final _subject = TextEditingController();
  final List<TextEditingController> _opts =
      List.generate(4, (_) => TextEditingController());

  TextEditingController? _active;
  String? _image;
  List<List<TextEditingController>>? _grid;

  bool get _locked => widget.type != null && widget.existing == null;

  @override
  void initState() {
    super.initState();
    final q = widget.existing;
    _type = q?.type ?? widget.type ?? QType.mcq;
    _correct = q?.correct ?? 0;
    _tf = (q?.type == QType.trueFalse && q!.answer == 'خطأ') ? 'خطأ' : 'صح';
    _subject.text = q?.subject ?? widget.subject;
    _image = q?.image;
    if (q?.table != null) {
      _grid = [
        for (final r in q!.table!)
          [for (final c in r) TextEditingController(text: c)],
      ];
    }
    if (q != null) {
      _text.text = q.text;
      if (q.type == QType.mcq) {
        for (var i = 0; i < 4 && i < q.options.length; i++) {
          _opts[i].text = q.options[i];
        }
      } else if (q.type != QType.trueFalse) {
        _answer.text = q.answer;
      }
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _answer.dispose();
    _subject.dispose();
    for (final c in _opts) {
      c.dispose();
    }
    for (final r in _grid ?? const <List<TextEditingController>>[]) {
      for (final c in r) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Widget _track(TextEditingController c, Widget child) => Focus(
        onFocusChange: (f) {
          if (f) _active = c;
        },
        child: child,
      );

  void _insert(String s, {int? cursor}) {
    final c = _active ?? _text;
    final sel = c.selection;
    final t = c.text;
    final start = sel.isValid ? sel.start : t.length;
    final end = sel.isValid ? sel.end : t.length;
    c.value = TextEditingValue(
      text: t.replaceRange(start, end, s),
      selection: TextSelection.collapsed(offset: start + (cursor ?? s.length)),
    );
    setState(() {});
  }

  Widget _mathPad() => ExcludeFocus(
        child: Container(
          height: 46,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: kLine)),
          ),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              for (final t in kMathTemplates)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _insert(t.$2, cursor: t.$3),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: Text(t.$1,
                        style: const TextStyle(
                            fontSize: 16,
                            color: kTeal,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              for (final s in kMathSymbols)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _insert(s),
                  child: Container(
                    width: 40,
                    alignment: Alignment.center,
                    child: Text(s,
                        style: const TextStyle(
                            fontSize: 20,
                            color: kTeal,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
            ],
          ),
        ),
      );

  Future<void> _pickImage() async {
    final src = await askImageSource(context);
    if (src == null || !mounted) return;
    try {
      final x = await ImagePicker().pickImage(
        source: src,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 75,
      );
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 600000) {
        snack(context, 'الصورة كبيرة. اختر صورة أصغر.');
        return;
      }
      setState(() => _image = base64Encode(bytes));
    } catch (e) {
      if (mounted) snack(context, 'تعذّر فتح الصورة: $e');
    }
  }

  void _newGrid(int rows, int cols, {List<String>? header}) {
    setState(() {
      _grid = [
        for (var r = 0; r < rows; r++)
          [
            for (var c = 0; c < cols; c++)
              TextEditingController(
                  text: r == 0 && header != null && c < header.length ? header[c] : ''),
          ],
      ];
    });
  }

  void _resizeGrid(int dRows, int dCols) {
    final g = _grid;
    if (g == null) return;
    setState(() {
      final rows = (g.length + dRows).clamp(1, 10).toInt();
      final cols = (g.first.length + dCols).clamp(1, 5).toInt();
      while (g.length > rows) {
        for (final c in g.removeLast()) {
          c.dispose();
        }
      }
      while (g.length < rows) {
        g.add([for (var c = 0; c < g.first.length; c++) TextEditingController()]);
      }
      for (final r in g) {
        while (r.length > cols) {
          r.removeLast().dispose();
        }
        while (r.length < cols) {
          r.add(TextEditingController());
        }
      }
    });
  }

  void _removeGrid() => setState(() => _grid = null);

  List<List<String>>? _tableValue() => _grid == null
      ? null
      : [for (final r in _grid!) [for (final c in r) c.text.trim()]];

  Widget _attachments() {
    final g = _grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('مرفقات السؤال (اختياري)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Pill(
            label: _image == null ? 'إضافة صورة' : 'تغيير الصورة',
            selected: _image != null,
            onTap: _pickImage,
          ),
          Pill(
            label: 'جدول',
            selected: g != null,
            onTap: () => _newGrid(3, 3),
          ),
          Pill(
            label: 'مقارنة',
            selected: false,
            onTap: () => _newGrid(4, 2, header: ['الأول', 'الثاني']),
          ),
        ]),
        if (_image != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Container(
              width: 80,
              height: 80,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kLine),
              ),
              child: Image.memory(base64Decode(_image!), fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => setState(() => _image = null),
              child: const Text('حذف الصورة'),
            ),
          ]),
        ],
        if (g != null) ...[
          const SizedBox(height: 10),
          const Text(
              'الصف الأول رؤوس الأعمدة. اترك أي خلية فارغة ليملأها الطالب.',
              style: TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
          const SizedBox(height: 6),
          for (final r in g)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                for (final c in r)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _track(c, TextField(
                        controller: c,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 10)),
                      )),
                    ),
                  ),
              ]),
            ),
          Wrap(spacing: 6, runSpacing: 4, children: [
            OutlinedButton(
                onPressed: () => _resizeGrid(1, 0), child: const Text('+ صف')),
            OutlinedButton(
                onPressed: () => _resizeGrid(-1, 0), child: const Text('− صف')),
            OutlinedButton(
                onPressed: () => _resizeGrid(0, 1), child: const Text('+ عمود')),
            OutlinedButton(
                onPressed: () => _resizeGrid(0, -1), child: const Text('− عمود')),
            OutlinedButton(
                onPressed: _removeGrid, child: const Text('حذف الجدول')),
          ]),
        ],
      ],
    );
  }

  void _save({bool another = false}) {
    final text = _text.text.trim();
    if (text.isEmpty) {
      snack(context, 'اكتب نص السؤال.');
      return;
    }
    var options = <String>[];
    var answer = '';
    if (_type == QType.mcq) {
      // نحتفظ بترتيب الخيارات ونعيد حساب رقم الصحيح بعد حذف الخيارات الفارغة.
      final filled = <String>[];
      var correct = 0;
      for (var i = 0; i < _opts.length; i++) {
        final t = _opts[i].text.trim();
        if (t.isEmpty) continue;
        if (i == _correct) correct = filled.length;
        filled.add(t);
      }
      if (filled.length < 2) {
        snack(context, 'اكتب خيارين على الأقل.');
        return;
      }
      if (_opts[_correct].text.trim().isEmpty) {
        snack(context, 'الخيار الذي حدّدته كإجابة صحيحة فارغ.');
        return;
      }
      options = filled;
      _correct = correct;
    } else if (_type == QType.trueFalse) {
      answer = _tf;
    } else {
      answer = _answer.text.trim();
    }
    Navigator.pop(
      context,
      EditorResult(
      Question(
        id: widget.existing?.id ?? newId(),
        text: text,
        type: _type,
        subject: _subject.text.trim(),
        options: options,
        correct: _type == QType.mcq ? _correct : 0,
        answer: answer,
        difficulty: widget.existing?.difficulty ?? Difficulty.medium,
        chapter: widget.existing?.chapter ?? 1,
        image: _image,
        table: _tableValue(),
      ),
      another: another,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Directionality(
      textDirection: widget.ltr ? TextDirection.ltr : TextDirection.rtl,
      child: Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              children: [
                Text(widget.existing == null ? 'سؤال جديد' : 'تعديل السؤال',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (!_locked) ...[
                  const Text('نوع السؤال',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final t in QType.values)
                      if (kPickableTypes.contains(t) || t == _type)
                      Pill(
                        label: t.label,
                        selected: _type == t,
                        onTap: () => setState(() => _type = t),
                      ),
                  ]),
                  const SizedBox(height: 14),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text('النوع: ${_type.label}',
                        style: const TextStyle(color: kMuted)),
                  ),
                _track(_text, LabeledField(
                  label: 'نص السؤال',
                  controller: _text,
                  onChanged: (_) => setState(() {}),
                  maxLines: _type == QType.free ? 10 : 4,
                  hint: _type == QType.free
                      ? 'اكتب السؤال بالتصميم الذي تريده، وأضف صورة أو جدولاً من المرفقات'
                      : _type == QType.fillBlank
                      ? 'استعمل ................ مكان الفراغ'
                      : null,
                )),
                if (hasMath(_text.text))
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: kTealBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('هكذا ستظهر في الورقة',
                            style: TextStyle(fontSize: 12, color: kMuted)),
                        const SizedBox(height: 4),
                        MathText(_text.text),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                if (_type == QType.mcq) ...[
                  const Text('الخيارات (اضغط الدائرة لتحديد الصحيح)',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        IconButton(
                          tooltip: 'الإجابة الصحيحة',
                          onPressed: () => setState(() => _correct = i),
                          icon: Icon(
                            _correct == i
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: _correct == i ? kTeal : kMuted,
                          ),
                        ),
                        Expanded(
                          child: _track(_opts[i], TextField(
                            controller: _opts[i],
                            decoration:
                                InputDecoration(hintText: 'الخيار ${i + 1}'),
                          )),
                        ),
                      ]),
                    ),
                ] else if (_type == QType.trueFalse) ...[
                  const Text('الإجابة الصحيحة',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  SegmentBar(
                    labels: const ['صح', 'خطأ'],
                    index: _tf == 'صح' ? 0 : 1,
                    onChanged: (i) => setState(() => _tf = i == 0 ? 'صح' : 'خطأ'),
                  ),
                ] else
                  _track(_answer, LabeledField(
                    label: 'الإجابة النموذجية (تظهر في ملف المدرس فقط)',
                    controller: _answer,
                    maxLines: 3,
                  )),
                const SizedBox(height: 14),
                _attachments(),
              ],
            ),
          ),
          _mathPad(),
          BottomActions(children: [
            BigButton(
              label: 'إلغاء',
              outlined: true,
              onPressed: () => Navigator.pop(context),
            ),
            if (widget.existing == null)
              BigButton(
                  label: 'حفظ وإضافة آخر',
                  outlined: true,
                  onPressed: () => _save(another: true)),
            BigButton(label: 'حفظ السؤال', onPressed: _save),
          ]),
        ],
      ),
      ),
    );
  }
}
