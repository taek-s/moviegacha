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

/// TMDB provider_id -> 검색 URL.
///
/// ID는 공개된 TMDB watch provider 목록(jellyfin/TMDbLib#482에 정리된 621개)에서 확인했습니다.
/// 검색 주소는 각 서비스가 200으로 응답하거나, 앱 코드가 그 쿼리를 읽는지 확인한 것만 넣었습니다.
const List<ProviderSearchTarget> koreanProviderSearchTargets = <ProviderSearchTarget>[
  ProviderSearchTarget(
    providerId: 8,
    serviceName: 'Netflix',
    urlTemplate: 'https://www.netflix.com/search?q={title}',
  ),
  ProviderSearchTarget(
    providerId: 175,
    serviceName: 'Netflix Kids',
    urlTemplate: 'https://www.netflix.com/search?q={title}',
  ),
  ProviderSearchTarget(
    providerId: 1796,
    serviceName: 'Netflix Basic with Ads',
    urlTemplate: 'https://www.netflix.com/search?q={title}',
  ),
  ProviderSearchTarget(
    providerId: 97,
    serviceName: 'Watcha',
    urlTemplate: 'https://watcha.com/search?query={title}',
  ),
  ProviderSearchTarget(
    providerId: 356,
    serviceName: 'Wavve',
    urlTemplate: 'https://www.wavve.com/search?searchWord={title}',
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

  /// 탭했을 때 먼저 열 주소. 검색 주소가 있으면 그걸, 없으면 TMDB 링크를 고릅니다.
  ResolvedWatchLink? resolve({
    required int? providerId,
    required String title,
    String? tmdbWatchLink,
  }) {
    final search = providerSearchUri(providerId: providerId, title: title);
    final fallback = tmdbWatchUri(tmdbWatchLink);
    if (search != null) {
      return ResolvedWatchLink(
        uri: search,
        kind: WatchLinkKind.providerSearch,
        fallback: fallback,
      );
    }
    if (fallback != null) {
      return ResolvedWatchLink(uri: fallback, kind: WatchLinkKind.tmdbWatch);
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
      return WatchOpenResult.openedTmdb;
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
