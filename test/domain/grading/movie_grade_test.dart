import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/grading/movie_grade.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';

void main() {
  test('normalizes each source to 0-100', () {
    expect(normalizeRating('IMDb', '8.5/10'), closeTo(85, 0.001));
    expect(normalizeRating('Rotten Tomatoes', '99%'), 99);
    expect(normalizeRating('Metacritic', '96/100'), 96);
    expect(normalizeRating('TMDB', '7.3/10'), closeTo(73, 0.001));
    expect(normalizeRating('IMDb', 'N/A'), isNull);
    expect(normalizeRating('Metacritic', '120/100'), isNull);
  });

  test('averages every available source equally', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10'),
      RatingScore(source: 'IMDb', value: '8.5/10'),
      RatingScore(source: 'Rotten Tomatoes', value: '99%'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ])!;
    expect(grade.score, 91.3);
    expect(grade.tier, GradeTier.ssr);
    expect(grade.components.map((GradeComponent c) => c.source), <String>[
      'TMDB',
      'IMDb',
      'Rotten Tomatoes',
      'Metacritic',
    ]);
    expect(grade.explanation, contains('평균 91.3'));
  });

  test('uses TMDB alone when it is the only rating and skips unreadable ones', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '6.8/10'),
      RatingScore(source: 'IMDb', value: 'N/A'),
      RatingScore(source: 'Letterboxd', value: '4.5/5'),
    ])!;
    expect(grade.score, 68);
    expect(grade.tier, GradeTier.r);
    expect(grade.components, hasLength(1));
  });

  test('returns null without any readable rating', () {
    expect(computeMovieGrade(const <RatingScore>[]), isNull);
    expect(
      computeMovieGrade(const <RatingScore>[RatingScore(source: 'IMDb', value: 'N/A')]),
      isNull,
    );
  });

  test('tier cutoffs are SSR 85, SR 75, R 65', () {
    expect(GradeTier.fromScore(100), GradeTier.ssr);
    expect(GradeTier.fromScore(85), GradeTier.ssr);
    expect(GradeTier.fromScore(84.9), GradeTier.sr);
    expect(GradeTier.fromScore(75), GradeTier.sr);
    expect(GradeTier.fromScore(74.9), GradeTier.r);
    expect(GradeTier.fromScore(65), GradeTier.r);
    expect(GradeTier.fromScore(64.9), GradeTier.n);
    expect(GradeTier.fromScore(0), GradeTier.n);
    expect(GradeTier.fromLabel('SR'), GradeTier.sr);
    expect(GradeTier.fromLabel('X'), isNull);
  });
}
