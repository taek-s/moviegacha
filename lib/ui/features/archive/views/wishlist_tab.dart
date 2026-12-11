import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/models/wishlist_entry.dart';
import '../../../app_providers.dart';
import '../../../core/catalog/record_labels.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../core/widgets/grade_badge.dart';
import 'watched_sheet.dart';

/// "보고 싶어요" 탭. 최근 담은 순이고, 항목마다 "봤어요 · 평가하기"로 옮기거나 뺄 수 있습니다.
class WishlistTab extends ConsumerWidget {
  const WishlistTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistViewModelProvider);
    return wishlist.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) => Center(child: Text(messageOf(error))),
      data: (List<WishlistEntry> entries) {
        if (entries.isEmpty) {
          return const _EmptyWishlist();
        }
        return ListView(
          key: const Key('wishlist_list'),
          padding: EdgeInsets.only(top: 8, bottom: 24 + bottomSafeInset(context)),
          children: <Widget>[
            for (final entry in entries)
              _WishlistTile(
                entry: entry,
                onRate: () => _rate(context, ref, entry),
                onRemove: () => _remove(context, ref, entry),
              ),
          ],
        );
      },
    );
  }

  /// 별점 시트를 열고, 저장하면 "봤어요"로 옮기고 "보고 싶어요"에서 뺍니다.
  Future<void> _rate(BuildContext context, WidgetRef ref, WishlistEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await showWatchedSheet(context, title: entry.title);
    if (result is! WatchedSave) {
      return;
    }
    await ref
        .read(archiveViewModelProvider.notifier)
        .save(
          ArchiveEntry(
            movieId: entry.movieId,
            title: entry.title,
            originalTitle: entry.originalTitle,
            posterUrl: entry.posterUrl,
            year: entry.year,
            stars: ArchiveEntry.clampStars(result.stars),
            memo: result.memo.trim(),
            watchedAt: DateTime.now(),
            score: entry.score,
            tier: entry.tier,
          ),
        );
    await ref.read(wishlistViewModelProvider.notifier).remove(entry.movieId);
    messenger.showSnackBar(
      SnackBar(content: Text('"${entry.title}"을(를) 평가와 함께 "봤어요"로 옮겼어요.')),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, WishlistEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(wishlistViewModelProvider.notifier).remove(entry.movieId);
    messenger.showSnackBar(SnackBar(content: Text('"${entry.title}"을(를) 보고 싶어요에서 뺐어요.')));
  }
}

class _WishlistTile extends StatelessWidget {
  const _WishlistTile({required this.entry, required this.onRate, required this.onRemove});

  final WishlistEntry entry;
  final VoidCallback onRate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tier = GradeTier.fromLabel(entry.tier);
    final poster = entry.posterUrl;
    return Padding(
      key: Key('wishlist_entry_${entry.movieId}'),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH, vertical: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: AppRadius.smAll,
                child: SizedBox(
                  width: 52,
                  height: 78,
                  child: poster == null
                      ? ColoredBox(
                          color: scheme.surfaceContainerHighest,
                          child: const Icon(Icons.movie_outlined, size: 22),
                        )
                      : Image.network(
                          poster.replaceFirst('/w500/', '/w154/'),
                          fit: BoxFit.cover,
                          errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                              ColoredBox(color: scheme.surfaceContainerHighest),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (tier != null) ...<Widget>[
                          const SizedBox(width: 8),
                          GradeBadge(tier: tier, score: entry.score, size: GradeBadgeSize.sm),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      <String>[
                        if (entry.year != null) '${entry.year}',
                        '${_date(entry.addedAt)} 담음',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        FilledButton.tonalIcon(
                          key: Key('wishlist_rate_${entry.movieId}'),
                          onPressed: onRate,
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.star_rounded, size: 18),
                          label: const Text(watchedActionLabel),
                        ),
                        const Spacer(),
                        IconButton(
                          key: Key('wishlist_remove_${entry.movieId}'),
                          tooltip: '보고 싶어요에서 빼기',
                          onPressed: onRemove,
                          icon: Icon(
                            Icons.bookmark_remove_outlined,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _date(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}.${two(value.month)}.${two(value.day)}';
  }
}

class _EmptyWishlist extends StatelessWidget {
  const _EmptyWishlist();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('wishlist_empty'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(32, 0, 32, bottomSafeInset(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.bookmark_border_rounded, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('보고 싶은 영화가 아직 없어요', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '뽑은 영화가 궁금하면 카드의 "보고 싶어요"를 눌러 담아 두세요. 나중에 보고 나서 여기서 바로 평가할 수 있어요.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
