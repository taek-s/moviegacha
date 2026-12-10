import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'ui/core/theme/app_theme.dart';
import 'ui/features/recommend/views/home_view.dart';

class MovieGachaApp extends StatelessWidget {
  const MovieGachaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '무비가챠',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: const Locale('ko'),
      supportedLocales: const <Locale>[Locale('ko'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeView(),
    );
  }
}
