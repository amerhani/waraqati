import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'fill_screen.dart';

/// الخطوة 2: عدد الأسئلة وأنواعها وتوزيع الدرجات.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  ExamDraft get d => widget.draft;

  void _setCount(int n) => setState(() => d.setCount(n));

  Future<void> _pickType(int i) async {
    final t = await showModalBottomSheet<QType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in QType.values)
              ListTile(
                minVerticalPadding: 14,
                title: Text(t.label,
                    style: TextStyle(
                        fontWeight:
                            t == d.types[i] ? FontWeight.w800 : FontWeight.w400,
                        color: t == d.types[i] ? kTeal : kInk)),
                trailing: t == d.types[i]
                    ? const Icon(Icons.check, color: kTeal)
                    : null,
                onTap: () => Navigator.pop(ctx, t),
              ),
          ],
        ),
      ),
    );
    if (t != null) setState(() => d.setType(i, t));
  }

  void _changeMarks(int i, int delta) {
    setState(() {
      d.marks[i] = (d.marks[i] + delta).clamp(0, 1000).toInt();
      d.totalMarks = d.marks.fold<int>(0, (a, b) => a + b);
    });
  }

  void _toggleAuto(bool v) {
    setState(() {
      d.autoMarks = v;
      if (v) d.redistribute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final even = d.totalMarks % d.count == 0;
    final autoHint = even
        ? '${d.totalMarks} درجة ÷ ${questionsLabel(d.count)} = ${marksLabel(d.totalMarks ~/ d.count)} لكل سؤال'
        : 'توزّع ${d.totalMarks} درجة على ${questionsLabel(d.count)} (الباقي للأسئلة الأولى)';
    return Scaffold(
      appBar: AppBar(title: const Text('ورقة جديدة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Row(children: [
                  Expanded(child: StepBar(step: 2)),
                  SizedBox(width: 12),
                  Text('الخطوة 2 من 3',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ]),
                const SizedBox(height: 14),
                const Text('عدد الأسئلة وأنواعها',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(children: [
                    Row(children: [
                      const Expanded(
                        child: Text('عدد الأسئلة',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      IconButton.filled(
                        tooltip: 'زيادة',
                        style: IconButton.styleFrom(
                            backgroundColor: kTeal,
                            minimumSize: const Size(44, 44)),
                        onPressed: d.count >= 15 ? null : () => _setCount(d.count + 1),
                        icon: const Icon(Icons.add),
                      ),
                      SizedBox(
                        width: 52,
                        child: Text('${d.count}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 32, fontWeight: FontWeight.w800)),
                      ),
                      IconButton.outlined(
                        tooltip: 'إنقاص',
                        style: IconButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            side: const BorderSide(color: kField, width: 1.5)),
                        onPressed: d.count <= 1 ? null : () => _setCount(d.count - 1),
                        icon: const Icon(Icons.remove),
                      ),
                    ]),
                    const Divider(height: 24),
                    SwitchRow(
                      title: 'توزيع الدرجات تلقائياً',
                      subtitle: d.autoMarks
                          ? autoHint
                          : 'عدّل درجة كل سؤال بنفسك، والمجموع يتحدّث.',
                      value: d.autoMarks,
                      onChanged: _toggleAuto,
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('نوع كل سؤال',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Text('المجموع: ${marksLabel(d.totalMarks)}',
                        style: const TextStyle(fontSize: 13, color: kMuted)),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < d.count; i++) ...[
                  _row(i),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: 'التالي: تعبئة الأسئلة',
              icon: Icons.arrow_back,
              onPressed: () {
                if (d.marks.any((m) => m <= 0)) {
                  snack(context, 'يجب أن تكون درجة كل سؤال أكبر من صفر.');
                  return;
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => FillScreen(draft: d, index: 0),
                ));
              },
            ),
          ]),
        ],
      ),
    );
  }

  Widget _row(int i) {
    return Container(
      height: 60,
      padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kLine),
      ),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration:
              const BoxDecoration(color: kTealBg, shape: BoxShape.circle),
          child: Text('${i + 1}',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: kTeal)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () => _pickType(i),
            child: Row(children: [
              Flexible(
                child: Text(d.types[i].label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              const Icon(Icons.keyboard_arrow_down, color: kMuted),
            ]),
          ),
        ),
        if (d.autoMarks)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: kBg, borderRadius: BorderRadius.circular(10)),
            child: Text(marksLabel(d.marks[i]),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          )
        else ...[
          IconButton(
            tooltip: 'زيادة الدرجة',
            onPressed: () => _changeMarks(i, 1),
            icon: const Icon(Icons.add_circle_outline, color: kTeal),
          ),
          Text('${d.marks[i]}',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          IconButton(
            tooltip: 'إنقاص الدرجة',
            onPressed: d.marks[i] <= 0 ? null : () => _changeMarks(i, -1),
            icon: const Icon(Icons.remove_circle_outline, color: kMuted),
          ),
        ],
      ]),
    );
  }
}
