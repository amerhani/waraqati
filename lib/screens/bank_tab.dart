import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'question_editor.dart';

/// تبويب بنك الأسئلة: عرض وتصفية وإضافة وتعديل وحذف.
class BankTab extends StatefulWidget {
  const BankTab({super.key});

  @override
  State<BankTab> createState() => _BankTabState();
}

class _BankTabState extends State<BankTab> {
  QType? _type;
  String _query = '';

  Future<void> _add() async {
    final state = context.read<AppState>();
    final q = await showQuestionEditor(context, subject: state.subject);
    if (q != null) await state.addQuestion(q);
  }

  Future<void> _edit(Question q) async {
    final state = context.read<AppState>();
    final r = await showQuestionEditor(context, existing: q);
    if (r != null) await state.updateQuestion(r);
  }

  Future<void> _delete(Question q) async {
    final state = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف السؤال؟'),
        content: const Text('سيُحذف من البنك. الأوراق المحفوظة سابقاً لا تتأثر.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kTeal),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) await state.deleteQuestion(q.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.bank.where((q) {
      if (_type != null && q.type != _type) return false;
      if (_query.isNotEmpty && !q.text.contains(_query)) return false;
      return true;
    }).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: kTeal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('سؤال جديد',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 90),
        children: [
          const Text('بنك الأسئلة',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text('${s.bank.length} سؤال محفوظ على جهازك',
              style: const TextStyle(fontSize: 14, color: kMuted)),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: const InputDecoration(
              hintText: 'ابحث في الأسئلة',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Pill(
                label: 'الكل',
                selected: _type == null,
                onTap: () => setState(() => _type = null)),
            for (final t in QType.values)
              Pill(
                  label: t.label,
                  selected: _type == t,
                  onTap: () => setState(() => _type = t)),
          ]),
          const SizedBox(height: 12),
          if (list.isEmpty)
            AppCard(
              child: Text(
                  s.bank.isEmpty
                      ? 'بنكك فارغ. اضغط "سؤال جديد" لإضافة أول سؤال.'
                      : 'لا توجد أسئلة مطابقة.',
                  style: const TextStyle(color: kMuted, height: 1.6)),
            ),
          for (final q in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _edit(q),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: kLine),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.text,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    const TextStyle(fontSize: 15, height: 1.5)),
                            const SizedBox(height: 4),
                            Text(
                                '${q.type.label} · ${q.difficulty.label} · الفصل ${q.chapter}${q.subject.isEmpty ? '' : ' · ${q.subject}'}',
                                style: const TextStyle(
                                    fontSize: 12.5, color: kMuted)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'حذف السؤال',
                        onPressed: () => _delete(q),
                        icon: const Icon(Icons.delete_outline, color: kMuted),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
