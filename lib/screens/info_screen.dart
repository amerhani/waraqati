import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/header_editor.dart';
import 'questions_screen.dart';

const _grades = [
  'الأول متوسط',
  'الثاني متوسط',
  'الثالث متوسط',
  'الرابع إعدادي',
  'الخامس إعدادي',
  'السادس إعدادي',
];
const _gradesEn = [
  'First Intermediate',
  'Second Intermediate',
  'Third Intermediate',
  'Fourth Preparatory',
  'Fifth Preparatory',
  'Sixth Preparatory',
];
const _subjects = [
  'الرياضيات',
  'الحاسوب',
  'اللغة العربية',
  'English',
  'العلوم',
  'الفيزياء',
  'الكيمياء',
  'الأحياء',
  'الاجتماعيات',
  'التربية الإسلامية',
];
const _kinds = ['يومي', 'شهري', 'نصف السنة', 'نهائي', 'ملزمة'];

/// قوالب جاهزة: (الدرجة، الزمن بالدقائق) لكل نوع.
const _kindDefaults = {
  'يومي': (10, 15),
  'شهري': (25, 45),
  'نصف السنة': (50, 60),
  'نهائي': (100, 120),
  'ملزمة': (100, 0),
};

/// الخطوة 1: معلومات الورقة وترويستها (كل جزء من الترويسة اختياري).
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  late final TextEditingController _subject;
  late final TextEditingController _total;
  late final TextEditingController _minutes;
  late final TextEditingController _otherGrade;
  late bool _customGrade;

  ExamDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    _subject = TextEditingController(text: d.subject);
    _total = TextEditingController(text: '${d.totalMarks}');
    _minutes = TextEditingController(text: '${d.minutes}');
    _customGrade = !_grades.contains(d.grade);
    _otherGrade = TextEditingController(text: _customGrade ? d.grade : '');
  }

  @override
  void dispose() {
    _subject.dispose();
    _total.dispose();
    _minutes.dispose();
    _otherGrade.dispose();
    super.dispose();
  }

  void _next() {
    final total = int.tryParse(_total.text.trim());
    final minutes = int.tryParse(_minutes.text.trim());
    if (_subject.text.trim().isEmpty) {
      snack(context, 'اكتب اسم المادة.');
      return;
    }
    if (total == null || total < 1) {
      snack(context, 'اكتب الدرجة الكلية كرقم صحيح أكبر من صفر.');
      return;
    }
    if (minutes == null || minutes < 1) {
      snack(context, 'اكتب زمن الامتحان بالدقائق.');
      return;
    }
    if (_customGrade && _otherGrade.text.trim().isEmpty) {
      snack(context, 'اكتب اسم الصف.');
      return;
    }
    d
      ..subject = _subject.text.trim()
      ..totalMarks = total
      ..minutes = minutes;
    if (_customGrade) d.grade = _otherGrade.text.trim();
    d.redistribute();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuestionsScreen(draft: d)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ورقة جديدة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Row(children: [
                  Expanded(child: StepBar(step: 1)),
                  SizedBox(width: 12),
                  Text('الخطوة 1 من 3',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ]),
                const SizedBox(height: 14),
                const Text('معلومات الورقة',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                const Text('لغة الورقة',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(
                    label: 'العربية',
                    selected: !d.isEn,
                    onTap: () => setState(() {
                      d.lang = 'ar';
                      if (_subject.text.trim() == 'English') {
                        _subject.text = 'الرياضيات';
                      }
                    }),
                  ),
                  Pill(
                    label: 'English',
                    selected: d.isEn,
                    onTap: () => setState(() {
                      d.lang = 'en';
                      if (_subject.text.trim() == 'الرياضيات') {
                        _subject.text = 'English';
                      }
                    }),
                  ),
                ]),
                if (d.isEn)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                        'الورقة ستُطبع بالإنكليزية من اليسار إلى اليمين، فاكتب الأسئلة بالإنكليزية.',
                        style: TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
                  ),
                const SizedBox(height: 14),
                LabeledField(label: 'المادة', controller: _subject),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final sj in _subjects)
                    Pill(
                      label: sj,
                      selected: _subject.text.trim() == sj,
                      onTap: () => setState(() => _subject.text = sj),
                    ),
                ]),
                const SizedBox(height: 14),
                const Text('الصف',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var gi = 0; gi < _grades.length; gi++)
                    Pill(
                      label: d.isEn ? _gradesEn[gi] : _grades[gi],
                      selected: !_customGrade && d.grade == _grades[gi],
                      onTap: () => setState(() {
                        _customGrade = false;
                        d.grade = _grades[gi];
                      }),
                    ),
                  Pill(
                    label: 'صف آخر',
                    selected: _customGrade,
                    onTap: () => setState(() => _customGrade = true),
                  ),
                ]),
                if (_customGrade) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _otherGrade,
                    decoration: const InputDecoration(hintText: 'اسم الصف'),
                  ),
                ],
                const SizedBox(height: 14),
                const Text('نوع الامتحان',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in _kinds)
                    Pill(
                      label: k,
                      selected: d.kind == k,
                      onTap: () => setState(() {
                        d.kind = k;
                        final t = _kindDefaults[k];
                        if (t != null) {
                          _total.text = '${t.$1}';
                          _minutes.text = '${t.$2 == 0 ? 1 : t.$2}';
                        }
                        // الملزمة بلا درجة ولا زمن ولا بيانات طالب.
                        final hand = k == 'ملزمة';
                        d.header
                          ..marks = !hand
                          ..time = !hand
                          ..studentName = !hand
                          ..section = !hand
                          ..instruction = !hand;
                      }),
                    ),
                ]),
                const SizedBox(height: 14),
                SwitchRow(
                  title: 'الإجابة على ورقة الأسئلة نفسها',
                  subtitle: d.answerOnPaper
                      ? 'تُترك أسطر وفراغات للإجابة تحت الأسئلة.'
                      : 'ورقة إجابة منفصلة: لا تُترك أسطر ولا فراغات.',
                  value: d.answerOnPaper,
                  onChanged: (v) => setState(() => d.answerOnPaper = v),
                ),
                const SizedBox(height: 14),
                const Text('نموذج الورقة',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(
                    label: 'نموذج A',
                    selected: !d.twoModels && d.model == 'A',
                    onTap: () => setState(() {
                      d.twoModels = false;
                      d.model = 'A';
                    }),
                  ),
                  Pill(
                    label: 'نموذج B',
                    selected: !d.twoModels && d.model == 'B',
                    onTap: () => setState(() {
                      d.twoModels = false;
                      d.model = 'B';
                    }),
                  ),
                  Pill(
                    label: 'A و B معاً',
                    selected: d.twoModels,
                    onTap: () => setState(() => d.twoModels = true),
                  ),
                ]),
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('تظهر علامة النموذج (A أو B) في أعلى الورقة.',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: LabeledField(
                      label: 'الدرجة الكلية',
                      controller: _total,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LabeledField(
                      label: 'الزمن (دقيقة)',
                      controller: _minutes,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ]),
                const SizedBox(height: 24),
                const Text('ترويسة الورقة',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const Text(
                    'كل جزء اختياري: أوقف ما لا تريده، أو أضف الشعار واسم المديرية.',
                    style: TextStyle(fontSize: 14, color: kMuted, height: 1.6)),
                const SizedBox(height: 12),
                HeaderEditor(draft: d, onChanged: () {}),
              ],
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: 'التالي: عدد الأسئلة',
              icon: Icons.arrow_back,
              onPressed: _next,
            ),
          ]),
        ],
      ),
    );
  }
}
