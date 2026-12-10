import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/providers/default_critic_quotes.dart';
import 'package:moviegacha/data/repositories/mock_movie_repository.dart';
import 'package:moviegacha/domain/services/critic_quote_provider.dart';
import 'package:moviegacha/domain/use_cases/discover_query_builder.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';

void main() {
  final repository = MockMovieRepository(
    criticQuotes: const CompositeCriticQuoteProvider(<CriticQuoteProvider>[
      MetacriticScoreQuoteProvider(),
      TmdbReviewExcerptProvider(),
    ]),
  );
  const builder = DiscoverQueryBuilder();

  test('country and genre filters exclude movies outside the pool', () async {
    final page = await repository.discover(
      query: builder.build(
        const MovieFilters(genreIds: <int>[18], originCountry: 'KR'),
      ),
      page: 1,
    );

    final titles = page.results.map((movie) => movie.title).toList();
    expect(titles, contains('기생충'));
    expect(titles, isNot(contains('인셉션')));
    expect(titles, isNot(contains('부산행')));
  });

  test('crew id keeps only that person and cast id filters actors', () async {
    final directed = await repository.discover(
      query: builder.build(
        const MovieFilters(director: SelectedPerson(id: 21684, name: '봉준호')),
      ),
      page: 1,
    );
    expect(
      directed.results.map((movie) => movie.title),
      containsAll(<String>['기생충', '살인의 추억', '괴물']),
    );
    expect(directed.results.map((movie) => movie.title), isNot(contains('올드보이')));

    final acted = await repository.discover(
      query: builder.build(
        const MovieFilters(cast: SelectedPerson(id: 6193, name: '레오나르도 디카프리오')),
      ),
      page: 1,
    );
    expect(
      acted.results.map((movie) => movie.title),
      containsAll(<String>['인셉션', '타이타닉']),
    );
  });

  test('rating, votes and paging follow the discover query', () async {
    final page = await repository.discover(
      query: builder.build(const MovieFilters(minRating: 7, minVoteCount: 100)),
      page: 1,
    );
    expect(page.results.map((movie) => movie.title), isNot(contains('아멜리에')));
    expect(page.totalPages, 2);

    final second = await repository.discover(
      query: builder.build(MovieFilters.empty),
      page: 2,
    );
    expect(second.results, isNotEmpty);
    expect(second.totalResults, greaterThan(20));
  });

  test('detail fills critic quotes and person search finds a director', () async {
    final listed = await repository.discover(
      query: builder.build(MovieFilters.empty),
      page: 1,
    );
    final parasite = listed.results.firstWhere((movie) => movie.title == '기생충');
    final detail = await repository.movieDetail(parasite.id);

    expect(detail.directors, contains('봉준호'));
    expect(detail.criticQuotes.map((quote) => quote.source), contains('Metacritic'));
    expect(detail.flatrate.map((offer) => offer.providerName), contains('TVING'));

    final people = await repository.searchPeople('봉준');
    expect(people.single.id, 21684);
    expect(people.single.knownFor, '감독');
  });
}
