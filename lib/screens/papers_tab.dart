import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home_tab.dart';

/// تبويب أوراقي: كل الأوراق المحفوظة.
class PapersTab extends StatelessWidget {
  const PapersTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        const Text('أوراقي',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        Text('${s.papers.length} ورقة محفوظة',
            style: const TextStyle(fontSize: 14, color: kMuted)),
        const SizedBox(height: 14),
        if (s.papers.isEmpty)
          const AppCard(
            child: Text('لا توجد أوراق محفوظة بعد.',
                style: TextStyle(color: kMuted)),
          ),
        for (final d in s.papers) ...[
          PaperTile(
            draft: d,
            onDelete: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('حذف الورقة؟'),
                  content: Text('ستُحذف "${d.titleText} · ${d.subject}" نهائياً.'),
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
              if (ok == true) await s.deletePaper(d.id);
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
