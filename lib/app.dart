import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';

class MaobuResumeApp extends StatelessWidget {
  const MaobuResumeApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ValueListenableBuilder<int>(
        valueListenable: state.settingsTick,
        builder: (context, tick, child) {
          return MaterialApp(
            title: '鸡煲简历',
            debugShowCheckedModeBanner: false,
            themeMode: state.themeMode,
            theme: _buildTheme(state.seedColor, Brightness.light),
            darkTheme: _buildTheme(state.seedColor, Brightness.dark),
            locale: const Locale('zh', 'CN'),
            supportedLocales: const <Locale>[
              Locale('zh', 'CN'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}

ThemeData _buildTheme(Color seed, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  return ThemeData(useMaterial3: true, colorScheme: scheme);
}
