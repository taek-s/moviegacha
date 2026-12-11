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
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/sample_movie.dart';
import '../../../support/scripted_movie_selector.dart';

class _FakeTranslator implements TranslationService {
  _FakeTranslator({this.failure});

  TranslationFailure? failure;
  final List<String> calls = <String>[];

  @override
  Future<String> translate(String text) async {
    calls.add(text);
    final error = failure;
    if (error != null) {
      throw TranslationException(error);
    }
    return '한국어:${text.split(' ').first}';
  }
}

MovieDetail _englishMovie() {
  final base = sampleMovie(id: 1, title: '기생충');
  return MovieDetail(
    id: base.id,
    title: base.title,
    originalTitle: base.originalTitle,
    year: base.year,
    runtimeMinutes: base.runtimeMinutes,
    genres: base.genres,
    directors: base.directors,
    cast: base.cast,
    overview: 'Greed and class discrimination threaten a newly formed symbiotic relationship.',
    tagline: 'Act like you own the place.',
    ratings: base.ratings,
    reviews: const <UserReview>[
      UserReview(author: 'ada', content: 'Alpha review is sharp and funny and very good.'),
      UserReview(author: 'bo', content: 'Bravo review is slow but beautiful to watch.'),
      UserReview(author: 'cy', content: 'Charlie review is overrated in my opinion.'),
      UserReview(author: 'kim', content: '한국어 리뷰는 번역하지 않습니다.'),
    ],
    criticQuotes: const <CriticQuote>[],
    flatrate: base.flatrate,
    rent: const <WatchOffer>[],
    buy: const <WatchOffer>[],
    originCountryCode: 'KR',
    originalLanguageCode: 'ko',
  );
}

class _Repo implements MovieRepository {
  @override
  Future<DiscoverPage> discover({required Map<String, String> query, required int page}) async =>
      DiscoverPage(
        page: 1,
        totalPages: 1,
        totalResults: 1,
        results: <MovieSummary>[sampleSummary(id: 1, title: '기생충')],
      );

  @override
  Future<MovieDetail> movieDetail(int id) async => _englishMovie();

  @override
  Future<List<Genre>> genres() async => const <Genre>[];

  @override
  Future<List<PersonHit>> searchPeople(String query) async => const <PersonHit>[];

  @override
  Future<List<StreamingProvider>> watchProviders() async => const <StreamingProvider>[];
}

class _Filters implements FilterRepository {
  @override
  Future<MovieFilters> load() async => MovieFilters.empty;

  @override
  Future<void> save(MovieFilters filters) async {}
}

Future<void> _pump(
  WidgetTester tester, {
  required TranslationService translator,
  required SettingsRepository settings,
  List<Uri>? opened,
}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        movieRepositoryProvider.overrideWithValue(_Repo()),
        filterRepositoryProvider.overrideWithValue(_Filters()),
        archiveRepositoryProvider.overrideWithValue(MemoryArchiveRepository()),
        settingsRepositoryProvider.overrideWithValue(settings),
        translationServiceProvider.overrideWithValue(translator),
        externalUrlLauncherProvider.overrideWithValue((Uri uri) async {
          opened?.add(uri);
          return true;
        }),
        recommendMovieProvider.overrideWith((Ref ref) {
          return RecommendMovie(
            repository: ref.watch(movieRepositoryProvider),
            selector: ScriptedMovieSelector(pages: const <int>[1], itemIndexes: const <int>[0]),
          );
        }),
      ],
      child: const MovieGachaApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('recommend_button')));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('English overview, tagline and the first reviews are translated and labelled', (
    WidgetTester tester,
  ) async {
    final translator = _FakeTranslator();
    await _pump(tester, translator: translator, settings: MemorySettingsRepository());

    expect(find.text('한국어:Greed'), findsOneWidget);
    expect(find.text('한국어:Act'), findsOneWidget);
    expect(find.text('한국어:Alpha'), findsOneWidget);
    expect(find.text('한국어:Bravo'), findsOneWidget);
    expect(find.byKey(const Key('overview_label')), findsOneWidget);
    expect(find.text('자동 번역'), findsNWidgets(4));

    // 세 번째 영어 리뷰는 펼치기 전에는 번역하지 않고, 한국어 리뷰는 아예 번역 대상이 아닙니다.
    expect(translator.calls.where((String c) => c.startsWith('Charlie')), isEmpty);
    expect(translator.calls, hasLength(4));
    await tester.ensureVisible(find.byKey(const Key('reviews_expand')));
    await tester.tap(find.byKey(const Key('reviews_expand')));
    await tester.pumpAndSettle();
    expect(find.text('한국어:Charlie'), findsOneWidget);
    expect(find.text('한국어 리뷰는 번역하지 않습니다.'), findsOneWidget);
    expect(find.byKey(const Key('review_3_toggle')), findsNothing);
    expect(translator.calls, hasLength(5));
  });

  testWidgets('the section toggle swaps between the original and the translation', (
    WidgetTester tester,
  ) async {
    final translator = _FakeTranslator();
    await _pump(tester, translator: translator, settings: MemorySettingsRepository());

    await tester.tap(find.byKey(const Key('overview_toggle')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Greed and class'), findsOneWidget);
    expect(find.byKey(const Key('overview_label')), findsNothing);
    expect(find.text('번역 보기'), findsOneWidget);
    // 다른 구역은 그대로
    expect(find.text('한국어:Act'), findsOneWidget);

    await tester.tap(find.byKey(const Key('overview_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('한국어:Greed'), findsOneWidget);
    expect(translator.calls.where((String c) => c.startsWith('Greed')), hasLength(1));
  });

  testWidgets('with auto translate off the original shows and translation runs on demand', (
    WidgetTester tester,
  ) async {
    final translator = _FakeTranslator();
    await _pump(
      tester,
      translator: translator,
      settings: MemorySettingsRepository(autoTranslate: false),
    );
    expect(translator.calls, isEmpty);
    expect(find.textContaining('Greed and class'), findsOneWidget);
    expect(find.text('자동 번역'), findsNothing);

    await tester.tap(find.byKey(const Key('overview_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('한국어:Greed'), findsOneWidget);
    expect(find.byKey(const Key('overview_label')), findsOneWidget);
    expect(translator.calls, hasLength(1));
  });

  testWidgets('a failed translation keeps the original and offers a retry', (
    WidgetTester tester,
  ) async {
    final translator = _FakeTranslator(failure: TranslationFailure.quota);
    await _pump(tester, translator: translator, settings: MemorySettingsRepository());

    expect(find.textContaining('Greed and class'), findsOneWidget);
    expect(find.byKey(const Key('overview_error')), findsOneWidget);
    expect(find.text(TranslationFailure.quota.messageKo), findsWidgets);
    expect(find.text('자동 번역'), findsNothing);
    expect(tester.takeException(), isNull);

    translator.failure = null;
    await tester.ensureVisible(find.byKey(const Key('overview_toggle')));
    await tester.tap(find.byKey(const Key('overview_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('한국어:Greed'), findsOneWidget);
    expect(find.byKey(const Key('overview_error')), findsNothing);
  });

  testWidgets('the settings switch turns auto translate off and saves it', (
    WidgetTester tester,
  ) async {
    final settings = MemorySettingsRepository();
    await _pump(tester, translator: _FakeTranslator(), settings: settings);
    await tester.tap(find.byKey(const Key('about_button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('auto_translate_switch'))).value,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('auto_translate_switch')));
    await tester.pumpAndSettle();
    expect(settings.autoTranslate, isFalse);
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('auto_translate_switch'))).value,
      isFalse,
    );
  });

  testWidgets('the three Korean rating buttons open the search pages', (WidgetTester tester) async {
    final opened = <Uri>[];
    await _pump(
      tester,
      translator: _FakeTranslator(),
      settings: MemorySettingsRepository(),
      opened: opened,
    );
    for (final id in const <String>['naver', 'watcha', 'cine21']) {
      await tester.ensureVisible(find.byKey(Key('kr_link_$id')));
      await tester.tap(find.byKey(Key('kr_link_$id')));
      await tester.pump();
    }
    expect(opened.map((Uri u) => u.host), <String>[
      'm.search.naver.com',
      'pedia.watcha.com',
      'cine21.com',
    ]);
    expect(opened.first.queryParameters['query'], '기생충 2019 영화');
    expect(opened[1].queryParameters['query'], '기생충');
  });
}
