import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'domain/repositories/settings_repository.dart';
import 'ui/app_providers.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/recommend/views/home_view.dart';

class MovieGachaApp extends ConsumerWidget {
  const MovieGachaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice = ref.watch(themeChoiceProvider).asData?.value ?? ThemeChoice.dark;
    return MaterialApp(
      title: '무비가챠',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // 다크가 기본입니다. 정보 화면에서 라이트나 "기기 설정"으로 바꿀 수 있습니다.
      themeMode: switch (choice) {
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.system => ThemeMode.system,
      },
      locale: const Locale('ko'),
      supportedLocales: const <Locale>[Locale('ko'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        // edge-to-edge: 상태 바와 내비게이션 바는 투명하게 두고, 아이콘 색만 테마에 맞춥니다.
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          // 한글 줄 높이를 글자 위아래로 고르게 나눕니다(디자인 시스템 3절).
          child: DefaultTextHeightBehavior(
            textHeightBehavior: const TextHeightBehavior(
              leadingDistribution: TextLeadingDistribution.even,
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: const HomeView(),
    );
  }
}
