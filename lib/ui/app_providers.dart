import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../core/network/json_http.dart';
import '../core/network/proxy_endpoint.dart';
import '../data/providers/default_critic_quotes.dart';
import '../data/repositories/mock_movie_repository.dart';
import '../data/repositories/tmdb_movie_repository.dart';
import '../data/services/omdb_ratings_cache.dart';
import '../data/services/omdb_service.dart';
import '../data/services/preferences_filter_store.dart';
import '../data/services/tmdb_service.dart';
import '../domain/models/genre.dart';
import '../domain/models/movie_filters.dart';
import '../domain/repositories/filter_repository.dart';
import '../domain/repositories/movie_repository.dart';
import '../domain/services/critic_quote_provider.dart';
import '../domain/use_cases/recommend_movie.dart';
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

final personSearchProvider =
    NotifierProvider.family<PersonSearchViewModel, PersonSearchState, PersonRole>(
      PersonSearchViewModel.new,
    );
