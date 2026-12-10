import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/core/config/attributions.dart';

void main() {
  test('TMDB notice string is unchanged', () {
    expect(
      tmdbAttributionNotice,
      'This product uses the TMDB API but is not endorsed or certified by TMDB.',
    );
  });
}
