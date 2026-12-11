import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'done_screen.dart';
import 'preview_screen.dart';
import 'question_editor.dart';

/// الخطوة 3: كتابة أسئلة كل فرع مباشرة في الورقة (تُستعمل أيضاً لتعديل ورقة محفوظة).
class FillScreen extends StatefulWidget {
  const FillScreen(
      {super.key, required this.draft, required this.step, this.editing = false});

  /// true عند تعديل ورقة محفوظة: الزر الأخير "تم" يرجع للخلف.
  final bool editing;

  final ExamDraft draft;

  /// رقم الخطوة داخل قائمة الفروع (من صفر).
  final int step;

  @override
  State<FillScreen> createState() => _FillScreenState();
}

class _FillScreenState extends State<FillScreen> {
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

  Future<void> _write({Question? existing}) async {
    var again = true;
    var cur = existing;
    while (again) {
      final r = await showQuestionEditor(
        context,
        existing: cur,
        type: _branch.type,
        subject: d.subject,
        ltr: d.isEn,
      );
      if (r == null || !mounted) return;
      setState(() {
        final i = picked.indexWhere((p) => p.id == r.question.id);
        if (i >= 0) {
          picked[i] = r.question;
        } else {
          picked.add(r.question);
        }
      });
      again = r.another;
      cur = null;
    }
  }

  void _delete(Question q) =>
      setState(() => picked.removeWhere((p) => p.id == q.id));

  void _finish() {
    final empty = [
      for (final s in _steps)
        if (d.questions[s.q].branches[s.b].picked.isEmpty) d.stepLabel(s),
    ];
    if (empty.length == _steps.length) {
      snack(context, 'لم تكتب أي سؤال. اكتب سؤالاً واحداً على الأقل.');
      return;
    }
    if (empty.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('أسئلة بلا فقرات'),
          content: Text(
              'لم تُكتب فقرات لـ: ${empty.join('، ')}. هل تحذفها من الورقة؟'),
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
    if (widget.editing) {
      var c = 0;
      Navigator.of(context).popUntil((r) => c++ >= _idx + 1);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DoneScreen(draft: d, isNew: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final q = d.questions[_cur.q];
    final title = q.hasBranches
        ? 'السؤال ${_cur.q + 1} · الفرع ${branchLetter(_cur.b)}'
        : 'السؤال ${_cur.q + 1}';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editing ? 'تعديل الأسئلة' : 'ورقة جديدة'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PreviewScreen(draft: d))),
            icon: const Icon(Icons.visibility_outlined, color: kTeal),
            label: const Text('معاينة',
                style: TextStyle(fontWeight: FontWeight.w700, color: kTeal)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                if (!widget.editing) ...[
                  const Row(children: [
                    Expanded(child: StepBar(step: 3)),
                    SizedBox(width: 12),
                    Text('الخطوة 3 من 3',
                        style: TextStyle(fontSize: 13, color: kMuted)),
                  ]),
                  const SizedBox(height: 14),
                ],
                Text('اكتب أسئلة $title',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800)),
                Text(
                    '${_idx + 1} من ${_steps.length} · ${_branch.type.label} · ${marksLabel(_branch.marks)}',
                    style: const TextStyle(fontSize: 14, color: kMuted)),
                const SizedBox(height: 14),
                BigButton(
                  label: picked.isEmpty ? 'اكتب أول سؤال' : 'إضافة سؤال',
                  icon: Icons.add,
                  outlined: true,
                  onPressed: () => _write(),
                ),
                const SizedBox(height: 12),
                if (picked.isEmpty)
                  const AppCard(
                    child: Text('لم تكتب أي سؤال في هذا الفرع بعد.',
                        style: TextStyle(color: kMuted, height: 1.6)),
                  ),
                for (final p in picked)
                  _QTile(
                    q: p,
                    onEdit: () => _write(existing: p),
                    onDelete: () => _delete(p),
                  ),
              ],
            ),
          ),
          BottomActions(children: [
            if (!_isLast)
              BigButton(
                label: 'التالي',
                outlined: true,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      FillScreen(draft: d, step: _idx + 1, editing: widget.editing),
                )),
              ),
            BigButton(
              label: widget.editing ? 'تم' : 'إنشاء الورقة',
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
  const _QTile({required this.q, required this.onEdit, required this.onDelete});

  final Question q;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kLine),
        ),
        child: Row(children: [
          Expanded(
            child: Text(q.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, height: 1.5)),
          ),
          IconButton(
            tooltip: 'تعديل',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, color: kTeal),
          ),
          IconButton(
            tooltip: 'حذف',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: kMuted),
          ),
        ]),
      ),
    );
  }
}
