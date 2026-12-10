import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'preview_screen.dart';

/// تخصيص ترويسة الورقة: إظهار أو حذف كل سطر، وتعديل النصوص، وحجم الخط.
class HeaderScreen extends StatefulWidget {
  const HeaderScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<HeaderScreen> createState() => _HeaderScreenState();
}

class _HeaderScreenState extends State<HeaderScreen> {
  late final TextEditingController _ministry;
  late final TextEditingController _directorate;
  late final TextEditingController _school;
  late final TextEditingController _title;

  ExamDraft get d => widget.draft;
  HeaderOptions get h => d.header;

  @override
  void initState() {
    super.initState();
    _ministry = TextEditingController(text: d.ministry);
    _directorate = TextEditingController(text: d.directorate);
    _school = TextEditingController(text: d.school);
    _title = TextEditingController(text: d.customTitle);
  }

  @override
  void dispose() {
    _ministry.dispose();
    _directorate.dispose();
    _school.dispose();
    _title.dispose();
    super.dispose();
  }

  void _save() => context.read<AppState>().updatePaper(d);

  void _set(VoidCallback change) {
    setState(change);
    _save();
  }

  Widget _textLine({
    required String label,
    required TextEditingController controller,
    required bool shown,
    required ValueChanged<bool> onShown,
    required ValueChanged<String> onText,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchRow(title: label, value: shown, onChanged: onShown),
          if (shown)
            TextField(
              controller: controller,
              onChanged: onText,
              decoration: InputDecoration(hintText: hint),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ترويسة الورقة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Text('ما يظهر أعلى الورقة',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const Text('أوقف أي سطر لحذفه من الورقة، أو عدّل نصه وحجمه.',
                    style: TextStyle(fontSize: 14, color: kMuted)),
                const SizedBox(height: 14),
                AppCard(
                  child: SwitchRow(
                    title: 'إظهار الترويسة',
                    subtitle: 'أوقفه لحذف الترويسة كاملة (الجهة، المدرسة، المادة...).',
                    value: h.show,
                    onChanged: (v) => _set(() => h.show = v),
                  ),
                ),
                if (h.show) ...[
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('حجم خط الترويسة',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        SegmentBar(
                          labels: HeaderOptions.labels,
                          index: h.scale,
                          onChanged: (i) => _set(() => h.scale = i),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('الجهة والمدرسة',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        _textLine(
                          label: 'الجهة (الوزارة)',
                          controller: _ministry,
                          shown: h.ministry,
                          onShown: (v) => _set(() => h.ministry = v),
                          onText: (v) {
                            d.ministry = v;
                            _save();
                          },
                        ),
                        _textLine(
                          label: 'المديرية',
                          controller: _directorate,
                          shown: h.directorate,
                          onShown: (v) => _set(() => h.directorate = v),
                          hint: 'اسم المديرية بدون كلمة مديرية',
                          onText: (v) {
                            d.directorate = v;
                            _save();
                          },
                        ),
                        _textLine(
                          label: 'اسم المدرسة',
                          controller: _school,
                          shown: h.school,
                          onShown: (v) => _set(() => h.school = v),
                          onText: (v) {
                            d.school = v;
                            _save();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Column(children: [
                      SwitchRow(
                        title: 'المادة',
                        subtitle: d.subject,
                        value: h.subject,
                        onChanged: (v) => _set(() => h.subject = v),
                      ),
                      const Divider(height: 1),
                      SwitchRow(
                        title: 'الصف',
                        subtitle: d.grade,
                        value: h.grade,
                        onChanged: (v) => _set(() => h.grade = v),
                      ),
                      const Divider(height: 1),
                      SwitchRow(
                        title: 'زمن الامتحان',
                        subtitle: '${d.minutes} دقيقة',
                        value: h.time,
                        onChanged: (v) => _set(() => h.time = v),
                      ),
                      const Divider(height: 1),
                      SwitchRow(
                        title: 'الدرجة الكلية',
                        subtitle: '${d.totalMarks}',
                        value: h.marks,
                        onChanged: (v) => _set(() => h.marks = v),
                      ),
                      const Divider(height: 1),
                      SwitchRow(
                        title: 'سطر اسم الطالب والشعبة والتاريخ',
                        value: h.studentLine,
                        onChanged: (v) => _set(() => h.studentLine = v),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _textLine(
                        label: 'عنوان الامتحان',
                        controller: _title,
                        shown: h.title,
                        onShown: (v) => _set(() => h.title = v),
                        hint: d.titleText,
                        onText: (v) {
                          d.customTitle = v;
                          _save();
                        },
                      ),
                      SwitchRow(
                        title: 'جملة "أجب عن جميع الأسئلة"',
                        value: h.instruction,
                        onChanged: (v) => _set(() => h.instruction = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: 'معاينة الورقة',
              icon: Icons.visibility_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PreviewScreen(draft: d)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
