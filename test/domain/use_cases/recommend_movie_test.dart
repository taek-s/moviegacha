import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/models/discover_page.dart';
import 'package:moviegacha/domain/models/genre.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:moviegacha/domain/models/watch_provider.dart';
import 'package:moviegacha/domain/models/recommendation.dart';
import 'package:moviegacha/domain/repositories/movie_repository.dart';
import 'package:moviegacha/domain/use_cases/recommend_movie.dart';

import '../../support/sample_movie.dart';
import '../../support/scripted_movie_selector.dart';

void main() {
  test('returns no match without loading a detail when the catalog is empty', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: const DiscoverPage(
          page: 1,
          totalPages: 0,
          totalResults: 0,
          results: <MovieSummary>[],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      selector: ScriptedMovieSelector(pages: const <int>[1]),
    );

    final result = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{});

    expect(result, isA<RecommendNoMatch>());
    expect(repository.detailCalls, 0);
    expect(repository.discoverCalls, 1);
  });

  test('picks an unseen movie and does not repeat it in the session', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: DiscoverPage(
          page: 1,
          totalPages: 1,
          totalResults: 2,
          results: <MovieSummary>[
            sampleSummary(id: 1, title: '기생충'),
            sampleSummary(id: 2, title: '올드보이'),
          ],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      selector: ScriptedMovieSelector(
        pages: const <int>[1, 1],
        itemIndexes: const <int>[0, 0],
      ),
    );

    final first = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{});
    final second = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{1});

    expect((first as RecommendFound).movie.title, '기생충');
    expect((second as RecommendFound).movie.title, '올드보이');
    expect(repository.detailCalls, 2);
  });

  test('is exhausted when the only page is already seen', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: DiscoverPage(
          page: 1,
          totalPages: 1,
          totalResults: 1,
          results: <MovieSummary>[sampleSummary(id: 7, title: '버닝')],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      selector: ScriptedMovieSelector(pages: const <int>[1]),
    );

    final result = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{7});

    expect(result, isA<RecommendExhausted>());
    expect(repository.detailCalls, 0);
  });

  test('asks to retry when sampled pages are seen but the catalog is larger', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: DiscoverPage(
          page: 1,
          totalPages: 10,
          totalResults: 200,
          results: <MovieSummary>[sampleSummary(id: 1, title: '이미 봄')],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      maxPageSamples: 1,
      selector: ScriptedMovieSelector(pages: const <int>[1]),
    );

    final result = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{1});

    expect(result, isA<RecommendRetry>());
  });

  test('skips a fully seen page and uses another page', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: DiscoverPage(
          page: 1,
          totalPages: 2,
          totalResults: 2,
          results: <MovieSummary>[sampleSummary(id: 1, title: '첫 페이지')],
        ),
        2: DiscoverPage(
          page: 2,
          totalPages: 2,
          totalResults: 2,
          results: <MovieSummary>[sampleSummary(id: 2, title: '둘째 페이지')],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      selector: ScriptedMovieSelector(
        pages: const <int>[1, 2],
        itemIndexes: const <int>[0],
      ),
    );

    final result = await useCase.execute(filters: MovieFilters.empty, seenIds: <int>{1});

    expect((result as RecommendFound).movie.id, 2);
    expect(repository.discoverCalls, 2);
  });

  test('archived (excluded) ids are never drawn', () async {
    final repository = _FakeRepository(
      pages: <int, DiscoverPage>{
        1: DiscoverPage(
          page: 1,
          totalPages: 1,
          totalResults: 2,
          results: <MovieSummary>[
            sampleSummary(id: 1, title: '기생충'),
            sampleSummary(id: 2, title: '올드보이'),
          ],
        ),
      },
    );
    final useCase = RecommendMovie(
      repository: repository,
      selector: ScriptedMovieSelector(pages: const <int>[1, 1], itemIndexes: const <int>[0, 0]),
    );

    final result = await useCase.execute(
      filters: MovieFilters.empty,
      seenIds: <int>{},
      excludedIds: <int>{1},
    );
    expect(result, isA<RecommendFound>());
    expect((result as RecommendFound).movie.id, 2);

    final none = await useCase.execute(
      filters: MovieFilters.empty,
      seenIds: <int>{},
      excludedIds: <int>{1, 2},
    );
    expect(none, isA<RecommendExhausted>());
  });
}

class _FakeRepository implements MovieRepository {
  @override
  Future<List<StreamingProvider>> watchProviders() async => const <StreamingProvider>[];

  _FakeRepository({required this.pages});

  final Map<int, DiscoverPage> pages;
  int discoverCalls = 0;
  int detailCalls = 0;

  @override
  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  }) async {
    discoverCalls += 1;
    return pages[page] ??
        const DiscoverPage(
          page: 1,
          totalPages: 0,
          totalResults: 0,
          results: <MovieSummary>[],
        );
  }

  @override
  Future<MovieDetail> movieDetail(int id) async {
    detailCalls += 1;
    final title = id == 1
        ? '기생충'
        : id == 2
        ? '올드보이'
        : '영화 $id';
    return sampleMovie(id: id, title: title);
  }

  @override
  Future<List<Genre>> genres() async => const <Genre>[];

  @override
  Future<List<PersonHit>> searchPeople(String query) async => const <PersonHit>[];
}
