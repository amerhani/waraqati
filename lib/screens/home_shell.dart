import 'package:flutter/material.dart';

import '../theme.dart';
import 'bank_tab.dart';
import 'home_tab.dart';
import 'papers_tab.dart';
import 'settings_tab.dart';

/// الهيكل الرئيسي: أربع تبويبات في الشريط السفلي.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            HomeTab(onSeeAllPapers: () => goTo(2)),
            const BankTab(),
            const PapersTab(),
            const SettingsTab(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: kMuted),
            selectedIcon: Icon(Icons.home, color: kTeal),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.layers_outlined, color: kMuted),
            selectedIcon: Icon(Icons.layers, color: kTeal),
            label: 'بنك الأسئلة',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined, color: kMuted),
            selectedIcon: Icon(Icons.description, color: kTeal),
            label: 'أوراقي',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune, color: kMuted),
            selectedIcon: Icon(Icons.tune, color: kTeal),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
