import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/header_editor.dart';
import 'preview_screen.dart';

/// تعديل ترويسة ورقة محفوظة: إضافة أو حذف أي جزء منها.
class HeaderScreen extends StatelessWidget {
  const HeaderScreen({super.key, required this.draft});

  final ExamDraft draft;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('ترويسة الورقة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Text('ما يظهر أعلى الورقة',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const Text('أوقف أي جزء لا تريده، أو أضف الشعار.',
                    style: TextStyle(fontSize: 14, color: kMuted)),
                const SizedBox(height: 14),
                HeaderEditor(
                  draft: draft,
                  onChanged: () => state.updatePaper(draft),
                ),
              ],
            ),
          ),
          BottomActions(children: [
            BigButton(
              label: 'معاينة الورقة',
              icon: Icons.visibility_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PreviewScreen(draft: draft)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
