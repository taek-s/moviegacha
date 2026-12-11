import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moviegacha/app.dart';
import 'package:moviegacha/core/config/attributions.dart';
import 'package:moviegacha/core/error/app_exception.dart';
import 'package:moviegacha/domain/models/discover_page.dart';
import 'package:moviegacha/domain/models/genre.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:moviegacha/domain/models/watch_provider.dart';
import 'package:moviegacha/domain/repositories/archive_repository.dart';
import 'package:moviegacha/domain/repositories/filter_repository.dart';
import 'package:moviegacha/domain/repositories/movie_repository.dart';
import 'package:moviegacha/domain/use_cases/recommend_movie.dart';
import 'package:moviegacha/ui/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/sample_movie.dart';
import '../../../support/scripted_movie_selector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('drawing twice shows two different movies and JustWatch', (
    WidgetTester tester,
  ) async {
    await _pumpHome(
      tester,
      size: const Size(390, 844),
      repository: _WidgetRepository(
        page: DiscoverPage(
          page: 1,
          totalPages: 1,
          totalResults: 2,
          results: <MovieSummary>[
            sampleSummary(id: 1, title: '기생충'),
            sampleSummary(id: 2, title: '올드보이'),
          ],
        ),
      ),
      pages: const <int>[1, 1],
      itemIndexes: const <int>[0, 0],
    );

    expect(find.text('무비가챠'), findsOneWidget);
    expect(find.text('어떤 영화가 나올까요'), findsOneWidget);
    expect(find.text('가챠 돌리기'), findsOneWidget);

    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();

    expect(find.text('기생충'), findsWidgets);
    expect(find.text('Parasite'), findsOneWidget);
    expect(find.text('한 장 더 뽑기'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('TMDB/JustWatch에서 보기'), 300);
    expect(find.text('TMDB/JustWatch에서 보기'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('justwatch_attribution')), 300);
    expect(find.byKey(const Key('justwatch_attribution')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('justwatch_attribution')),
        matching: find.textContaining('JustWatch'),
      ),
      findsOneWidget,
    );
    expect(find.text('Netflix'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.text('올드보이'), findsWidgets);
    expect(find.text('기생충'), findsNothing);
  });

  testWidgets('phone and tablet widths do not overflow the result', (
    WidgetTester tester,
  ) async {
    await _pumpHome(
      tester,
      size: const Size(360, 740),
      repository: _WidgetRepository(
        page: DiscoverPage(
          page: 1,
          totalPages: 1,
          totalResults: 1,
          results: <MovieSummary>[sampleSummary(id: 1, title: '기생충')],
        ),
      ),
      pages: const <int>[1],
      itemIndexes: const <int>[0],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(840, 1200);
    tester.view.devicePixelRatio = 1;
    await tester.pumpAndSettle();
    expect(find.text('기생충'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty catalog and network errors have their own states', (
    WidgetTester tester,
  ) async {
    await _pumpHome(
      tester,
      size: const Size(390, 844),
      repository: _WidgetRepository(
        page: const DiscoverPage(
          page: 1,
          totalPages: 0,
          totalResults: 0,
          results: <MovieSummary>[],
        ),
      ),
      pages: const <int>[1],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty_state')), findsOneWidget);
    expect(find.textContaining('조건에 맞는 영화가 없습니다'), findsOneWidget);

    await _pumpHome(
      tester,
      size: const Size(390, 844),
      repository: _WidgetRepository(error: const NetworkException()),
      pages: const <int>[1],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('error_state')), findsOneWidget);
    expect(find.textContaining('네트워크에 연결하지 못했습니다'), findsOneWidget);
  });

  testWidgets('a selected genre stays on the home summary', (WidgetTester tester) async {
    await _pumpHome(
      tester,
      size: const Size(390, 900),
      repository: _WidgetRepository(
        genreList: const <Genre>[
          Genre(id: 18, name: '드라마'),
          Genre(id: 53, name: '스릴러'),
        ],
      ),
      pages: const <int>[1],
    );

    await tester.tap(find.byKey(const Key('filter_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('genre_18')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('드라마'), findsOneWidget);
  });

  testWidgets('about screen keeps the exact TMDB notice', (WidgetTester tester) async {
    await _pumpHome(
      tester,
      size: const Size(390, 844),
      repository: _WidgetRepository(),
      pages: const <int>[1],
    );
    await tester.tap(find.byKey(const Key('about_button')));
    await tester.pumpAndSettle();
    expect(find.text(tmdbAttributionNotice), findsOneWidget);
    expect(
      tmdbAttributionNotice,
      'This product uses the TMDB API but is not endorsed or certified by TMDB.',
    );
  });
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required Size size,
  required _WidgetRepository repository,
  required List<int> pages,
  List<int> itemIndexes = const <int>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        movieRepositoryProvider.overrideWithValue(repository),
        filterRepositoryProvider.overrideWithValue(_MemoryFilters()),
        archiveRepositoryProvider.overrideWithValue(MemoryArchiveRepository()),
        recommendMovieProvider.overrideWith((Ref ref) {
          return RecommendMovie(
            repository: ref.watch(movieRepositoryProvider),
            selector: ScriptedMovieSelector(pages: pages, itemIndexes: itemIndexes),
          );
        }),
      ],
      child: const MovieGachaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

class _MemoryFilters implements FilterRepository {
  MovieFilters value = MovieFilters.empty;

  @override
  Future<MovieFilters> load() async => value;

  @override
  Future<void> save(MovieFilters filters) async {
    value = filters;
  }
}

class _WidgetRepository implements MovieRepository {
  @override
  Future<List<StreamingProvider>> watchProviders() async => const <StreamingProvider>[];

  _WidgetRepository({
    this.page = const DiscoverPage(
      page: 1,
      totalPages: 0,
      totalResults: 0,
      results: <MovieSummary>[],
    ),
    this.error,
    this.genreList = const <Genre>[Genre(id: 18, name: '드라마')],
  });

  final DiscoverPage page;
  final Object? error;
  final List<Genre> genreList;

  @override
  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  }) async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return this.page;
  }

  @override
  Future<MovieDetail> movieDetail(int id) async {
    if (id == 2) {
      return sampleMovie(id: 2, title: '올드보이', originalTitle: '올드보이');
    }
    return sampleMovie(id: id, title: '기생충', originalTitle: 'Parasite');
  }

  @override
  Future<List<Genre>> genres() async => genreList;

  @override
  Future<List<PersonHit>> searchPeople(String query) async => const <PersonHit>[];
}
