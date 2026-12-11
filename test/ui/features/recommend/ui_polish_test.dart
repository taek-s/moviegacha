import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moviegacha/app.dart';
import 'package:moviegacha/domain/models/discover_page.dart';
import 'package:moviegacha/domain/models/genre.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:moviegacha/domain/models/watch_provider.dart';
import 'package:moviegacha/domain/repositories/archive_repository.dart';
import 'package:moviegacha/domain/repositories/filter_repository.dart';
import 'package:moviegacha/domain/repositories/movie_repository.dart';
import 'package:moviegacha/domain/repositories/settings_repository.dart';
import 'package:moviegacha/domain/translation/translation_service.dart';
import 'package:moviegacha/domain/use_cases/recommend_movie.dart';
import 'package:moviegacha/ui/app_providers.dart';
import 'package:moviegacha/ui/core/theme/app_theme.dart';
import 'package:moviegacha/ui/features/recommend/views/draw_button.dart';
import 'package:moviegacha/ui/features/recommend/views/grade_reveal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/sample_movie.dart';
import '../../../support/scripted_movie_selector.dart';

class _Translator implements TranslationService {
  final List<String> calls = <String>[];

  @override
  Future<String> translate(String text) async {
    calls.add(text);
    return '한국어:${text.split(' ').first}';
  }
}

MovieDetail _movie(int id) {
  final base = sampleMovie(id: id, title: id == 1 ? '기생충' : '올드보이');
  return MovieDetail(
    id: base.id,
    title: base.title,
    originalTitle: base.originalTitle,
    year: base.year,
    runtimeMinutes: base.runtimeMinutes,
    genres: base.genres,
    directors: base.directors,
    cast: base.cast,
    overview: '긴 줄거리입니다. ' * 60,
    ratings: base.ratings,
    reviews: base.reviews,
    criticQuotes: const <CriticQuote>[
      CriticQuote(source: 'Metacritic', text: 'Metacritic 96/100'),
      CriticQuote(
        source: 'TMDB 리뷰',
        text: 'Brilliant social satire that keeps you guessing until the end.',
        author: 'ada',
      ),
    ],
    flatrate: base.flatrate,
    rent: const <WatchOffer>[],
    buy: const <WatchOffer>[],
    originCountryCode: 'KR',
    originalLanguageCode: 'ko',
    justWatchLink: base.justWatchLink,
  );
}

class _Repo implements MovieRepository {
  @override
  Future<DiscoverPage> discover({required Map<String, String> query, required int page}) async =>
      DiscoverPage(
        page: 1,
        totalPages: 1,
        totalResults: 2,
        results: <MovieSummary>[
          sampleSummary(id: 1, title: '기생충'),
          sampleSummary(id: 2, title: '올드보이'),
        ],
      );

  @override
  Future<MovieDetail> movieDetail(int id) async => _movie(id);

  @override
  Future<List<Genre>> genres() async => const <Genre>[
    Genre(id: 18, name: '드라마'),
    Genre(id: 53, name: '스릴러'),
  ];

  @override
  Future<List<PersonHit>> searchPeople(String query) async => const <PersonHit>[];

  @override
  Future<List<StreamingProvider>> watchProviders() async => const <StreamingProvider>[];
}

class _Filters implements FilterRepository {
  _Filters([this.value = MovieFilters.empty]);

  MovieFilters value;

  @override
  Future<MovieFilters> load() async => value;

  @override
  Future<void> save(MovieFilters filters) async {
    value = filters;
  }
}

const double _bottomInset = 48; // 3버튼 내비게이션 바 높이쯤

Future<void> _pump(
  WidgetTester tester, {
  _Translator? translator,
  MovieFilters filters = MovieFilters.empty,
  double bottomInset = 0,
  bool autoTranslate = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  if (bottomInset > 0) {
    tester.view.padding = FakeViewPadding(bottom: bottomInset);
    tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
    tester.view.systemGestureInsets = FakeViewPadding(bottom: bottomInset);
  }
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetSystemGestureInsets);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final settings = MemorySettingsRepository(autoTranslate: autoTranslate);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        movieRepositoryProvider.overrideWithValue(_Repo()),
        filterRepositoryProvider.overrideWithValue(_Filters(filters)),
        archiveRepositoryProvider.overrideWithValue(MemoryArchiveRepository()),
        settingsRepositoryProvider.overrideWithValue(settings),
        translationServiceProvider.overrideWithValue(translator ?? _Translator()),
        recommendMovieProvider.overrideWith((Ref ref) {
          return RecommendMovie(
            repository: ref.watch(movieRepositoryProvider),
            selector: ScriptedMovieSelector(
              pages: const <int>[1, 1],
              itemIndexes: const <int>[0, 0],
            ),
          );
        }),
      ],
      child: const MovieGachaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _draw(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('recommend_button')));
  await tester.pumpAndSettle();
}

ScrollPosition _cardScroll(WidgetTester tester) {
  final scrollable = find
      .descendant(
        of: find.byKey(const Key('result_scroll_area')),
        matching: find.byType(Scrollable),
      )
      .first;
  return tester.state<ScrollableState>(scrollable).position;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('no filters: one subtle chip instead of a big summary', (WidgetTester tester) async {
    await _pump(tester);
    expect(find.text('전체 영화에서 뽑기'), findsOneWidget);
    expect(find.byKey(const Key('filter_expand_button')), findsNothing);
    expect(tester.getSize(find.byKey(const Key('filter_summary_chip'))).height, lessThan(48));
    await tester.tap(find.byKey(const Key('filter_summary_chip')));
    await tester.pumpAndSettle();
    expect(find.text('필터'), findsWidgets);
    expect(find.byKey(const Key('genre_18')), findsOneWidget);
  });

  testWidgets('filters become one compact row that can expand', (WidgetTester tester) async {
    await _pump(
      tester,
      filters: const MovieFilters(
        genreIds: <int>[18, 53],
        originCountry: 'KR',
        minRating: 7.5,
        providerIds: <int>[8],
        runtimeMax: 120,
      ),
    );
    expect(find.text('필터 5'), findsOneWidget);
    expect(find.text('드라마'), findsOneWidget);
    // 칩이 화면보다 길면 가로로 스크롤해서 봅니다.
    await tester.dragUntilVisible(
      find.text('평점 7.5+'),
      find.byKey(const Key('filter_strip_list')),
      const Offset(-120, 0),
    );
    expect(find.text('평점 7.5+'), findsOneWidget);
    // 접힌 상태는 한 줄(48dp 행)입니다.
    final strip = tester.getSize(find.byKey(const Key('filter_strip_list')));
    expect(strip.height, lessThanOrEqualTo(48));
    expect(find.byKey(const Key('filter_strip_expanded')), findsNothing);

    await tester.tap(find.byKey(const Key('filter_expand_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_strip_expanded')), findsOneWidget);
    expect(find.text('스릴러'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter_expand_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter_strip_expanded')), findsNothing);
  });

  testWidgets('critic one-liners are translated, scores are not', (WidgetTester tester) async {
    final translator = _Translator();
    await _pump(tester, translator: translator);
    await _draw(tester);
    _cardScroll(tester).jumpTo(_cardScroll(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('한국어:Brilliant'), findsOneWidget);
    expect(find.text('자동 번역'), findsWidgets);
    expect(find.byKey(const Key('quote_0_toggle')), findsNothing);
    expect(translator.calls.any((String c) => c.startsWith('Metacritic')), isFalse);

    await tester.tap(find.byKey(const Key('quote_1_toggle')));
    await tester.pumpAndSettle();
    expect(
      find.text('Brilliant social satire that keeps you guessing until the end.'),
      findsOneWidget,
    );
  });

  testWidgets('with auto translate off the quote stays original until asked', (
    WidgetTester tester,
  ) async {
    final translator = _Translator();
    await _pump(tester, translator: translator, autoTranslate: false);
    await _draw(tester);
    _cardScroll(tester).jumpTo(_cardScroll(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      find.text('Brilliant social satire that keeps you guessing until the end.'),
      findsOneWidget,
    );
    expect(translator.calls.any((String c) => c.startsWith('Brilliant')), isFalse);
  });

  testWidgets('a new draw scrolls to the top and the reveal waits for it', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _draw(tester);
    expect(tester.widget<GradeReveal>(find.byType(GradeReveal)).enabled, isTrue);

    _cardScroll(tester).jumpTo(900);
    await tester.pump();
    expect(_cardScroll(tester).pixels, greaterThan(500));

    await tester.tap(find.byKey(const Key('recommend_button')));
    // 영화가 도착하고 스크롤이 시작된 직후: 아직 위로 올라가는 중이라 연출은 대기합니다.
    var sawWaiting = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      final reveals = find.byType(GradeReveal);
      if (reveals.evaluate().isNotEmpty &&
          !tester.widget<GradeReveal>(reveals).enabled &&
          _cardScroll(tester).pixels > 0) {
        sawWaiting = true;
      }
    }
    await tester.pumpAndSettle();
    expect(sawWaiting, isTrue);
    expect(find.text('올드보이'), findsWidgets);
    expect(_cardScroll(tester).pixels, 0);
    expect(tester.widget<GradeReveal>(find.byType(GradeReveal)).enabled, isTrue);
  });

  testWidgets('draw button collapses on scroll down and expands on scroll up', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _draw(tester);
    final button = find.byKey(const Key('recommend_button'));
    final wide = tester.getSize(button).width;
    expect(wide, greaterThan(100));
    expect(find.text('뽑기'), findsOneWidget);

    await tester.drag(find.byKey(const Key('result_scroll_area')), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('뽑기'), findsNothing);
    expect(tester.getSize(button).width, lessThan(wide - 40));

    await tester.drag(find.byKey(const Key('result_scroll_area')), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(find.text('뽑기'), findsOneWidget);
  });

  testWidgets('draw button shows a spinner while busy and ignores taps when disabled', (
    WidgetTester tester,
  ) async {
    var taps = 0;
    Future<void> pumpButton({required bool busy, required bool enabled}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            floatingActionButton: DrawButton(
              extended: true,
              busy: busy,
              enabled: enabled,
              pulseCycles: 0,
              onPressed: () => taps += 1,
            ),
          ),
        ),
      );
    }

    await pumpButton(busy: true, enabled: true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('뽑는 중…'), findsOneWidget);
    await tester.tap(find.byKey(const Key('recommend_button')));
    expect(taps, 0);

    await pumpButton(busy: false, enabled: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byKey(const Key('recommend_button')));
    expect(taps, 0);

    await pumpButton(busy: false, enabled: true);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('recommend_button')));
    expect(taps, 1);
  });

  testWidgets('with a 48px system bar nothing is hidden behind it', (WidgetTester tester) async {
    await _pump(tester, bottomInset: _bottomInset);
    final screenBottom = tester.view.physicalSize.height - _bottomInset;

    // 뽑기 버튼은 시스템 바 위에 떠 있습니다.
    final button = find.byKey(const Key('recommend_button'));
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(screenBottom));

    await _draw(tester);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(screenBottom));

    // 맨 아래까지 내려도 마지막 내용이 시스템 바와 버튼 위에 남습니다.
    final position = _cardScroll(tester);
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final last = find.byKey(const Key('justwatch_attribution'));
    expect(last, findsOneWidget);
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(tester.getRect(button).top));
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(screenBottom));

    // 별점 시트의 저장 버튼도 시스템 바 위에 있습니다.
    position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('mark_watched_button')));
    await tester.tap(find.byKey(const Key('mark_watched_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('watched_sheet')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('watched_save'))).bottom,
      lessThanOrEqualTo(screenBottom),
    );
  });

  testWidgets('result card: 2x2 score tiles, ticket divider, clamped synopsis, grade badge', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _draw(tester);
    for (final name in <String>['tmdb', 'imdb', 'rottenTomatoes', 'metacritic']) {
      expect(find.byKey(Key('score_tile_$name')), findsOneWidget);
    }
    expect(
      tester.getTopLeft(find.byKey(const Key('score_tile_tmdb'))).dy,
      tester.getTopLeft(find.byKey(const Key('score_tile_imdb'))).dy,
    );
    expect(find.byKey(const Key('ticket_divider')), findsOneWidget);
    expect(find.byKey(const Key('grade_badge')), findsOneWidget);
    // 긴 줄거리는 접혀 있고 "더보기"로 펼칩니다.
    final more = find.text('더보기');
    expect(more, findsWidgets);
  });

  testWidgets('scrolling the card swaps the app bar title for movie title + grade badge', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _draw(tester);
    expect(find.byKey(const Key('app_title')), findsOneWidget);
    expect(find.byKey(const Key('appbar_grade_badge')), findsNothing);

    _cardScroll(tester).jumpTo(600);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('movie_title_bar')), findsOneWidget);
    expect(find.byKey(const Key('appbar_grade_badge')), findsOneWidget);
    expect(find.byKey(const Key('app_title')), findsNothing);

    _cardScroll(tester).jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_title')), findsOneWidget);
    expect(find.byKey(const Key('appbar_grade_badge')), findsNothing);
  });

  testWidgets('bottom scrim covers 128dp plus the system bar and does not take taps', (
    WidgetTester tester,
  ) async {
    await _pump(tester, bottomInset: _bottomInset);
    await _draw(tester);
    final scrim = find.byKey(const Key('bottom_scrim'));
    expect(scrim, findsOneWidget);
    expect(tester.getSize(scrim).height, 128 + _bottomInset);
    expect(find.ancestor(of: scrim, matching: find.byType(IgnorePointer)), findsWidgets);
  });

  testWidgets('about screen: theme choice, font credit and the license page', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('about_button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('theme_choice')), 300);
    expect(find.byKey(const Key('theme_choice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('theme_light')));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byKey(const Key('theme_choice')))).brightness,
      Brightness.light,
    );
    await tester.scrollUntilVisible(find.byKey(const Key('licenses_button')), 300);
    expect(find.textContaining('Pretendard'), findsWidgets);
    await tester.tap(find.byKey(const Key('licenses_button')));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
