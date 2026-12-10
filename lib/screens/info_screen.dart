import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'questions_screen.dart';

const _grades = [
  'الأول متوسط',
  'الثاني متوسط',
  'الثالث متوسط',
  'الرابع إعدادي',
  'الخامس إعدادي',
  'السادس إعدادي',
];
const _kinds = ['يومي', 'شهري', 'نصف السنة', 'نهائي'];

/// الخطوة 1: معلومات الورقة.
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  late final TextEditingController _school;
  late final TextEditingController _directorate;
  late final TextEditingController _subject;
  late final TextEditingController _total;
  late final TextEditingController _minutes;
  late final TextEditingController _otherGrade;
  late bool _customGrade;

  ExamDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    _school = TextEditingController(text: d.school);
    _directorate = TextEditingController(text: d.directorate);
    _subject = TextEditingController(text: d.subject);
    _total = TextEditingController(text: '${d.totalMarks}');
    _minutes = TextEditingController(text: '${d.minutes}');
    _customGrade = !_grades.contains(d.grade);
    _otherGrade = TextEditingController(text: _customGrade ? d.grade : '');
  }

  @override
  void dispose() {
    _school.dispose();
    _directorate.dispose();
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
      ..school = _school.text.trim()
      ..directorate = _directorate.text.trim()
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
                const Text('تظهر هذه البيانات في ترويسة ورقة الأسئلة.',
                    style: TextStyle(fontSize: 14, color: kMuted)),
                const SizedBox(height: 16),
                LabeledField(label: 'اسم المدرسة', controller: _school),
                const SizedBox(height: 14),
                LabeledField(
                    label: 'المديرية (اختياري)', controller: _directorate),
                const SizedBox(height: 14),
                LabeledField(label: 'المادة', controller: _subject),
                const SizedBox(height: 14),
                const Text('الصف',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final g in _grades)
                    Pill(
                      label: g,
                      selected: !_customGrade && d.grade == g,
                      onTap: () => setState(() {
                        _customGrade = false;
                        d.grade = g;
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
                      onTap: () => setState(() => d.kind = k),
                    ),
                ]),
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
