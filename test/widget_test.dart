import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:waraqati/main.dart';
import 'package:waraqati/state.dart';

void main() {
  testWidgets('الشاشة الرئيسية تظهر وفيها زر ابدأ', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.create();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const WaraqatiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ورقة أسئلة جديدة'), findsOneWidget);
    expect(find.text('ابدأ الآن'), findsOneWidget);
  });
}
