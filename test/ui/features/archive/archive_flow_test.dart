import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moviegacha/app.dart';
import 'package:moviegacha/domain/models/archive_entry.dart';
import 'package:moviegacha/domain/models/discover_page.dart';
import 'package:moviegacha/domain/models/genre.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:moviegacha/domain/models/watch_provider.dart';
import 'package:moviegacha/domain/repositories/archive_repository.dart';
import 'package:moviegacha/domain/repositories/wishlist_repository.dart';
import 'package:moviegacha/domain/models/wishlist_entry.dart';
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

  testWidgets('SSR badge explains the score, and a watched movie goes to the archive', (
    WidgetTester tester,
  ) async {
    final archive = MemoryArchiveRepository();
    await _pump(tester, repository: _Repo(), archive: archive, pages: const <int>[1]);

    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.text('기생충'), findsWidgets);
    final badge = find.byKey(const Key('grade_badge'));
    expect(badge, findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('SSR')), findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('86.3')), findsOneWidget);

    await tester.tap(find.byKey(const Key('grade_badge')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grade_explanation')), findsOneWidget);
    expect(find.textContaining('SSR 85점 이상'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('mark_watched_button')));
    await tester.tap(find.byKey(const Key('mark_watched_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('watched_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('star_pick_4.5')));
    await tester.pump();
    expect(find.text('4.5점'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('watched_memo')), '두 번 봐도 좋음');
    await tester.tap(find.byKey(const Key('watched_save')));
    await tester.pumpAndSettle();

    final saved = (await archive.find(1))!;
    expect(saved.stars, 4.5);
    expect(saved.memo, '두 번 봐도 좋음');
    expect(saved.tier, 'SSR');
    expect(saved.score, 86.3);
    expect(find.byKey(const Key('my_stars')), findsOneWidget);
    expect(find.byKey(const Key('edit_stars_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archive_entry_1')), findsOneWidget);
    expect(find.text('4.5 · 1편'), findsOneWidget);
    expect(find.text('두 번 봐도 좋음'), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive_entry_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('watched_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('watched_delete_confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archive_empty')), findsOneWidget);
    expect(await archive.find(1), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('archive filters by stars and sorts by date', (WidgetTester tester) async {
    final archive = MemoryArchiveRepository(<ArchiveEntry>[
      _entry(1, '기생충', 5, 1),
      _entry(2, '올드보이', 4.5, 3),
      _entry(3, '마더', 4.5, 2),
    ]);
    await _pump(tester, repository: _Repo(), archive: archive, pages: const <int>[1]);
    await tester.tap(find.byKey(const Key('archive_button')));
    await tester.pumpAndSettle();

    expect(find.text('5.0 · 1편'), findsOneWidget);
    expect(find.text('4.5 · 2편'), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive_filter_4.5')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archive_entry_1')), findsNothing);
    expect(find.byKey(const Key('archive_entry_2')), findsOneWidget);
    expect(find.byKey(const Key('archive_entry_3')), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive_filter_all')));
    await tester.tap(find.byKey(const Key('archive_sort_recent')));
    await tester.pumpAndSettle();
    final y2 = tester.getTopLeft(find.byKey(const Key('archive_entry_2'))).dy;
    final y3 = tester.getTopLeft(find.byKey(const Key('archive_entry_3'))).dy;
    final y1 = tester.getTopLeft(find.byKey(const Key('archive_entry_1'))).dy;
    expect(y2 < y3 && y3 < y1, isTrue);
  });

  testWidgets('archived movies are not drawn while "본 영화 제외" is on', (
    WidgetTester tester,
  ) async {
    final archive = MemoryArchiveRepository(<ArchiveEntry>[_entry(1, '기생충', 4, 1)]);
    await _pump(
      tester,
      repository: _Repo(),
      archive: archive,
      pages: const <int>[1],
      itemIndexes: const <int>[0],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.text('올드보이'), findsWidgets);
    expect(find.text('기생충'), findsNothing);
  });

  testWidgets('with "본 영화 제외" off an archived movie shows my stars', (
    WidgetTester tester,
  ) async {
    final archive = MemoryArchiveRepository(<ArchiveEntry>[_entry(1, '기생충', 4, 1)]);
    await _pump(
      tester,
      repository: _Repo(),
      archive: archive,
      filters: const MovieFilters(excludeWatched: false),
      pages: const <int>[1],
      itemIndexes: const <int>[0],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(find.text('기생충'), findsWidgets);
    expect(find.byKey(const Key('my_stars')), findsOneWidget);
    expect(find.text('4.0'), findsOneWidget);
  });

  testWidgets('OTT and runtime filters reach discover and the empty state is friendly', (
    WidgetTester tester,
  ) async {
    final repo = _Repo(empty: true);
    await _pump(
      tester,
      repository: repo,
      archive: MemoryArchiveRepository(),
      pages: const <int>[1],
      size: const Size(390, 1400),
    );
    await tester.tap(find.byKey(const Key('filter_button')));
    await tester.pumpAndSettle();
    expect(find.text('넷플릭스'), findsOneWidget);
    expect(find.text('티빙'), findsOneWidget);
    expect(find.text('GuideDoc'), findsNothing);
    expect(find.textContaining('다른 서비스 1개'), findsOneWidget);

    await tester.tap(find.byKey(const Key('provider_8')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('provider_1883')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('runtime_preset_0_90')));
    await tester.tap(find.byKey(const Key('runtime_preset_0_90')));
    await tester.pumpAndSettle();
    expect(find.text('러닝타임  90분 이하'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('넷플릭스, 티빙'), findsOneWidget);
    expect(find.text('러닝타임 90분 이하'), findsOneWidget);

    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    expect(repo.lastQuery['watch_region'], 'KR');
    expect(repo.lastQuery['with_watch_providers'], '8|1883');
    expect(repo.lastQuery['with_watch_monetization_types'], 'flatrate');
    expect(repo.lastQuery['with_runtime.lte'], '90');
    expect(find.byKey(const Key('empty_state')), findsOneWidget);
    expect(find.textContaining('고른 OTT에서 볼 수 있는 영화'), findsOneWidget);
  });

  testWidgets('wishlist: add from the card, then rate it into 봤어요 from the wishlist tab', (
    WidgetTester tester,
  ) async {
    final archive = MemoryArchiveRepository();
    final wishlist = MemoryWishlistRepository();
    await _pump(
      tester,
      repository: _Repo(),
      archive: archive,
      wishlist: wishlist,
      pages: const <int>[1],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();

    expect(find.text('봤어요 · 평가하기'), findsOneWidget);
    expect(find.text('이미 본 영화'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('wishlist_button')));
    await tester.tap(find.byKey(const Key('wishlist_button')));
    await tester.pumpAndSettle();
    expect((await wishlist.all()).single.movieId, 1);
    expect(find.text('보고 싶어요에 담았어요.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('archive_button')));
    await tester.pumpAndSettle();
    expect(find.text('내 영화'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tab_wishlist')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wishlist_entry_1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wishlist_rate_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('watched_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('star_pick_4.0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('watched_save')));
    await tester.pumpAndSettle();

    expect(await wishlist.all(), isEmpty);
    final saved = (await archive.find(1))!;
    expect(saved.stars, 4);
    expect(saved.tier, 'SSR');
    expect(find.byKey(const Key('wishlist_empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tab_watched')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archive_entry_1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rating a wishlisted movie from the card removes it from the wishlist', (
    WidgetTester tester,
  ) async {
    final archive = MemoryArchiveRepository();
    final wishlist = MemoryWishlistRepository(<WishlistEntry>[
      WishlistEntry(
        movieId: 1,
        title: '기생충',
        originalTitle: 'Parasite',
        addedAt: DateTime(2026, 12, 1),
      ),
    ]);
    await _pump(
      tester,
      repository: _Repo(),
      archive: archive,
      wishlist: wishlist,
      pages: const <int>[1],
    );
    await tester.tap(find.byKey(const Key('recommend_button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('mark_watched_button')));
    await tester.tap(find.byKey(const Key('mark_watched_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('star_pick_3.5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('watched_save')));
    await tester.pumpAndSettle();
    expect(await wishlist.all(), isEmpty);
    expect((await archive.find(1))!.stars, 3.5);
    // 평가한 뒤에는 기록 버튼 대신 내 평가와 "평가 수정"이 보입니다.
    expect(find.byKey(const Key('wishlist_button')), findsNothing);
    expect(find.text('평가 수정'), findsOneWidget);
  });
}

ArchiveEntry _entry(int id, String title, double stars, int day) {
  return ArchiveEntry(
    movieId: id,
    title: title,
    originalTitle: title,
    stars: stars,
    watchedAt: DateTime(2026, 12, day),
    tier: 'SR',
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required _Repo repository,
  required ArchiveRepository archive,
  required List<int> pages,
  WishlistRepository? wishlist,
  List<int> itemIndexes = const <int>[0],
  MovieFilters filters = MovieFilters.empty,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        movieRepositoryProvider.overrideWithValue(repository),
        filterRepositoryProvider.overrideWithValue(_MemoryFilters(filters)),
        archiveRepositoryProvider.overrideWithValue(archive),
        wishlistRepositoryProvider.overrideWithValue(wishlist ?? MemoryWishlistRepository()),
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
  _MemoryFilters(this.value);

  MovieFilters value;

  @override
  Future<MovieFilters> load() async => value;

  @override
  Future<void> save(MovieFilters filters) async {
    value = filters;
  }
}

class _Repo implements MovieRepository {
  _Repo({this.empty = false});

  final bool empty;
  Map<String, String> lastQuery = const <String, String>{};

  static const Map<int, String> _titles = <int, String>{1: '기생충', 2: '올드보이'};

  @override
  Future<DiscoverPage> discover({required Map<String, String> query, required int page}) async {
    lastQuery = query;
    if (empty) {
      return const DiscoverPage(page: 1, totalPages: 0, totalResults: 0, results: <MovieSummary>[]);
    }
    return DiscoverPage(
      page: 1,
      totalPages: 1,
      totalResults: 2,
      results: <MovieSummary>[
        for (final entry in _titles.entries) sampleSummary(id: entry.key, title: entry.value),
      ],
    );
  }

  @override
  Future<MovieDetail> movieDetail(int id) async =>
      sampleMovie(id: id, title: _titles[id] ?? '영화', originalTitle: _titles[id] ?? '영화');

  @override
  Future<List<Genre>> genres() async => const <Genre>[Genre(id: 18, name: '드라마')];

  @override
  Future<List<PersonHit>> searchPeople(String query) async => const <PersonHit>[];

  @override
  Future<List<StreamingProvider>> watchProviders() async => const <StreamingProvider>[
    StreamingProvider(id: 8, name: 'Netflix', displayPriority: 0),
    StreamingProvider(id: 100, name: 'GuideDoc', displayPriority: 8),
    StreamingProvider(id: 1883, name: 'TVING', displayPriority: 29),
  ];
}
