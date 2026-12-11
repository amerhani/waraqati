import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';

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

  bool get _locked => widget.type != null && widget.existing == null;

  @override
  void initState() {
    super.initState();
    final q = widget.existing;
    _type = q?.type ?? widget.type ?? QType.mcq;
    _correct = q?.correct ?? 0;
    _tf = (q?.type == QType.trueFalse && q!.answer == 'خطأ') ? 'خطأ' : 'صح';
    _subject.text = q?.subject ?? widget.subject;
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
    super.dispose();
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
                LabeledField(
                  label: 'نص السؤال',
                  controller: _text,
                  maxLines: 4,
                  hint: _type == QType.fillBlank
                      ? 'استعمل ................ مكان الفراغ'
                      : null,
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
                          child: TextField(
                            controller: _opts[i],
                            decoration:
                                InputDecoration(hintText: 'الخيار ${i + 1}'),
                          ),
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
                  LabeledField(
                    label: 'الإجابة النموذجية (تظهر في ملف المدرس فقط)',
                    controller: _answer,
                    maxLines: 3,
                  ),
              ],
            ),
          ),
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
