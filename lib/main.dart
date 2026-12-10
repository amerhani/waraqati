import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.create();
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const WaraqatiApp(),
    ),
  );
}

class WaraqatiApp extends StatelessWidget {
  const WaraqatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final factor = context.select<AppState, double>((s) => s.appTextFactor);
    return MaterialApp(
      title: 'ورقتي',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        // على الحاسوب تبقى الواجهة في عمود بعرض مريح بدل التمدد على كامل الشاشة.
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(factor)),
          child: ColoredBox(
            color: kBg,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: const HomeShell(),
    );
  }
}
