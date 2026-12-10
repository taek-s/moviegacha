import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:moviegacha/domain/use_cases/discover_query_builder.dart';

void main() {
  const builder = DiscoverQueryBuilder();

  test('empty filters keep the base discover query', () {
    final query = builder.build(MovieFilters.empty);
    expect(query['include_adult'], 'false');
    expect(query['include_video'], 'false');
    expect(query['language'], 'ko-KR');
    expect(query['sort_by'], 'popularity.desc');
    expect(query.containsKey('with_genres'), isFalse);
    expect(query.containsKey('with_origin_country'), isFalse);
    expect(query.containsKey('with_original_language'), isFalse);
    expect(query.containsKey('with_crew'), isFalse);
    expect(query.containsKey('with_cast'), isFalse);
    expect(query.containsKey('vote_average.gte'), isFalse);
    expect(query.containsKey('vote_count.gte'), isFalse);
    expect(query.containsKey('page'), isFalse);
  });

  test('builds OR genres, people, country, language, year, rating and votes', () {
    final query = builder.build(
      const MovieFilters(
        genreIds: <int>[53, 18],
        originCountry: 'KR',
        originalLanguage: 'ko',
        director: SelectedPerson(id: 21684, name: '봉준호'),
        cast: SelectedPerson(id: 20738, name: '송강호'),
        yearFrom: 2010,
        yearTo: 2020,
        minRating: 7.5,
        minVoteCount: 100,
      ),
    );

    expect(query['with_genres'], '18|53');
    expect(query['with_origin_country'], 'KR');
    expect(query['with_original_language'], 'ko');
    expect(query['with_crew'], '21684');
    expect(query['with_cast'], '20738');
    expect(query['primary_release_date.gte'], '2010-01-01');
    expect(query['primary_release_date.lte'], '2020-12-31');
    expect(query['vote_average.gte'], '7.5');
    expect(query['vote_count.gte'], '100');
  });

  test('normalized filters swap an inverted year range and drop zero thresholds', () {
    const filters = MovieFilters(
      genreIds: <int>[18, 18, 53],
      yearFrom: 2020,
      yearTo: 2010,
      minRating: 0,
      minVoteCount: 0,
      originCountry: '  ',
    );
    final normalized = filters.normalized();
    expect(normalized.genreIds, <int>[18, 53]);
    expect(normalized.yearFrom, 2010);
    expect(normalized.yearTo, 2020);
    expect(normalized.minRating, isNull);
    expect(normalized.minVoteCount, isNull);
    expect(normalized.originCountry, isNull);

    final query = builder.build(filters);
    expect(query['primary_release_date.gte'], '2010-01-01');
    expect(query['primary_release_date.lte'], '2020-12-31');
    expect(query.containsKey('vote_average.gte'), isFalse);
  });

  test('integer rating does not keep a trailing decimal', () {
    final query = builder.build(const MovieFilters(minRating: 7));
    expect(query['vote_average.gte'], '7');
  });
}
