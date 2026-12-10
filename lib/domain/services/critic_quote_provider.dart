import '../models/movie_detail.dart';

/// 평론 한줄의 확장 지점.
///
/// UI는 [CriticQuote] 목록만 그립니다. 새 출처는 이 인터페이스를 구현한 뒤
/// [CompositeCriticQuoteProvider]에 넣으면 됩니다. 페이지 스크래핑 구현은 넣지 않습니다.
abstract class CriticQuoteProvider {
  String get id;

  Future<List<CriticQuote>> load(CriticQuoteQuery query);
}

class CompositeCriticQuoteProvider implements CriticQuoteProvider {
  const CompositeCriticQuoteProvider(this.providers);

  final List<CriticQuoteProvider> providers;

  @override
  String get id => 'composite';

  @override
  Future<List<CriticQuote>> load(CriticQuoteQuery query) async {
    final quotes = <CriticQuote>[];
    for (final provider in providers) {
      quotes.addAll(await provider.load(query));
    }
    return quotes;
  }
}
