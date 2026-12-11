import 'package:flutter/foundation.dart' show LicenseEntry, LicenseParagraph, LicenseRegistry;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moviegacha/app.dart';
import 'package:moviegacha/domain/grading/movie_grade.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/repositories/settings_repository.dart';
import 'package:moviegacha/ui/app_providers.dart';
import 'package:moviegacha/ui/core/theme/app_theme.dart';
import 'package:moviegacha/ui/core/theme/font_licenses.dart';
import 'package:moviegacha/ui/core/theme/theme_extensions.dart';
import 'package:moviegacha/ui/core/widgets/clamped_text.dart';
import 'package:moviegacha/ui/core/widgets/grade_badge.dart';
import 'package:moviegacha/ui/core/widgets/grade_card_frame.dart';
import 'package:moviegacha/ui/core/widgets/info_chip.dart';
import 'package:moviegacha/ui/core/widgets/score_tile.dart';
import 'package:moviegacha/ui/core/widgets/section_header.dart';
import 'package:moviegacha/ui/features/recommend/views/draw_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_fonts.dart';

Widget _app(Brightness brightness, {double textScale = 1}) {
  final theme = brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light();
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              for (final tier in GradeTier.values) ...<Widget>[
                GradeBadge(tier: tier, score: 91.3, size: GradeBadgeSize.lg),
                GradeBadge(tier: tier),
                GradeCardFrame(
                  tier: tier,
                  child: const SizedBox(height: 80, width: double.infinity),
                ),
                const SizedBox(height: 12),
              ],
              const InfoChip('코미디', icon: Icons.public),
              const SectionHeader('줄거리', trailing: Text('x')),
              const ScoreGrid(
                ratings: <RatingScore>[
                  RatingScore(source: 'TMDB', value: '8.5/10'),
                  RatingScore(source: 'IMDb', value: '8.5/10'),
                  RatingScore(source: 'Rotten Tomatoes', value: '99%'),
                  RatingScore(source: 'Metacritic', value: '96/100'),
                ],
              ),
              ClampedText(
                '${'가나다라마바사 ' * 60}\n\n${'둘째 문단 ' * 30}',
                style: const TextStyle(fontSize: 15, height: 1.65),
              ),
              FilterChip(label: const Text('드라마'), selected: true, onSelected: (_) {}),
              FilterChip(label: const Text('스릴러'), selected: false, onSelected: (_) {}),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.open_in_new),
                label: const Text('네이버'),
              ),
              FilledButton(onPressed: () {}, child: const Text('확인')),
              Switch(value: true, onChanged: (_) {}),
              for (final extended in <bool>[true, false])
                DrawButton(
                  extended: extended,
                  busy: false,
                  enabled: true,
                  pulseCycles: 0,
                  onPressed: () {},
                ),
              DrawButton(
                extended: true,
                busy: true,
                enabled: true,
                pulseCycles: 0,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadPretendard);

  for (final brightness in Brightness.values) {
    testWidgets('design system smoke (${brightness.name})', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(brightness));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('더보기'), findsOneWidget);
      await tester.tap(find.text('더보기'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('접기'), findsOneWidget);
      await tester.tap(find.text('접기'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('더보기'), findsOneWidget);
    });
  }

  test('grade thresholds', () {
    expect(GradeTier.fromScore(85), GradeTier.ssr);
    expect(GradeTier.fromScore(84.9), GradeTier.sr);
    expect(GradeTier.fromScore(75), GradeTier.sr);
    expect(GradeTier.fromScore(65), GradeTier.r);
    expect(GradeTier.fromScore(64.9), GradeTier.n);
  });

  testWidgets('both themes carry grade, rating and fab extensions', (WidgetTester tester) async {
    for (final theme in <ThemeData>[AppTheme.dark(), AppTheme.light()]) {
      expect(theme.extension<GradeColors>(), isNotNull);
      expect(theme.extension<RatingAccents>(), isNotNull);
      expect(theme.extension<GachaFabColors>(), isNotNull);
      expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
    }
    expect(AppTheme.dark().brightness, Brightness.dark);
    expect(AppTheme.light().brightness, Brightness.light);
    // 폰트는 Pretendard 하나입니다(Gmarket 없음).
    expect(AppTheme.dark().textTheme.bodyMedium?.fontFamily, 'Pretendard');
    expect(AppTheme.dark().textTheme.titleLarge?.fontFamily, 'Pretendard');
  });

  testWidgets('grade badge sizes are 24 / 28 / 36 and the score is shown next to the tier', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Column(
            children: <Widget>[
              GradeBadge(key: const Key('sm'), tier: GradeTier.sr, size: GradeBadgeSize.sm),
              GradeBadge(key: const Key('md'), tier: GradeTier.sr, size: GradeBadgeSize.md),
              GradeBadge(
                key: const Key('lg'),
                tier: GradeTier.ssr,
                score: 91.3,
                size: GradeBadgeSize.lg,
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('sm'))).height, 24);
    expect(tester.getSize(find.byKey(const Key('md'))).height, 28);
    expect(tester.getSize(find.byKey(const Key('lg'))).height, 36);
    expect(find.text('SSR'), findsOneWidget);
    expect(find.text('91.3'), findsOneWidget);
  });

  test('score tiles parse the rating text of every source', () {
    const ratings = <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10'),
      RatingScore(source: 'Rotten Tomatoes', value: '99%'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ];
    final tmdb = parseRating(ratings, RatingSource.tmdb)!;
    expect((tmdb.value, tmdb.max, tmdb.unit), (8.5, 10.0, '/ 10'));
    final rt = parseRating(ratings, RatingSource.rottenTomatoes)!;
    expect((rt.value, rt.max, rt.unit), (99.0, 100.0, '%'));
    expect(parseRating(ratings, RatingSource.metacritic)!.unit, '/ 100');
    expect(parseRating(ratings, RatingSource.imdb), isNull);
  });

  testWidgets('score grid is always 2x2 and falls back to one column for huge text', (
    WidgetTester tester,
  ) async {
    const ratings = <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ];
    Future<void> pump(double scale) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const Scaffold(body: ScoreGrid(ratings: ratings)),
          ),
        ),
      );
    }

    await pump(1);
    // 미터 채움이 실제로 그려집니다(높이 3, 너비 = 점수/만점 비율).
    final fill = find.descendant(
      of: find.byKey(const Key('score_tile_tmdb')),
      matching: find.byType(FractionallySizedBox),
    );
    final fillSize = tester.getSize(fill);
    expect(fillSize.height, 3);
    final tileWidth = tester.getSize(find.byKey(const Key('score_tile_tmdb'))).width - 24;
    expect(fillSize.width, closeTo(tileWidth * 0.85, 0.5));

    Offset topLeft(RatingSource s) => tester.getTopLeft(find.byKey(Key('score_tile_${s.name}')));
    expect(topLeft(RatingSource.tmdb).dy, topLeft(RatingSource.imdb).dy);
    expect(topLeft(RatingSource.rottenTomatoes).dy, greaterThan(topLeft(RatingSource.tmdb).dy));
    expect(find.text('—'), findsNWidgets(2)); // IMDb·Rotten Tomatoes 점수 없음
    await pump(1.5);
    expect(topLeft(RatingSource.imdb).dx, topLeft(RatingSource.tmdb).dx);
  });

  testWidgets('clamped text hides the toggle when the text is short', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: ClampedText('짧은 글', style: TextStyle(fontSize: 15))),
      ),
    );
    expect(find.text('더보기'), findsNothing);
  });

  testWidgets('card frame draws a glow for SSR and a plain border for N', (
    WidgetTester tester,
  ) async {
    Future<void> pump(GradeTier tier) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: GradeCardFrame(
                tier: tier,
                child: const SizedBox(width: 200, height: 100),
              ),
            ),
          ),
        ),
      );
    }

    await pump(GradeTier.ssr);
    final ssrSize = tester.getSize(find.byType(GradeCardFrame));
    await pump(GradeTier.n);
    final nSize = tester.getSize(find.byType(GradeCardFrame));
    expect(ssrSize.width, greaterThan(nSize.width)); // SSR 프레임이 더 두껍습니다(1.5 vs 1dp).
  });

  testWidgets('draw button sizes: 136 wide idle, 156 drawing, 56 collapsed', (
    WidgetTester tester,
  ) async {
    Future<void> pump({required bool extended, required bool busy}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            floatingActionButton: DrawButton(
              extended: extended,
              busy: busy,
              enabled: true,
              pulseCycles: 0,
              onPressed: () {},
            ),
          ),
        ),
      );
    }

    final button = find.byKey(const Key('recommend_button'));
    await pump(extended: true, busy: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getSize(button), const Size(136, 56));
    await pump(extended: true, busy: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getSize(button), const Size(156, 56));
    await pump(extended: false, busy: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getSize(button), const Size(56, 56));
  });

  testWidgets('the app starts in dark and the theme choice can be changed', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final settings = MemorySettingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[settingsRepositoryProvider.overrideWithValue(settings)],
        child: const MovieGachaApp(),
      ),
    );
    await tester.pump();
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, Brightness.dark);

    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    await container.read(themeChoiceProvider.notifier).set(ThemeChoice.light);
    await tester.pump();
    expect(app().themeMode, ThemeMode.light);
    expect(settings.themeChoice, ThemeChoice.light);
    await container.read(themeChoiceProvider.notifier).set(ThemeChoice.system);
    await tester.pump();
    expect(app().themeMode, ThemeMode.system);
    expect(ThemeChoice.fromName('nonsense'), ThemeChoice.dark);
  });

  testWidgets('the Pretendard OFL license is registered for the license page', (
    WidgetTester tester,
  ) async {
    registerFontLicenses();
    registerFontLicenses(); // 두 번 불러도 한 번만 등록됩니다.
    final entries = <LicenseEntry>[];
    await tester.runAsync(() async {
      await for (final entry in LicenseRegistry.licenses) {
        if (entry.packages.contains('Pretendard')) {
          entries.add(entry);
        }
      }
    });
    expect(entries, hasLength(1));
    final text = entries.single.paragraphs.map<String>((LicenseParagraph p) => p.text).join(' ');
    expect(text, contains('SIL OPEN FONT LICENSE'));
  });
}
