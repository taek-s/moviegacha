import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../../domain/models/genre.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/watch_provider.dart';
import '../../../app_providers.dart';
import '../../../core/catalog/filter_options.dart';
import '../../about/views/about_view.dart';
import '../../archive/views/archive_view.dart';
import '../../archive/views/watched_sheet.dart';
import '../../filters/views/filter_view.dart';
import '../view_models/recommend_view_model.dart';
import 'movie_result_card.dart';

class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recommendViewModelProvider);
    final filters = ref.watch(filterViewModelProvider);
    final genres = ref.watch(genreListProvider);
    final providers =
        ref.watch(watchProviderListProvider).asData?.value ?? const <StreamingProvider>[];
    final demo = ref.watch(appConfigProvider).demoMode;
    final loadingFilters = filters.isLoading;
    final busy = state.status == RecommendStatus.loading;
    final enabled = !loadingFilters && !busy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('무비가챠'),
        actions: <Widget>[
          IconButton(
            key: const Key('archive_button'),
            tooltip: '내 아카이브',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (BuildContext context) => const ArchiveView()),
              );
            },
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
          IconButton(
            key: const Key('filter_button'),
            tooltip: '필터',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (BuildContext context) => const FilterView()),
              );
            },
            icon: const Icon(Icons.tune),
          ),
          IconButton(
            key: const Key('about_button'),
            tooltip: '정보',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (BuildContext context) => const AboutView()),
              );
            },
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: AppFrame(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (demo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '데모 데이터로 동작 중입니다. API 키를 넣으면 실제 영화를 뽑습니다.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  filters.when(
                    data: (MovieFilters value) => _FilterSummary(
                      filters: value,
                      genres: genres.asData?.value ?? const <Genre>[],
                      providers: providers,
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (Object error, StackTrace stack) => Text('필터를 불러오지 못했습니다.'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _FadeSwap(
                changeId: state.movie?.id ?? state.status,
                child: _ResultBody(state: state),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (state.seenIds.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () => ref.read(recommendViewModelProvider.notifier).resetSeen(),
                        child: Text('뽑기 기록 초기화 (${state.seenIds.length}편)'),
                      ),
                    ),
                  FilledButton(
                    key: const Key('recommend_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.indigo,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppTheme.indigo,
                      disabledForegroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(64),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: enabled
                        ? () => ref.read(recommendViewModelProvider.notifier).recommend()
                        : null,
                    child: busy
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text(
                                '뽑는 중',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                            ],
                          )
                        : Text(
                            _buttonLabel(
                              loadingFilters: loadingFilters,
                              hasMovie: state.movie != null,
                            ),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '결제 없이, 조건에 맞는 영화 한 편',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buttonLabel({required bool loadingFilters, required bool hasMovie}) {
    if (loadingFilters) {
      return '필터 준비 중';
    }
    if (hasMovie) {
      return '한 장 더 뽑기';
    }
    return '가챠 돌리기';
  }
}

class _FilterSummary extends StatelessWidget {
  const _FilterSummary({required this.filters, required this.genres, required this.providers});

  final MovieFilters filters;
  final List<Genre> genres;
  final List<StreamingProvider> providers;

  @override
  Widget build(BuildContext context) {
    final normalized = filters.normalized();
    if (!normalized.hasAny) {
      return Text(
        '전체 영화에서 뽑기',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    final chips = <Widget>[
      for (final id in normalized.genreIds) Chip(label: Text(_genreName(id))),
      if (normalized.originCountry != null)
        Chip(label: Text(labelFor(originCountries, normalized.originCountry))),
      if (normalized.originalLanguage != null)
        Chip(label: Text(labelFor(originalLanguages, normalized.originalLanguage))),
      if (normalized.director != null) Chip(label: Text('감독 ${normalized.director!.name}')),
      if (normalized.cast != null) Chip(label: Text('출연 ${normalized.cast!.name}')),
      if (normalized.yearFrom != null || normalized.yearTo != null)
        Chip(label: Text(_yearLabel(normalized))),
      if (normalized.minRating != null)
        Chip(label: Text('평점 ${normalized.minRating!.toStringAsFixed(1)}+')),
      if (normalized.minVoteCount != null) Chip(label: Text('투표 ${normalized.minVoteCount!}+')),
      if (normalized.providerIds.isNotEmpty)
        Chip(
          key: const Key('summary_providers'),
          label: Text(_providerLabel(normalized.providerIds)),
        ),
      if (normalized.runtimeMin != null || normalized.runtimeMax != null)
        Chip(
          label: Text('러닝타임 ${runtimeFilterLabel(normalized.runtimeMin, normalized.runtimeMax)}'),
        ),
    ];
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }

  String _providerLabel(List<int> ids) {
    final names = <String>[
      for (final id in ids)
        for (final provider in providers)
          if (provider.id == id) providerLabel(provider),
    ];
    if (names.length == ids.length && names.length <= 2) {
      return names.join(', ');
    }
    return '내 OTT ${ids.length}개';
  }

  String _genreName(int id) {
    for (final genre in genres) {
      if (genre.id == id) {
        return genre.name;
      }
    }
    return '장르 $id';
  }

  String _yearLabel(MovieFilters filters) {
    final from = filters.yearFrom;
    final to = filters.yearTo;
    if (from != null && to != null) {
      return '$from-$to';
    }
    if (from != null) {
      return '$from년 이후';
    }
    return '$to년 이전';
  }
}

class _ResultBody extends ConsumerWidget {
  const _ResultBody({required this.state});

  final RecommendUiState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movie = state.movie;
    if (movie != null) {
      final archived = ref.watch(archiveEntryProvider(movie.id));
      return Column(
        children: <Widget>[
          if (state.message != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Text(state.message!),
            ),
          Expanded(
            child: MovieResultCard(
              movie: movie,
              archived: archived,
              onMarkWatched: () async {
                final messenger = ScaffoldMessenger.of(context);
                final result = await showWatchedSheet(
                  context,
                  title: movie.title,
                  existing: archived,
                );
                final notifier = ref.read(archiveViewModelProvider.notifier);
                switch (result) {
                  case WatchedSave(:final stars, :final memo):
                    if (archived == null) {
                      await notifier.saveMovie(movie, stars: stars, memo: memo);
                      messenger.showSnackBar(
                        const SnackBar(content: Text('아카이브에 저장했습니다.')),
                      );
                    } else {
                      await notifier.updateEntry(archived, stars: stars, memo: memo);
                    }
                  case WatchedDelete():
                    if (archived != null) {
                      await notifier.delete(archived.movieId);
                    }
                  case null:
                    break;
                }
              },
            ),
          ),
        ],
      );
    }
    return _MessageState(state: state);
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.state});

  final RecommendUiState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    late final String title;
    late final String body;
    late final Key key;
    switch (state.status) {
      case RecommendStatus.loading:
        title = '뽑는 중';
        body = '필터에 맞는 영화 한 편을 고르고 있습니다.';
        key = const Key('loading_state');
      case RecommendStatus.empty:
        title = '빈 뽑기';
        body = state.message ?? '조건에 맞는 영화가 없습니다. 필터를 조금 풀어 보세요.';
        key = const Key('empty_state');
      case RecommendStatus.exhausted:
        title = '더 이상 새 카드가 없습니다';
        body = state.message ?? '이번 세션에서 조건에 맞는 영화를 모두 뽑았습니다.';
        key = const Key('exhausted_state');
      case RecommendStatus.retry:
        title = '다시 한 번';
        body = state.message ?? '이번 뽑기에서는 새 영화가 나오지 않았습니다.';
        key = const Key('retry_state');
      case RecommendStatus.error:
        title = '뽑기에 실패했습니다';
        body = state.message ?? '다시 시도해 주세요.';
        key = const Key('error_state');
      case RecommendStatus.idle:
      case RecommendStatus.ready:
        title = '어떤 영화가 나올까요';
        body = '가챠를 돌리면 지금 필터에 맞는 영화 한 편이 나옵니다. 마음에 들 때까지 다시 뽑을 수 있어요.';
        key = const Key('initial_state');
    }
    return Center(
      key: key,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.movie_filter_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FadeSwap extends StatefulWidget {
  const _FadeSwap({required this.changeId, required this.child});

  final Object changeId;
  final Widget child;

  @override
  State<_FadeSwap> createState() => _FadeSwapState();
}

class _FadeSwapState extends State<_FadeSwap> {
  double _opacity = 0;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(covariant _FadeSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changeId != widget.changeId) {
      _opacity = 0;
      _reveal();
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() => _opacity = 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _opacity,
      child: widget.child,
    );
  }
}
