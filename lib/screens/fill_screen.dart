import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'done_screen.dart';
import 'question_editor.dart';

/// الخطوة 3: تعبئة كل فرع بفقرات من البنك أو بكتابة فقرة جديدة.
class FillScreen extends StatefulWidget {
  const FillScreen({super.key, required this.draft, required this.step});

  final ExamDraft draft;

  /// رقم الخطوة داخل قائمة الفروع (من صفر).
  final int step;

  @override
  State<FillScreen> createState() => _FillScreenState();
}

class _FillScreenState extends State<FillScreen> {
  Difficulty? _diff;
  bool _allSubjects = false;

  ExamDraft get d => widget.draft;

  List<FillStep> get _steps => d.steps;

  int get _idx {
    final n = _steps.length;
    if (n == 0) return 0;
    return widget.step.clamp(0, n - 1).toInt();
  }

  FillStep get _cur => _steps[_idx];
  Branch get _branch => d.questions[_cur.q].branches[_cur.b];
  bool get _isLast => _idx >= _steps.length - 1;
  List<Question> get picked => _branch.picked;

  bool _isPicked(Question q) => picked.any((p) => p.id == q.id);

  void _toggle(Question q) {
    setState(() {
      if (_isPicked(q)) {
        picked.removeWhere((p) => p.id == q.id);
      } else {
        picked.add(q);
      }
    });
  }

  Future<void> _write() async {
    final state = context.read<AppState>();
    final q = await showQuestionEditor(
      context,
      type: _branch.type,
      subject: d.subject,
    );
    if (q == null || !mounted) return;
    await state.addQuestion(q);
    setState(() => picked.add(q));
  }

  List<Question> _available(AppState s) {
    final others = <String>{
      for (final q in d.questions)
        for (final b in q.branches)
          if (!identical(b, _branch)) ...b.picked.map((e) => e.id),
    };
    final subject = d.subject.trim();
    return s.bank.where((q) {
      if (q.type != _branch.type) return false;
      if (others.contains(q.id)) return false;
      if (!_allSubjects && subject.isNotEmpty && q.subject.trim() != subject) {
        return false;
      }
      if (_diff != null && q.difficulty != _diff) return false;
      return true;
    }).toList();
  }

  void _finish() {
    final empty = [
      for (final s in _steps)
        if (d.questions[s.q].branches[s.b].picked.isEmpty) d.stepLabel(s),
    ];
    if (empty.length == _steps.length) {
      snack(context, 'لم تختر أي فقرة. اختر سؤالاً واحداً على الأقل.');
      return;
    }
    if (empty.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('أسئلة بلا فقرات'),
          content: Text(
              'لم تُختر فقرات لـ: ${empty.join('، ')}. هل تحذفها من الورقة؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('سأكمل تعبئتها'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kTeal),
              onPressed: () {
                Navigator.pop(ctx);
                d.removeEmptyBranches();
                _openDone();
              },
              child: const Text('احذفها وأنشئ الورقة'),
            ),
          ],
        ),
      );
      return;
    }
    _openDone();
  }

  void _openDone() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DoneScreen(draft: d, isNew: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = _available(s);
    final hidden =
        picked.where((p) => !list.any((e) => e.id == p.id)).toList();
    final q = d.questions[_cur.q];
    final title = q.hasBranches
        ? 'السؤال ${_cur.q + 1} · الفرع ${branchLetter(_cur.b)}'
        : 'السؤال ${_cur.q + 1}';
    return Scaffold(
      appBar: AppBar(title: const Text('ورقة جديدة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Row(children: [
                  Expanded(child: StepBar(step: 3)),
                  SizedBox(width: 12),
                  Text('الخطوة 3 من 3',
                      style: TextStyle(fontSize: 13, color: kMuted)),
                ]),
                const SizedBox(height: 14),
                Text('تعبئة $title',
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w800)),
                Text(
                    '${_idx + 1} من ${_steps.length} · ${_branch.type.label} · ${marksLabel(_branch.marks)}',
                    style: const TextStyle(fontSize: 14, color: kMuted)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: Text(
                        'فقرات البنك (اخترت ${picked.length} من ${list.length + hidden.length})',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  TextButton.icon(
                    onPressed: _write,
                    icon: const Icon(Icons.add, color: kTeal),
                    label: const Text('كتابة سؤال',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: kTeal)),
                  ),
                ]),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(
                    label: 'كل الصعوبات',
                    selected: _diff == null,
                    onTap: () => setState(() => _diff = null),
                  ),
                  for (final df in Difficulty.values)
                    Pill(
                      label: df.label,
                      selected: _diff == df,
                      onTap: () => setState(() => _diff = df),
                    ),
                  Pill(
                    label: _allSubjects ? 'كل المواد' : 'مادة ${d.subject} فقط',
                    selected: _allSubjects,
                    onTap: () => setState(() => _allSubjects = !_allSubjects),
                  ),
                ]),
                const SizedBox(height: 12),
                if (list.isEmpty && picked.isEmpty)
                  AppCard(
                    child: Text(
                        s.bank.isEmpty
                            ? 'بنك أسئلتك فارغ. اضغط "كتابة سؤال" لإضافة أول فقرة، وستُحفظ في البنك لتستعملها لاحقاً.'
                            : 'لا توجد فقرات من هذا النوع في بنكك. اضغط "كتابة سؤال" لإضافة فقرة.',
                        style: const TextStyle(color: kMuted, height: 1.6)),
                  ),
                // الفقرات المختارة التي يخفيها الفلتر تبقى ظاهرة أولاً.
                for (final p in hidden)
                  _QTile(q: p, selected: true, onTap: () => _toggle(p)),
                for (final p in list)
                  _QTile(q: p, selected: _isPicked(p), onTap: () => _toggle(p)),
              ],
            ),
          ),
          BottomActions(children: [
            if (!_isLast)
              BigButton(
                label: 'التالي',
                outlined: true,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => FillScreen(draft: d, step: _idx + 1),
                )),
              ),
            BigButton(
              label: 'إنشاء الورقة',
              icon: Icons.check,
              onPressed: _finish,
            ),
          ]),
        ],
      ),
    );
  }
}

class _QTile extends StatelessWidget {
  const _QTile({required this.q, required this.selected, required this.onTap});

  final Question q;
  final bool selected;
  final VoidCallback onTap;

  Color get _diffBg {
    switch (q.difficulty) {
      case Difficulty.easy:
        return kTealBg;
      case Difficulty.medium:
        return const Color(0xFFFFF1D6);
      case Difficulty.hard:
        return const Color(0xFFFBE1DE);
    }
  }

  Color get _diffFg {
    switch (q.difficulty) {
      case Difficulty.easy:
        return const Color(0xFF0B5A4E);
      case Difficulty.medium:
        return const Color(0xFF7A4A00);
      case Difficulty.hard:
        return const Color(0xFF8A1F14);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: selected ? kTeal : kLine, width: selected ? 1.5 : 1),
            ),
            child: Row(children: [
              Checkbox(
                value: selected,
                onChanged: (_) => onTap(),
                activeColor: kTeal,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, height: 1.5)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, children: [
                      _Chip(q.difficulty.label, _diffBg, _diffFg),
                      _Chip('الفصل ${q.chapter}', const Color(0xFFEEF2F1), kMuted),
                    ]),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.bg, this.fg);

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label,
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
