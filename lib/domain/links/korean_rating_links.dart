/// 국내 평점·평론 사이트의 검색 페이지 주소. 평점을 가져오지 않고, 사용자가 해당 사이트에서 직접 확인합니다.
///
/// 한국어 제목을 쓰고 없으면 원제를 씁니다.
class KoreanRatingLink {
  const KoreanRatingLink({required this.id, required this.label, required this.uri});

  final String id;
  final String label;
  final Uri uri;
}

class KoreanRatingLinks {
  const KoreanRatingLinks._();

  /// 2026-12-11 확인한 검색 주소 형식:
  /// - 네이버 `search.naver.com/search.naver?where=nexearch&query=제목 연도 영화`
  /// - 왓챠피디아 `pedia.watcha.com/ko-KR/search?query=제목`
  /// - 씨네21 `cine21.com/search?query=제목`
  static List<KoreanRatingLink> build({required String title, String? originalTitle, int? year}) {
    var name = title.trim();
    if (name.isEmpty) {
      name = (originalTitle ?? '').trim();
    }
    if (name.isEmpty) {
      return const <KoreanRatingLink>[];
    }
    final naverQuery = <String>[name, if (year != null && year > 0) '$year', '영화'].join(' ');
    return <KoreanRatingLink>[
      KoreanRatingLink(
        id: 'naver',
        label: '네이버',
        uri: Uri.https('search.naver.com', '/search.naver', <String, String>{
          'where': 'nexearch',
          'query': naverQuery,
        }),
      ),
      KoreanRatingLink(
        id: 'watcha',
        label: '왓챠피디아',
        uri: Uri.https('pedia.watcha.com', '/ko-KR/search', <String, String>{'query': name}),
      ),
      KoreanRatingLink(
        id: 'cine21',
        label: '씨네21',
        uri: Uri.https('cine21.com', '/search', <String, String>{'query': name}),
      ),
    ];
  }
}
