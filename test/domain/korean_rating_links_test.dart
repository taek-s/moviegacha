import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/links/korean_rating_links.dart';

void main() {
  test('builds the three search URLs from the Korean title and year', () {
    final links = KoreanRatingLinks.build(title: '기생충', originalTitle: 'Parasite', year: 2019);
    expect(links.map((KoreanRatingLink l) => l.label), <String>['네이버', '왓챠피디아', '씨네21']);

    final naver = links[0].uri;
    expect(naver.host, 'search.naver.com');
    expect(naver.path, '/search.naver');
    expect(naver.queryParameters, <String, String>{'where': 'nexearch', 'query': '기생충 2019 영화'});
    expect(naver.toString(), contains('%EA%B8%B0%EC%83%9D%EC%B6%A9'));

    final watcha = links[1].uri;
    expect('${watcha.host}${watcha.path}', 'pedia.watcha.com/ko-KR/search');
    expect(watcha.queryParameters, <String, String>{'query': '기생충'});

    final cine = links[2].uri;
    expect('${cine.host}${cine.path}', 'cine21.com/search');
    expect(cine.queryParameters, <String, String>{'query': '기생충'});
  });

  test('falls back to the original title and skips the year when unknown', () {
    final links = KoreanRatingLinks.build(title: '  ', originalTitle: 'Parasite');
    expect(links[0].uri.queryParameters['query'], 'Parasite 영화');
    expect(links[1].uri.queryParameters['query'], 'Parasite');
  });

  test('special characters stay inside the query value', () {
    final links = KoreanRatingLinks.build(title: 'A&B=C #1', year: 2000);
    expect(links[2].uri.queryParameters['query'], 'A&B=C #1');
    expect(links[2].uri.toString(), isNot(contains('#1')));
    expect(KoreanRatingLinks.build(title: '', originalTitle: ' '), isEmpty);
  });
}
