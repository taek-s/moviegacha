import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/ui/core/theme/app_theme.dart';
import 'package:moviegacha/ui/features/recommend/views/movie_result_card.dart';

import '../../../support/sample_movie.dart';

MovieDetail _singleSource() {
  final base = sampleMovie(id: 7, title: '혼자 높은 영화');
  return MovieDetail(
    id: base.id,
    title: base.title,
    originalTitle: base.originalTitle,
    year: base.year,
    runtimeMinutes: base.runtimeMinutes,
    genres: base.genres,
    directors: base.directors,
    cast: base.cast,
    overview: base.overview,
    ratings: const <RatingScore>[RatingScore(source: 'TMDB', value: '9.0/10', votes: 20000)],
    reviews: const <UserReview>[],
    criticQuotes: const <CriticQuote>[],
    flatrate: const <WatchOffer>[],
    rent: const <WatchOffer>[],
    buy: const <WatchOffer>[],
  );
}

void main() {
  testWidgets('a single-source grade shows 평가 부족 and explains the cap', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(body: MovieResultCard(movie: _singleSource(), revealEnabled: false)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('low_confidence_tag')), findsOneWidget);
    expect(find.text('R'), findsWidgets);

    await tester.tap(find.byKey(const Key('low_confidence_tag')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grade_explanation')), findsOneWidget);
    expect(find.byKey(const Key('grade_capped_note')), findsOneWidget);
    expect(find.textContaining('출처가 1개뿐이라 R까지만'), findsOneWidget);
    expect(find.byKey(const Key('grade_low_confidence_note')), findsOneWidget);
    expect(find.textContaining('20,000표'), findsOneWidget);
  });

  testWidgets('a well-covered grade has no 평가 부족 tag', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: MovieResultCard(movie: sampleMovie(id: 1, title: '기생충'), revealEnabled: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('low_confidence_tag')), findsNothing);
  });
}
