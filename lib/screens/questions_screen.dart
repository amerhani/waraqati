import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'fill_screen.dart';

/// الخطوة 2: عدد الأسئلة وأنواعها وفروعها وتوزيع الدرجات.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

const _enPresets = [
  'Answer the following:',
  'Complete the following sentences with suitable word:',
  'Choose between brackets:',
  'Do as required:',
  'Write the missing words:',
  'Re-write the following sentence using punctuation marks:',
];

class _QuestionsScreenState extends State<QuestionsScreen> {
  int _rev = 0;

  ExamDraft get d => widget.draft;

  void _setCount(int n) => setState(() => d.setCount(n));

  Future<void> _pickType(int qi, int bi) async {
    final current = d.questions[qi].branches[bi].type;
    final t = await showModalBottomSheet<QType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in QType.values)
              if (kPickableTypes.contains(t) || t == current)
              ListTile(
                minVerticalPadding: 14,
                title: Text(t.label,
                    style: TextStyle(
                        fontWeight:
                            t == current ? FontWeight.w800 : FontWeight.w400,
                        color: t == current ? kTeal : kInk)),
                trailing:
                    t == current ? const Icon(Icons.check, color: kTeal) : null,
                onTap: () => Navigator.pop(ctx, t),
              ),
          ],
        ),
      ),
    );
    if (t != null) setState(() => d.setBranchType(qi, bi, t));
  }

  void _changeMarks(int qi, int bi, int delta) {
    setState(() {
      final b = d.questions[qi].branches[bi];
      b.marks = (b.marks + delta).clamp(0, 1000).toInt();
      d.syncTotal();
    });
  }

  void _toggleAuto(bool v) {
    setState(() {
      d.autoMarks = v;
      if (v) d.autoDistribute();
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
                        onPressed:
                            d.count >= 15 ? null : () => _setCount(d.count + 1),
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
                        onPressed:
                            d.count <= 1 ? null : () => _setCount(d.count - 1),
                        icon: const Icon(Icons.remove),
                      ),
                    ]),
                    const Divider(height: 24),
                    SwitchRow(
                      title: 'توزيع الدرجات تلقائياً',
                      subtitle: d.autoMarks
                          ? autoHint
                          : 'عدّل درجة كل فرع بنفسك، والمجموع يتحدّث.',
                      value: d.autoMarks,
                      onChanged: _toggleAuto,
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('نوع كل سؤال وفروعه',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Text('المجموع: ${marksLabel(d.totalMarks)}',
                        style: const TextStyle(fontSize: 13, color: kMuted)),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < d.count; i++) ...[
                  _questionCard(i),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: 'التالي: تعبئة الأسئلة',
              icon: Icons.arrow_back,
              onPressed: () {
                final bad = d.questions.any((q) => q.branches.any((b) => b.marks <= 0));
                if (bad) {
                  snack(context, 'يجب أن تكون درجة كل فرع أكبر من صفر.');
                  return;
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => FillScreen(draft: d, step: 0),
                ));
              },
            ),
          ]),
        ],
      ),
    );
  }

  Widget _questionCard(int qi) {
    final q = d.questions[qi];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration:
                  const BoxDecoration(color: kTealBg, shape: BoxShape.circle),
              child: Text('${qi + 1}',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: kTeal)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text('السؤال ${qi + 1}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: kBg, borderRadius: BorderRadius.circular(10)),
              child: Text(marksLabel(q.marks),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 8),
          TextFormField(
            key: ObjectKey(q),
            initialValue: q.title,
            onChanged: (v) => q.title = v,
            decoration: InputDecoration(
              labelText: 'عنوان السؤال (اختياري)',
              hintText: d.isEn ? 'Grammar' : 'مثال: القواعد',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          for (var bi = 0; bi < q.branches.length; bi++) ...[
            _branchRow(qi, bi),
            const SizedBox(height: 6),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: q.branches.length >= 6
                  ? null
                  : () => setState(
                      () => d.setBranchCount(qi, q.branches.length + 1)),
              icon: const Icon(Icons.add, size: 20, color: kTeal),
              label: Text(
                q.hasBranches ? 'إضافة فرع آخر' : 'إضافة فروع (أ، ب، ج)',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: kTeal, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _branchRow(int qi, int bi) {
    final q = d.questions[qi];
    final b = q.branches[bi];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _branchTop(qi, bi),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: ValueKey('i${identityHashCode(b)}-$_rev'),
                initialValue: b.instruction,
                onChanged: (v) => b.instruction = v,
                maxLines: null,
                decoration: InputDecoration(
                  labelText: 'صيغة السؤال (اختياري)',
                  hintText: d.isEn
                      ? 'Do as required: [5 Only]'
                      : 'اتركها فارغة لتُكتب الصيغة التلقائية',
                  isDense: true,
                ),
              ),
              if (d.isEn) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final p in _enPresets)
                    Pill(
                      label: p,
                      selected: b.instruction == p,
                      onTap: () => setState(() {
                        b.instruction = p;
                        _rev++;
                      }),
                    ),
                ]),
              ],
              if (b.type == QType.fillBlank) ...[
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('w${b.hashCode}'),
                  initialValue: b.words,
                  onChanged: (v) => b.words = v,
                  maxLines: null,
                  decoration: InputDecoration(
                    labelText: 'كلمات الإسقاط (افصل بينها بفاصلة)',
                    hintText: d.isEn ? 'clerk, profit, spilled' : 'كلمة، كلمة، كلمة',
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              if (d.answerOnPaper)
              Row(children: [
                const Expanded(
                  child: Text('أسطر الإجابة تحت كل فقرة',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'إنقاص',
                  onPressed: b.lineCount <= 0
                      ? null
                      : () => setState(() => b.lines = b.lineCount - 1),
                  icon: const Icon(Icons.remove_circle_outline, color: kMuted),
                ),
                SizedBox(
                  width: 24,
                  child: Text('${b.lineCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'زيادة',
                  onPressed: b.lineCount >= 8
                      ? null
                      : () => setState(() => b.lines = b.lineCount + 1),
                  icon: const Icon(Icons.add_circle_outline, color: kTeal),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _branchTop(int qi, int bi) {
    final q = d.questions[qi];
    final b = q.branches[bi];
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        if (q.hasBranches)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Text('${branchLetter(bi)})',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: kTeal)),
          ),
        Expanded(
          child: InkWell(
            onTap: () => _pickType(qi, bi),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: AlignmentDirectional.centerStart,
              child: Row(children: [
                Flexible(
                  child: Text(b.type.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                const Icon(Icons.keyboard_arrow_down, color: kMuted),
              ]),
            ),
          ),
        ),
        if (d.autoMarks)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(marksLabel(b.marks),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          )
        else ...[
          IconButton(
            tooltip: 'زيادة الدرجة',
            visualDensity: VisualDensity.compact,
            onPressed: () => _changeMarks(qi, bi, 1),
            icon: const Icon(Icons.add_circle_outline, color: kTeal),
          ),
          Text('${b.marks}',
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          IconButton(
            tooltip: 'إنقاص الدرجة',
            visualDensity: VisualDensity.compact,
            onPressed: b.marks <= 0 ? null : () => _changeMarks(qi, bi, -1),
            icon: const Icon(Icons.remove_circle_outline, color: kMuted),
          ),
        ],
        if (q.hasBranches)
          IconButton(
            tooltip: 'حذف الفرع',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => d.removeBranch(qi, bi)),
            icon: const Icon(Icons.close, color: kMuted, size: 20),
          ),
      ]),
    );
  }
}
