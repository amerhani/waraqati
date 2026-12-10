import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// الإعدادات: حجم خط الورقة، حجم خط التطبيق، اسم المدرس، وحول التطبيق.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _teacher;

  @override
  void initState() {
    super.initState();
    _teacher = TextEditingController(text: context.read<AppState>().teacher);
  }

  @override
  void dispose() {
    _teacher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // معاينة حجم الورقة بنفس نسبة ملف PDF (11 نقطة = مقياس 1.0 تقريباً).
    final previewScale = s.paperFontPt / 12.5;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        const Text('الإعدادات',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('اسمك',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Text('يظهر في الترحيب بالصفحة الرئيسية.',
                  style: TextStyle(fontSize: 13, color: kMuted)),
              const SizedBox(height: 10),
              TextField(
                controller: _teacher,
                onChanged: s.setTeacher,
                decoration: const InputDecoration(hintText: 'مثال: أحمد'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('حجم خط الورقة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Text('يطبَّق على الأسئلة عند الطباعة والتصدير.',
                  style: TextStyle(fontSize: 13, color: kMuted)),
              const SizedBox(height: 10),
              SegmentBar(
                labels: AppState.paperLabels,
                index: s.paperScale,
                onChanged: s.setPaperScale,
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: kBg, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('معاينة الحجم',
                        style: TextStyle(fontSize: 12, color: kMuted)),
                    Text('س1: اختر الإجابة الصحيحة لكل مما يأتي:',
                        style: TextStyle(
                            fontSize: 16 * previewScale,
                            fontWeight: FontWeight.w700,
                            height: 1.6)),
                    Text('1- ناتج (3 + 4) × 2 يساوي:',
                        style: TextStyle(
                            fontSize: 15 * previewScale, height: 1.6)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('حجم خط التطبيق',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Text('لتسهيل القراءة على الشاشة.',
                  style: TextStyle(fontSize: 13, color: kMuted)),
              const SizedBox(height: 10),
              SegmentBar(
                labels: AppState.appLabels,
                index: s.appScale,
                onChanged: s.setAppScale,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('حول التطبيق',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: kTeal, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.description,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ورقتي',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('الإصدار 1.0',
                        style: TextStyle(fontSize: 13, color: kMuted)),
                  ],
                ),
              ]),
              const Divider(height: 24),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('تصميم وبرمجة',
                      style: TextStyle(fontSize: 14, color: kMuted)),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text('Amer hani',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    color: kBg, borderRadius: BorderRadius.circular(10)),
                child: const Text(
                  '© 2026 Amer hani. جميع الحقوق محفوظة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: kMuted, height: 1.6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
