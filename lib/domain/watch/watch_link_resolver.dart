/// 한국에서 자주 나오는 시청 서비스의 공개 제목 검색 주소.
///
/// `{title}`만 치환합니다. 주소 형태를 확인하지 못한 서비스는 넣지 않습니다.
/// 그 서비스는 TMDB 지역 시청 링크([WatchLinkResolver.tmdbWatchUri])로 엽니다.
class ProviderSearchTarget {
  const ProviderSearchTarget({
    required this.providerId,
    required this.serviceName,
    required this.urlTemplate,
  });

  final int providerId;
  final String serviceName;
  final String urlTemplate;
}

/// TMDB provider_id -> 공개 웹 검색 URL(로그인 없이 검색 결과가 나오는 것만).
///
/// 2026-12-11 curl(모바일 Chrome UA)로 확인한 것만 넣었습니다.
/// - Watcha "watcha.com/search?query=" → 200, 결과 HTML에 제목 포함
/// - Apple TV "tv.apple.com/kr/search?term=" → 200, 결과 포함
/// - Prime Video "primevideo.com/region/fe/search/ref=atv_nb_sug?ie=UTF8&phrase=" → 200, 결과 포함
/// - Google Play "play.google.com/store/search?q=&c=movies" → 200, 결과 포함
///
/// 뺀 것: Netflix("/search?q="는 로그인 페이지로 리다이렉트), TVING(온보딩으로 리다이렉트),
/// Disney+(검색 주소 404), Wavve·쿠팡플레이(자바스크립트 앱 껍데기라 확인 불가).
/// 이 서비스들은 TMDB 시청 페이지로 엽니다. 그 페이지의 서비스 로고는 JustWatch를 거쳐 그 작품 페이지로 바로 갑니다.
const List<ProviderSearchTarget> koreanProviderSearchTargets = <ProviderSearchTarget>[
  ProviderSearchTarget(
    providerId: 97,
    serviceName: 'Watcha',
    urlTemplate: 'https://watcha.com/search?query={title}',
  ),
  ProviderSearchTarget(
    providerId: 2,
    serviceName: 'Apple TV',
    urlTemplate: 'https://tv.apple.com/kr/search?term={title}',
  ),
  ProviderSearchTarget(
    providerId: 350,
    serviceName: 'Apple TV Plus',
    urlTemplate: 'https://tv.apple.com/kr/search?term={title}',
  ),
  ProviderSearchTarget(
    providerId: 9,
    serviceName: 'Amazon Prime Video',
    urlTemplate:
        'https://www.primevideo.com/region/fe/search/ref=atv_nb_sug?ie=UTF8&phrase={title}',
  ),
  ProviderSearchTarget(
    providerId: 119,
    serviceName: 'Amazon Prime Video',
    urlTemplate:
        'https://www.primevideo.com/region/fe/search/ref=atv_nb_sug?ie=UTF8&phrase={title}',
  ),
  ProviderSearchTarget(
    providerId: 3,
    serviceName: 'Google Play Movies',
    urlTemplate: 'https://play.google.com/store/search?q={title}&c=movies',
  ),
];

enum WatchLinkKind { providerSearch, tmdbWatch }

class ResolvedWatchLink {
  const ResolvedWatchLink({
    required this.uri,
    required this.kind,
    this.fallback,
  });

  final Uri uri;
  final WatchLinkKind kind;

  /// 검색 주소를 열지 못했을 때 사용할 TMDB 시청 페이지.
  final Uri? fallback;
}

class WatchLinkResolver {
  const WatchLinkResolver({this._targets});

  static final Map<int, ProviderSearchTarget> _defaultById = <int, ProviderSearchTarget>{
    for (final target in koreanProviderSearchTargets) target.providerId: target,
  };

  final List<ProviderSearchTarget>? _targets;

  Map<int, ProviderSearchTarget> get targetsById {
    final custom = _targets;
    if (custom == null) {
      return _defaultById;
    }
    return <int, ProviderSearchTarget>{
      for (final target in custom) target.providerId: target,
    };
  }

  /// 공급자 검색 주소. 없거나 제목이 비어 있으면 null.
  Uri? providerSearchUri({required int? providerId, required String title}) {
    if (providerId == null) {
      return null;
    }
    final target = targetsById[providerId];
    final query = title.trim();
    if (target == null || query.isEmpty) {
      return null;
    }
    final encoded = Uri.encodeQueryComponent(query);
    return Uri.tryParse(target.urlTemplate.replaceAll('{title}', encoded));
  }

  /// TMDB가 지역별로 주는 `link`. http(s)만 허용합니다.
  Uri? tmdbWatchUri(String? link) {
    final raw = link?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty) {
      return null;
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return null;
    }
    return uri;
  }

  /// 탭했을 때 먼저 열 주소.
  ///
  /// TMDB 시청 페이지가 있으면 그것을 먼저 엽니다. 이 페이지는 서비스별로 그 작품 페이지 링크
  /// (예: netflix.com/title/81221938, JustWatch 경유)를 주므로 검색보다 정확하고, 로그인 벽이 없습니다.
  /// 확인된 웹 검색 주소는 TMDB 링크가 없거나 열리지 않을 때 대신 씁니다.
  ResolvedWatchLink? resolve({
    required int? providerId,
    required String title,
    String? tmdbWatchLink,
  }) {
    final search = providerSearchUri(providerId: providerId, title: title);
    final tmdb = tmdbWatchUri(tmdbWatchLink);
    if (tmdb != null) {
      return ResolvedWatchLink(uri: tmdb, kind: WatchLinkKind.tmdbWatch, fallback: search);
    }
    if (search != null) {
      return ResolvedWatchLink(uri: search, kind: WatchLinkKind.providerSearch);
    }
    return null;
  }
}

enum WatchOpenResult { openedSearch, openedTmdb, failed, unavailable }

typedef WatchUrlLauncher = Future<bool> Function(Uri uri);

class WatchLinkOpener {
  const WatchLinkOpener({
    required this._launch,
    this.resolver = const WatchLinkResolver(),
  });

  final WatchUrlLauncher _launch;
  final WatchLinkResolver resolver;

  Future<WatchOpenResult> open({
    required int? providerId,
    required String title,
    String? tmdbWatchLink,
  }) async {
    final resolved = resolver.resolve(
      providerId: providerId,
      title: title,
      tmdbWatchLink: tmdbWatchLink,
    );
    if (resolved == null) {
      return WatchOpenResult.unavailable;
    }
    if (await _try(resolved.uri)) {
      return resolved.kind == WatchLinkKind.providerSearch
          ? WatchOpenResult.openedSearch
          : WatchOpenResult.openedTmdb;
    }
    final fallback = resolved.fallback;
    if (fallback != null && fallback != resolved.uri && await _try(fallback)) {
      return WatchOpenResult.openedSearch;
    }
    return WatchOpenResult.failed;
  }

  Future<WatchOpenResult> openTmdb(String? tmdbWatchLink) async {
    final uri = resolver.tmdbWatchUri(tmdbWatchLink);
    if (uri == null) {
      return WatchOpenResult.unavailable;
    }
    if (await _try(uri)) {
      return WatchOpenResult.openedTmdb;
    }
    return WatchOpenResult.failed;
  }

  Future<bool> _try(Uri uri) async {
    try {
      return await _launch(uri);
    } on Object {
      return false;
    }
  }
}
