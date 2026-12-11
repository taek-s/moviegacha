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

  test('a well-covered acclaimed film stays SSR after shrinkage', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10', votes: 18000),
      RatingScore(source: 'IMDb', value: '8.5/10', votes: 1000000),
      RatingScore(source: 'Rotten Tomatoes', value: '99%'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ])!;
    expect(grade.score, 86.3);
    expect(grade.tier, GradeTier.ssr);
    expect(grade.capped, isFalse);
    expect(grade.lowConfidence, isFalse);
    expect(grade.components.map((GradeComponent c) => c.source), <String>[
      'TMDB',
      'IMDb',
      'Rotten Tomatoes',
      'Metacritic',
    ]);
    // 평론 점수는 리뷰 수를 몰라 75%만 반영합니다: 0.75*99 + 0.25*60
    expect(grade.components[2].adjusted, closeTo(89.25, 0.001));
    expect(grade.explanation, contains('평균 86.3'));
  });

  test('one high score from a single platform with few votes is no longer SSR', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '9.2/10', votes: 42),
    ])!;
    // 예전 방식: 92 → SSR. 지금: 42표뿐이라 사전값 65 쪽으로 당겨져 68.3 → R, 평가 부족.
    expect(grade.score, 68.3);
    expect(grade.tier, GradeTier.r);
    expect(grade.lowConfidence, isTrue);
  });

  test('a single source is capped at R even with many votes', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '9.0/10', votes: 20000),
    ])!;
    expect(grade.uncappedTier, GradeTier.ssr);
    expect(grade.tier, GradeTier.r);
    expect(grade.capped, isTrue);
    expect(grade.lowConfidence, isTrue);
  });

  test('two sources are capped at SR', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'IMDb', value: '9.5/10', votes: 900000),
      RatingScore(source: 'Rotten Tomatoes', value: '100%'),
    ])!;
    expect(grade.uncappedTier, GradeTier.ssr);
    expect(grade.tier, GradeTier.sr);
    expect(gradeCapForSources(1), GradeTier.r);
    expect(gradeCapForSources(2), GradeTier.sr);
    expect(gradeCapForSources(3), GradeTier.ssr);
  });

  test('shrinkage follows the vote count (Bayesian average)', () {
    double adjusted(int votes) => computeMovieGrade(<RatingScore>[
      RatingScore(source: 'TMDB', value: '9/10', votes: votes),
    ])!.components.single.adjusted;
    // (n·90 + 300·65) / (n + 300)
    expect(adjusted(0), closeTo(65, 0.001));
    expect(adjusted(300), closeTo(77.5, 0.001));
    expect(adjusted(30000), closeTo((30000 * 90 + 300 * 65) / 30300, 0.001));
    // 표 수를 모르면 절반만 반영합니다.
    final unknown = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'IMDb', value: '8/10'),
    ])!;
    expect(unknown.components.single.adjusted, closeTo((80 + 63) / 2, 0.001));
  });

  test('skips unreadable sources and returns null without any rating', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '6.8/10', votes: 5000),
      RatingScore(source: 'IMDb', value: 'N/A'),
      RatingScore(source: 'Letterboxd', value: '4.5/5'),
    ])!;
    expect(grade.components, hasLength(1));
    expect(computeMovieGrade(const <RatingScore>[]), isNull);
    expect(
      computeMovieGrade(const <RatingScore>[RatingScore(source: 'IMDb', value: 'N/A')]),
      isNull,
    );
  });

  test('few user votes in total marks the grade as low confidence', () {
    final grade = computeMovieGrade(const <RatingScore>[
      RatingScore(source: 'TMDB', value: '7.0/10', votes: 30),
      RatingScore(source: 'IMDb', value: '7.2/10', votes: 40),
      RatingScore(source: 'Metacritic', value: '70/100'),
    ])!;
    expect(grade.lowConfidence, isTrue);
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
