/// TMDB `/3/watch/providers/movie?watch_region=KR`의 서비스 한 개.
class StreamingProvider {
  const StreamingProvider({
    required this.id,
    required this.name,
    this.logoUrl,
    this.displayPriority = 9999,
  });

  /// TMDB provider_id
  final int id;
  final String name;
  final String? logoUrl;

  /// TMDB의 KR display_priority. 작을수록 앞.
  final int displayPriority;
}

/// 국내에서 많이 쓰는 OTT를 이 순서로 맨 앞에 보여 줍니다.
///
/// ID는 2026-12-11에 TMDB `/3/watch/providers/movie?watch_region=KR`에서 확인했습니다.
/// 쿠팡플레이는 이 목록에 없어서 이름으로만 찾습니다(TMDB에 생기면 자동으로 앞에 붙습니다).
const List<int> mainKrProviderIds = <int>[
  8, // Netflix
  337, // Disney Plus
  1883, // TVING
  356, // wavve
  97, // Watcha
  350, // Apple TV (+)
  119, // Amazon Prime Video
];

/// 화면에 보여 줄 한국어 이름. 목록에 없으면 TMDB 이름을 그대로 씁니다.
const Map<int, String> krProviderLabels = <int, String>{
  8: '넷플릭스',
  337: '디즈니+',
  1883: '티빙',
  356: '웨이브',
  97: '왓챠',
  350: 'Apple TV+',
  119: '프라임 비디오',
};

String providerLabel(StreamingProvider provider) {
  return krProviderLabels[provider.id] ?? provider.name;
}

bool _isCoupangPlay(StreamingProvider provider) {
  final name = provider.name.toLowerCase().replaceAll(' ', '');
  return name.contains('coupang') || name.contains('쿠팡');
}

/// [providers]를 주요 OTT와 나머지로 나눕니다. 주요 OTT는 [mainKrProviderIds] 순서,
/// 나머지는 TMDB display_priority 순서입니다.
({List<StreamingProvider> main, List<StreamingProvider> others}) splitKrProviders(
  List<StreamingProvider> providers,
) {
  final byId = <int, StreamingProvider>{for (final p in providers) p.id: p};
  final main = <StreamingProvider>[
    for (final id in mainKrProviderIds)
      if (byId[id] != null) byId[id]!,
  ];
  for (final provider in providers) {
    if (_isCoupangPlay(provider) && !main.contains(provider)) {
      // 쿠팡플레이는 국내 OTT 뒤, Apple TV+·프라임 비디오 앞에 둡니다.
      final foreign = main.indexWhere((StreamingProvider p) => p.id == 350 || p.id == 119);
      main.insert(foreign < 0 ? main.length : foreign, provider);
    }
  }
  final mainIds = main.map((StreamingProvider p) => p.id).toSet();
  final others = providers.where((StreamingProvider p) => !mainIds.contains(p.id)).toList()
    ..sort((StreamingProvider a, StreamingProvider b) {
      final byPriority = a.displayPriority.compareTo(b.displayPriority);
      return byPriority != 0 ? byPriority : a.name.compareTo(b.name);
    });
  return (main: main, others: others);
}
