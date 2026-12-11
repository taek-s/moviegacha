import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../core/network/json_http.dart';
import '../core/network/proxy_endpoint.dart';
import '../data/providers/default_critic_quotes.dart';
import '../data/repositories/mock_movie_repository.dart';
import '../data/repositories/tmdb_movie_repository.dart';
import '../data/services/hive_archive_repository.dart';
import '../data/services/hive_wishlist_repository.dart';
import '../domain/models/wishlist_entry.dart';
import '../domain/repositories/wishlist_repository.dart';
import 'features/archive/view_models/wishlist_view_model.dart';
import '../data/services/omdb_ratings_cache.dart';
import '../data/services/omdb_service.dart';
import '../data/services/preferences_filter_store.dart';
import '../data/services/preferences_settings_store.dart';
import '../data/services/proxy_translation_service.dart';
import '../data/services/tmdb_service.dart';
import '../domain/models/archive_entry.dart';
import '../domain/models/genre.dart';
import 'core/watch/external_url_opener.dart';
import '../domain/models/movie_filters.dart';
import '../domain/models/watch_provider.dart';
import '../domain/repositories/archive_repository.dart';
import '../domain/repositories/filter_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/translation/translation_service.dart';
import '../domain/repositories/movie_repository.dart';
import '../domain/services/critic_quote_provider.dart';
import '../domain/use_cases/recommend_movie.dart';
import 'features/archive/view_models/archive_view_model.dart';
import 'features/filters/view_models/filter_view_model.dart';
import 'features/recommend/view_models/recommend_view_model.dart';

final Provider<AppConfig> appConfigProvider = Provider<AppConfig>(
  (Ref ref) => AppConfig.fromEnvironment(),
);

final Provider<http.Client> httpClientProvider = Provider<http.Client>((Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final Provider<JsonHttp> jsonHttpProvider = Provider<JsonHttp>(
  (Ref ref) => JsonHttp(ref.watch(httpClientProvider)),
);

/// 평론 한줄 출처. 새 구현을 이 목록에 추가하면 카드에 함께 나타납니다.
final Provider<CriticQuoteProvider> criticQuoteProvider = Provider<CriticQuoteProvider>(
  (Ref ref) => const CompositeCriticQuoteProvider(<CriticQuoteProvider>[
    MetacriticScoreQuoteProvider(),
    TmdbReviewExcerptProvider(),
  ]),
);

final Provider<MovieRepository> movieRepositoryProvider = Provider<MovieRepository>((
  Ref ref,
) {
  final config = ref.watch(appConfigProvider);
  final quotes = ref.watch(criticQuoteProvider);
  if (config.demoMode) {
    return MockMovieRepository(criticQuotes: quotes);
  }
  final httpClient = ref.watch(jsonHttpProvider);
  final endpoint = ProxyEndpoint(config.apiBaseUrl);
  return TmdbMovieRepository(
    tmdb: TmdbService(http: httpClient, endpoint: endpoint),
    omdb: OmdbService(
      http: httpClient,
      endpoint: endpoint,
      cache: PreferencesOmdbRatingsCache(),
    ),
    criticQuotes: quotes,
  );
});

final Provider<FilterRepository> filterRepositoryProvider = Provider<FilterRepository>(
  (Ref ref) => PreferencesFilterRepository(),
);

final Provider<RecommendMovie> recommendMovieProvider = Provider<RecommendMovie>(
  (Ref ref) => RecommendMovie(repository: ref.watch(movieRepositoryProvider)),
);

final NotifierProvider<RecommendViewModel, RecommendUiState> recommendViewModelProvider =
    NotifierProvider<RecommendViewModel, RecommendUiState>(RecommendViewModel.new);

final AsyncNotifierProvider<FilterViewModel, MovieFilters> filterViewModelProvider =
    AsyncNotifierProvider<FilterViewModel, MovieFilters>(FilterViewModel.new);

final FutureProvider<List<Genre>> genreListProvider = FutureProvider<List<Genre>>((
  Ref ref,
) {
  return ref.watch(movieRepositoryProvider).genres();
});

/// 한국 OTT 목록(필터의 "내 OTT"). 실패하면 화면에서 다시 시도할 수 있습니다.
final FutureProvider<List<StreamingProvider>> watchProviderListProvider =
    FutureProvider<List<StreamingProvider>>((Ref ref) {
      return ref.watch(movieRepositoryProvider).watchProviders();
    });

/// 이미 본 영화 아카이브 저장소. 기기 안 Hive 박스에 저장합니다.
final Provider<ArchiveRepository> archiveRepositoryProvider = Provider<ArchiveRepository>(
  (Ref ref) => HiveArchiveRepository(),
);

final AsyncNotifierProvider<ArchiveViewModel, List<ArchiveEntry>> archiveViewModelProvider =
    AsyncNotifierProvider<ArchiveViewModel, List<ArchiveEntry>>(ArchiveViewModel.new);

/// "보고 싶어요" 저장소. 기기 안 Hive 박스(`wishlist_v1`)에 저장합니다.
final Provider<WishlistRepository> wishlistRepositoryProvider = Provider<WishlistRepository>(
  (Ref ref) => HiveWishlistRepository(),
);

final AsyncNotifierProvider<WishlistViewModel, List<WishlistEntry>> wishlistViewModelProvider =
    AsyncNotifierProvider<WishlistViewModel, List<WishlistEntry>>(WishlistViewModel.new);

/// 이 영화가 "보고 싶어요"에 있는지
final wishlistedProvider = Provider.family<bool, int>((Ref ref, int movieId) {
  final entries = ref.watch(wishlistViewModelProvider).asData?.value ?? const <WishlistEntry>[];
  return entries.any((WishlistEntry e) => e.movieId == movieId);
});

/// 영화 id로 찾은 아카이브 항목. 결과 카드에 내 별점을 보여 줄 때 씁니다.
final archiveEntryProvider = Provider.family<ArchiveEntry?, int>((Ref ref, int movieId) {
  final entries = ref.watch(archiveViewModelProvider).asData?.value ?? const <ArchiveEntry>[];
  for (final entry in entries) {
    if (entry.movieId == movieId) {
      return entry;
    }
  }
  return null;
});

/// 영어 글 번역. 같은 글은 한 번만 요청합니다. 데모 모드에서는 쓸 수 없습니다.
final Provider<TranslationService> translationServiceProvider = Provider<TranslationService>((
  Ref ref,
) {
  final config = ref.watch(appConfigProvider);
  if (config.demoMode) {
    return const DisabledTranslationService();
  }
  return CachedTranslationService(
    ProxyTranslationService(
      http: ref.watch(jsonHttpProvider),
      endpoint: ProxyEndpoint(config.apiBaseUrl),
    ),
  );
});

final Provider<SettingsRepository> settingsRepositoryProvider = Provider<SettingsRepository>(
  (Ref ref) => PreferencesSettingsRepository(),
);

/// 자동 번역 설정(기본 켜짐). 기기에 저장합니다.
class AutoTranslateNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(settingsRepositoryProvider).loadAutoTranslate();

  Future<void> set(bool value) async {
    state = AsyncData<bool>(value);
    await ref.read(settingsRepositoryProvider).saveAutoTranslate(value);
  }
}

final AsyncNotifierProvider<AutoTranslateNotifier, bool> autoTranslateProvider =
    AsyncNotifierProvider<AutoTranslateNotifier, bool>(AutoTranslateNotifier.new);

/// 화면 테마 설정(기본 다크). 기기에 저장합니다.
class ThemeChoiceNotifier extends AsyncNotifier<ThemeChoice> {
  @override
  Future<ThemeChoice> build() => ref.read(settingsRepositoryProvider).loadThemeChoice();

  Future<void> set(ThemeChoice value) async {
    state = AsyncData<ThemeChoice>(value);
    await ref.read(settingsRepositoryProvider).saveThemeChoice(value);
  }
}

final AsyncNotifierProvider<ThemeChoiceNotifier, ThemeChoice> themeChoiceProvider =
    AsyncNotifierProvider<ThemeChoiceNotifier, ThemeChoice>(ThemeChoiceNotifier.new);

/// 외부 앱 또는 브라우저로 주소를 엽니다. 테스트에서 바꿔 끼웁니다.
final Provider<Future<bool> Function(Uri)> externalUrlLauncherProvider =
    Provider<Future<bool> Function(Uri)>((Ref ref) => openExternalUrl);

final personSearchProvider =
    NotifierProvider.family<PersonSearchViewModel, PersonSearchState, PersonRole>(
      PersonSearchViewModel.new,
    );
