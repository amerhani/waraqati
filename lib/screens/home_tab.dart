import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'done_screen.dart';
import 'info_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onSeeAllPapers});

  final VoidCallback onSeeAllPapers;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final recent = s.papers.take(3).toList();
    final name = s.teacher.isEmpty ? 'أستاذ' : 'أستاذ ${s.teacher}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: kTeal, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.description, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          const Text('ورقتي',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 16),
        Text('أهلاً $name',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const Text('ماذا تريد أن تُعدّ اليوم؟',
            style: TextStyle(fontSize: 15, color: kMuted)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              color: kTeal, borderRadius: BorderRadius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ورقة أسئلة جديدة',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 6),
              const Text('اختر عدد الأسئلة وسنصمّم لك الورقة جاهزة للطباعة.',
                  style: TextStyle(
                      fontSize: 14, height: 1.6, color: Color(0xEBFFFFFF))),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => InfoScreen(draft: s.newDraft()),
                )),
                icon: const Icon(Icons.arrow_back, size: 20),
                label: const Text('ابدأ الآن',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: Colors.white,
                  foregroundColor: kTeal,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: _Stat(
                  icon: Icons.edit_note,
                  value: '${s.papers.fold<int>(0, (a, p) => a + p.pickedCount)}',
                  label: 'سؤال كتبته')),
          const SizedBox(width: 12),
          Expanded(
              child: _Stat(
                  icon: Icons.description,
                  value: '${s.papers.length}',
                  label: 'ورقة محفوظة')),
        ]),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('آخر الأوراق',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            TextButton(
              onPressed: onSeeAllPapers,
              child: const Text('عرض الكل',
                  style: TextStyle(fontWeight: FontWeight.w700, color: kTeal)),
            ),
          ],
        ),
        if (recent.isEmpty)
          const AppCard(
            child: Text('لم تنشئ أي ورقة بعد. اضغط "ابدأ الآن" لإنشاء أول ورقة.',
                style: TextStyle(color: kMuted, height: 1.6)),
          ),
        for (final d in recent) ...[
          PaperTile(draft: d),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon: icon, size: 40),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(fontSize: 14, color: kMuted)),
        ],
      ),
    );
  }
}

/// سطر ورقة محفوظة (يُستعمل في الرئيسية وفي تبويب أوراقي).
class PaperTile extends StatelessWidget {
  const PaperTile({super.key, required this.draft, this.onDelete});

  final ExamDraft draft;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final total = draft.pickedCount;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => DoneScreen(draft: draft, isNew: false),
        )),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kLine),
          ),
          child: Row(children: [
            const IconBox(icon: Icons.description),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${draft.titleText} · ${draft.subject}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(
                      '${draft.grade} · ${questionsLabel(draft.count)} · ${marksLabel(draft.totalMarks)}'
                      ' · $total فقرة',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(friendlyDate(draft.createdAt),
                style: const TextStyle(fontSize: 13, color: kMuted)),
            if (onDelete != null)
              IconButton(
                tooltip: 'حذف الورقة',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: kMuted),
              ),
          ]),
        ),
      ),
    );
  }
}
