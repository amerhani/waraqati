import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../pdf_builder.dart';
import '../state.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'fill_screen.dart';
import 'header_screen.dart';
import 'preview_screen.dart';

/// الورقة جاهزة: معاينة، خيارات، تصدير PDF، مشاركة، طباعة.
class DoneScreen extends StatefulWidget {
  const DoneScreen({super.key, required this.draft, required this.isNew});

  final ExamDraft draft;
  final bool isNew;

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  bool _busy = false;
  ExamDraft get d => widget.draft;

  @override
  void initState() {
    super.initState();
    if (widget.isNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AppState>().savePaper(d);
      });
    }
  }

  void _persist() => context.read<AppState>().updatePaper(d);

  String get _fileName => '${d.titleText} ${d.subject}.pdf';

  Future<void> _run(Future<void> Function(Uint8List bytes) action) async {
    if (_busy) return;
    final st = context.read<AppState>();
    final pt = st.paperFontPt;
    final logo = st.logoB64;
    setState(() => _busy = true);
    try {
      final bytes = await PdfBuilder(d, fontPt: pt, logoB64: logo).build();
      await action(bytes);
    } catch (e) {
      if (mounted) snack(context, 'تعذّر إنشاء الملف: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final total = d.pickedCount;
    return Scaffold(
      appBar: AppBar(title: const Text('الورقة جاهزة')),
      body: Stack(children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration:
                    const BoxDecoration(color: kTeal, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 38),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text('ورقتك جاهزة',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            ),
            Center(
              child: Text(
                '${d.subject} · ${d.grade} · ${questionsLabel(d.count)} · ${marksLabel(d.totalMarks)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: kMuted),
              ),
            ),
            Center(
              child: Text('$total فقرة مختارة',
                  style: const TextStyle(fontSize: 13, color: kMuted)),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const _Thumb(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.titleText,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const Text('ورقة بحجم A4 بترويسة المدرسة، جاهزة للطباعة.',
                          style:
                              TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
                      const SizedBox(height: 6),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => PreviewScreen(draft: d)),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          foregroundColor: kTeal,
                          side: const BorderSide(color: kTeal, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('معاينة الورقة',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الأسئلة',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      Text('عدّل نص أي سؤال أو احذفه أو أضف غيره.',
                          style: TextStyle(fontSize: 13, color: kMuted)),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            FillScreen(draft: d, step: 0, editing: true)));
                    _persist();
                    if (mounted) setState(() {});
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: kTeal,
                    side: const BorderSide(color: kTeal, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('تعديل',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ترويسة الورقة',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      Text('أضف الشعار أو احذف أي جزء منها.',
                          style: TextStyle(fontSize: 13, color: kMuted)),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => HeaderScreen(draft: d)));
                    if (mounted) setState(() {});
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: kTeal,
                    side: const BorderSide(color: kTeal, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('تعديل',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                SwitchRow(
                  title: 'نموذجان A و B بترتيب مختلف',
                  subtitle: 'يخلط الأسئلة والخيارات لمنع الغش.',
                  value: d.twoModels,
                  onChanged: (v) {
                    setState(() => d.twoModels = v);
                    _persist();
                  },
                ),
                const Divider(height: 1),
                SwitchRow(
                  title: 'صفحة واحدة',
                  subtitle: 'يصغّر الخط والتباعد تلقائياً ليتسع الامتحان في ورقة واحدة.',
                  value: d.fitOnePage,
                  onChanged: (v) {
                    setState(() => d.fitOnePage = v);
                    _persist();
                  },
                ),
                const Divider(height: 1),
                SwitchRow(
                  title: 'ملف الإجابات النموذجية للمدرس',
                  value: d.withAnswers,
                  onChanged: (v) {
                    setState(() => d.withAnswers = v);
                    _persist();
                  },
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    const Expanded(
                      child: Text('حجم خط الورقة',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    IconButton.outlined(
                      tooltip: 'تكبير الخط',
                      style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          side: const BorderSide(color: kField, width: 1.5)),
                      onPressed: s.paperScale >= 3
                          ? null
                          : () => s.setPaperScale(s.paperScale + 1),
                      icon: const Text('أ+',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(AppState.paperLabels[s.paperScale],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kTeal)),
                    ),
                    IconButton.outlined(
                      tooltip: 'تصغير الخط',
                      style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          side: const BorderSide(color: kField, width: 1.5)),
                      onPressed: s.paperScale <= 0
                          ? null
                          : () => s.setPaperScale(s.paperScale - 1),
                      icon: const Text('أ-',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            BigButton(
              label: 'تصدير PDF ومشاركة',
              icon: Icons.download,
              onPressed: _busy
                  ? null
                  : () => _run((bytes) => Printing.sharePdf(
                      bytes: bytes, filename: _fileName)),
            ),
            const SizedBox(height: 10),
            BigButton(
              label: 'طباعة',
              icon: Icons.print,
              outlined: true,
              onPressed: _busy
                  ? null
                  : () => _run((bytes) async {
                        await Printing.layoutPdf(
                          name: _fileName,
                          onLayout: (_) async => bytes,
                        );
                      }),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('حفظ والعودة للرئيسية',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: kTeal)),
              ),
            ),
          ],
        ),
        if (_busy)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x66FFFFFF),
              child: Center(child: CircularProgressIndicator(color: kTeal)),
            ),
          ),
      ]),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, {Color c = const Color(0xFFB9C8C5), double h = 4}) =>
        Container(
          height: h,
          width: w,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
        );
    return Container(
      width: 84,
      height: 112,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(40, c: kTeal, h: 6),
          bar(64),
          bar(50),
          bar(64),
          bar(44),
          bar(64),
          bar(34),
        ],
      ),
    );
  }
}
