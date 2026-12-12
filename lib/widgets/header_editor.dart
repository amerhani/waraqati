import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import 'common.dart';

/// محرر الترويسة: كل جزء فيها اختياري (إضافة أو حذف)، مع تعديل النصوص والشعار والحجم.
/// يُستعمل في خطوة معلومات الورقة وفي شاشة تعديل الترويسة لاحقاً.
class HeaderEditor extends StatefulWidget {
  const HeaderEditor({super.key, required this.draft, required this.onChanged});

  final ExamDraft draft;

  /// يُستدعى بعد كل تغيير (لحفظ الورقة مثلاً).
  final VoidCallback onChanged;

  @override
  State<HeaderEditor> createState() => _HeaderEditorState();
}

class _HeaderEditorState extends State<HeaderEditor> {
  late final TextEditingController _ministry;
  late final TextEditingController _directorate;
  late final TextEditingController _school;
  late final TextEditingController _title;
  late final TextEditingController _note;
  late final TextEditingController _year;
  late final TextEditingController _teacher;
  late final TextEditingController _principal;

  ExamDraft get d => widget.draft;
  HeaderOptions get h => d.header;

  @override
  void initState() {
    super.initState();
    _ministry = TextEditingController(text: d.ministry);
    _directorate = TextEditingController(text: d.directorate);
    _school = TextEditingController(text: d.school);
    _title = TextEditingController(text: d.customTitle);
    _note = TextEditingController(text: d.header.note);
    _year = TextEditingController(text: d.year);
    _teacher = TextEditingController(text: d.teacherName);
    _principal = TextEditingController(text: d.principalName);
  }

  @override
  void dispose() {
    _ministry.dispose();
    _directorate.dispose();
    _school.dispose();
    _title.dispose();
    _note.dispose();
    _year.dispose();
    _teacher.dispose();
    _principal.dispose();
    super.dispose();
  }

  void _set(VoidCallback change) {
    setState(change);
    widget.onChanged();
  }

  Future<void> _pickLogo() async {
    final state = context.read<AppState>();
    final src = await askImageSource(context);
    if (src == null || !mounted) return;
    try {
      final x = await ImagePicker().pickImage(
        source: src,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 85,
      );
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 1500000) {
        snack(context, 'الصورة كبيرة جداً. اختر صورة أصغر من 1.5 ميغابايت.');
        return;
      }
      await state.setLogo(base64Encode(bytes));
      _set(() => h.logo = true);
    } catch (e) {
      if (mounted) snack(context, 'تعذّر فتح الصورة: $e');
    }
  }

  Future<void> _removeLogo() async {
    await context.read<AppState>().setLogo(null);
    _set(() => h.logo = false);
  }

  Widget _textLine({
    required String label,
    required TextEditingController controller,
    required bool shown,
    required ValueChanged<bool> onShown,
    required ValueChanged<String> onText,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchRow(title: label, value: shown, onChanged: onShown),
        if (shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: controller,
              onChanged: onText,
              decoration: InputDecoration(hintText: hint),
            ),
          ),
      ],
    );
  }

  Widget _switch(String title, bool value, ValueChanged<bool> on) =>
      SwitchRow(title: title, value: value, onChanged: on);

  @override
  Widget build(BuildContext context) {
    final logo = context.watch<AppState>().logoB64;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchRow(
                title: 'إظهار الترويسة',
                subtitle: 'أوقفه لحذف الترويسة كاملة من أعلى الورقة.',
                value: h.show,
                onChanged: (v) => _set(() => h.show = v),
              ),
              if (h.show) ...[
                const Divider(height: 20),
                const Text('حجم خط الترويسة',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentBar(
                  labels: HeaderOptions.labels,
                  index: h.scale,
                  onChanged: (i) => _set(() => h.scale = i),
                ),
              ],
            ],
          ),
        ),
        if (h.show) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الجهة والمدرسة',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                _textLine(
                  label: 'الجهة (الوزارة)',
                  controller: _ministry,
                  shown: h.ministry,
                  onShown: (v) => _set(() => h.ministry = v),
                  onText: (v) {
                    d.ministry = v;
                    widget.onChanged();
                  },
                ),
                _textLine(
                  label: 'المديرية',
                  controller: _directorate,
                  shown: h.directorate,
                  onShown: (v) => _set(() => h.directorate = v),
                  hint: 'مثال: المديرية العامة لتربية البصرة',
                  onText: (v) {
                    d.directorate = v;
                    widget.onChanged();
                  },
                ),
                _textLine(
                  label: 'اسم المدرسة',
                  controller: _school,
                  shown: h.school,
                  onShown: (v) => _set(() => h.school = v),
                  hint: 'مثال: متوسطة الباسقات للبنين',
                  onText: (v) {
                    d.school = v;
                    widget.onChanged();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الشعار',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const Text(
                    'أضف شعار الوزارة أو مدرستك كصورة من جهازك. تبقى الصورة محفوظة لكل أوراقك.',
                    style: TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
                const SizedBox(height: 10),
                if (logo == null)
                  BigButton(
                    label: 'إضافة شعار من جهازك',
                    icon: Icons.add_photo_alternate_outlined,
                    outlined: true,
                    onPressed: _pickLogo,
                  )
                else ...[
                  Row(children: [
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: kLine),
                      ),
                      child: Image.memory(base64Decode(logo),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(spacing: 8, runSpacing: 4, children: [
                        OutlinedButton(
                          onPressed: _pickLogo,
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              foregroundColor: kTeal),
                          child: const Text('تغيير'),
                        ),
                        OutlinedButton(
                          onPressed: _removeLogo,
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              foregroundColor: kMuted),
                          child: const Text('حذف الشعار'),
                        ),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  _switch('إظهار الشعار في هذه الورقة', h.logo,
                      (v) => _set(() => h.logo = v)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('بيانات الامتحان',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                _textLine(
                  label: 'عنوان الامتحان (نوعه)',
                  controller: _title,
                  shown: h.title,
                  onShown: (v) => _set(() => h.title = v),
                  hint: d.titleText,
                  onText: (v) {
                    d.customTitle = v;
                    widget.onChanged();
                  },
                ),
                _textLine(
                  label: 'السنة الدراسية',
                  controller: _year,
                  shown: h.year,
                  onShown: (v) => _set(() => h.year = v),
                  hint: 'مثال: 2026-2027',
                  onText: (v) {
                    d.year = v;
                    widget.onChanged();
                  },
                ),
                _switch('المادة', h.subject, (v) => _set(() => h.subject = v)),
                _switch('الصف', h.grade, (v) => _set(() => h.grade = v)),
                _switch('زمن الامتحان', h.time, (v) => _set(() => h.time = v)),
                _switch('الدرجة الكلية', h.marks, (v) => _set(() => h.marks = v)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('بيانات الطالب',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                _switch('اسم الطالب', h.studentName,
                    (v) => _set(() => h.studentName = v)),
                _switch('الشعبة', h.section, (v) => _set(() => h.section = v)),
                _switch('التاريخ', h.date, (v) => _set(() => h.date = v)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _textLine(
                label: 'ملاحظة للطلاب (تحت الترويسة)',
                controller: _note,
                shown: h.instruction,
                onShown: (v) => _set(() => h.instruction = v),
                hint: 'مثال: أجب عن جميع الأسئلة، أو: أجب عن خمسة أسئلة فقط',
                onText: (v) {
                  h.note = v;
                  widget.onChanged();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('أسفل الورقة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Text('يظهر الاسمان تحت عبارة التمنيات بالنجاح.',
                  style: TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
              const SizedBox(height: 4),
              _textLine(
                label: 'اسم مدرس المادة',
                controller: _teacher,
                shown: h.teacher,
                onShown: (v) => _set(() => h.teacher = v),
                hint: 'اسم المدرس',
                onText: (v) {
                  d.teacherName = v;
                  widget.onChanged();
                },
              ),
              _textLine(
                label: 'اسم مدير المدرسة',
                controller: _principal,
                shown: h.principal,
                onShown: (v) => _set(() => h.principal = v),
                hint: 'اسم المدير',
                onText: (v) {
                  d.principalName = v;
                  widget.onChanged();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
