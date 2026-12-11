import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/genre.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/watch_provider.dart';
import '../../../app_providers.dart';
import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../core/widgets/grade_badge.dart';
import '../../about/views/about_view.dart';
import '../../archive/views/archive_view.dart';
import '../../archive/views/watched_sheet.dart';
import '../../filters/views/filter_view.dart';
import '../view_models/recommend_view_model.dart';
import 'draw_button.dart';
import 'filter_strip.dart';
import 'movie_result_card.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  final ScrollController _scroll = ScrollController();
  bool _extended = true;

  /// 카드 제목이 화면 위로 지나갔는지. 그러면 앱바 제목이 "영화 제목 + 등급 배지"로 바뀝니다.
  bool _titleScrolledAway = false;

  /// 카드가 맨 위로 올라와 화면에 보이게 된 영화 id. 등급 연출은 이 id가 같아질 때 시작합니다.
  int? _revealedId;
  int _scrollRun = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// 새 영화가 나오면 카드를 맨 위로 스크롤하고, 스크롤이 끝난 뒤에 등급 연출을 시작합니다.
  Future<void> _onNewMovie(int id) async {
    final run = ++_scrollRun;
    setState(() => _extended = true);
    // 새 카드가 배치된 다음 프레임에 스크롤 위치를 확인합니다.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || run != _scrollRun) {
      return;
    }
    if (_scroll.hasClients && _scroll.offset > 1) {
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _scroll.jumpTo(0);
      } else {
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    }
    if (!mounted || run != _scrollRun) {
      return;
    }
    setState(() => _revealedId = id);
  }

  static const double _titleScrollThreshold = 200;

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }
    var extended = _extended;
    if (notification is ScrollUpdateNotification) {
      // scrollDelta > 0: 아래로 읽어 내려가는 중 → 접기, < 0: 위로 되돌리는 중 → 펼치기
      final delta = notification.scrollDelta ?? 0;
      if (delta > 1) {
        extended = false;
      } else if (delta < -1) {
        extended = true;
      }
    }
    if (notification.metrics.pixels <= 24) {
      extended = true;
    }
    final away = notification.metrics.pixels > _titleScrollThreshold;
    if (away != _titleScrolledAway) {
      setState(() => _titleScrolledAway = away);
    }
    if (extended != _extended) {
      setState(() => _extended = extended);
    }
    return false;
  }

  void _openFilters() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext context) => const FilterView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(recommendViewModelProvider.select((RecommendUiState s) => s.movie?.id), (
      int? previous,
      int? next,
    ) {
      if (next != null && next != previous) {
        _onNewMovie(next);
      }
    });
    final state = ref.watch(recommendViewModelProvider);
    final filters = ref.watch(filterViewModelProvider);
    final genres = ref.watch(genreListProvider);
    final providers =
        ref.watch(watchProviderListProvider).asData?.value ?? const <StreamingProvider>[];
    final demo = ref.watch(appConfigProvider).demoMode;
    final loadingFilters = filters.isLoading;
    final busy = state.status == RecommendStatus.loading;
    final enabled = !loadingFilters && !busy;
    final theme = Theme.of(context);
    final movie = state.movie;

    return Scaffold(
      appBar: AppBar(
        title: _AppBarTitle(movie: _titleScrolledAway ? movie : null),
        actions: <Widget>[
          if (state.seenIds.isNotEmpty)
            IconButton(
              key: const Key('reset_seen_button'),
              tooltip: '뽑기 기록 초기화 (${state.seenIds.length}편)',
              onPressed: busy
                  ? null
                  : () => ref.read(recommendViewModelProvider.notifier).resetSeen(),
              icon: const Icon(Icons.restart_alt),
            ),
          IconButton(
            key: const Key('archive_button'),
            tooltip: '내 영화 (봤어요 · 보고 싶어요)',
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
            onPressed: _openFilters,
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: DrawButton(
        extended: _extended,
        busy: busy,
        enabled: enabled || busy,
        pulseTrigger: movie?.id,
        onPressed: () => ref.read(recommendViewModelProvider.notifier).recommend(),
      ),
      body: AppFrame(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (demo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '데모 데이터로 동작 중입니다. API 키를 넣으면 실제 영화를 뽑습니다.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  filters.when(
                    data: (MovieFilters value) => FilterStrip(
                      filters: value,
                      genres: genres.asData?.value ?? const <Genre>[],
                      providers: providers,
                      onOpenFilters: _openFilters,
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (Object error, StackTrace stack) => const Text('필터를 불러오지 못했습니다.'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: KeyedSubtree(
                        key: const Key('result_scroll_area'),
                        child: _FadeSwap(
                          changeId: movie?.id ?? state.status,
                          child: _ResultBody(
                            state: state,
                            controller: _scroll,
                            revealEnabled: movie != null && _revealedId == movie.id,
                            onResetSeen: busy
                                ? null
                                : () => ref.read(recommendViewModelProvider.notifier).resetSeen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const _BottomScrim(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 뽑기 버튼 뒤를 덮는 하단 스크림. 글자가 버튼 밑을 지나갈 때 서서히 사라지게 합니다.
class _BottomScrim extends StatelessWidget {
  const _BottomScrim();

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).scaffoldBackgroundColor;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: AppSpacing.scrimHeight + bottomSafeInset(context),
      child: IgnorePointer(
        child: DecoratedBox(
          key: const Key('bottom_scrim'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: <Color>[
                surface,
                surface.withValues(alpha: 0.82),
                surface.withValues(alpha: 0),
              ],
              stops: const <double>[0.08, 0.48, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// 앱바 제목: 평소엔 "무비가챠", 카드를 스크롤해 제목이 지나가면 "영화 제목 + 등급 배지(sm)".
class _AppBarTitle extends StatelessWidget {
  const _AppBarTitle({required this.movie});

  final MovieDetail? movie;

  @override
  Widget build(BuildContext context) {
    final current = movie;
    final grade = current == null ? null : computeMovieGrade(current.ratings);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: current == null
          ? const Align(
              key: ValueKey<String>('app_title'),
              alignment: Alignment.centerLeft,
              child: Text('무비가챠'),
            )
          : Row(
              key: const ValueKey<String>('movie_title_bar'),
              children: <Widget>[
                Flexible(
                  child: Text(
                    current.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.appBarTitle.copyWith(color: context.cs.onSurface),
                  ),
                ),
                if (grade != null) ...<Widget>[
                  const SizedBox(width: 8),
                  GradeBadge.fromGrade(
                    grade,
                    key: const Key('appbar_grade_badge'),
                    size: GradeBadgeSize.sm,
                  ),
                ],
              ],
            ),
    );
  }
}

class _ResultBody extends ConsumerWidget {
  const _ResultBody({
    required this.state,
    required this.controller,
    required this.revealEnabled,
    required this.onResetSeen,
  });

  final RecommendUiState state;
  final ScrollController controller;
  final bool revealEnabled;
  final VoidCallback? onResetSeen;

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
              controller: controller,
              bottomPadding: AppSpacing.fabClearance + bottomSafeInset(context),
              revealEnabled: revealEnabled,
              wishlisted: ref.watch(wishlistedProvider(movie.id)),
              onToggleWishlist: () async {
                final messenger = ScaffoldMessenger.of(context);
                final added = await ref.read(wishlistViewModelProvider.notifier).toggle(movie);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(added ? '보고 싶어요에 담았어요.' : '보고 싶어요에서 뺐어요.'),
                  ),
                );
              },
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
                      // 본 영화는 "보고 싶어요"에서 뺍니다.
                      await ref.read(wishlistViewModelProvider.notifier).remove(movie.id);
                      messenger.showSnackBar(
                        const SnackBar(content: Text('평가와 함께 "봤어요"에 저장했어요.')),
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
    return _MessageState(state: state, onResetSeen: onResetSeen);
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.state, required this.onResetSeen});

  final RecommendUiState state;
  final VoidCallback? onResetSeen;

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
        padding: EdgeInsets.fromLTRB(32, 0, 32, AppSpacing.fabClearance + bottomSafeInset(context)),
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
            if (state.status == RecommendStatus.exhausted) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton.tonal(
                key: const Key('exhausted_reset_button'),
                onPressed: onResetSeen,
                child: const Text('뽑기 기록 초기화'),
              ),
            ],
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
