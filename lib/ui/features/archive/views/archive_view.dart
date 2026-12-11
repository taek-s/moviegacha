import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/use_cases/archive_query.dart';
import '../../../app_providers.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../core/widgets/grade_badge.dart';
import 'star_rating_picker.dart';
import 'watched_sheet.dart';

/// 이미 본 영화 아카이브. 별점별로 거르거나 묶어 보고, 날짜 또는 별점으로 정렬합니다.
class ArchiveView extends ConsumerStatefulWidget {
  const ArchiveView({super.key});

  @override
  ConsumerState<ArchiveView> createState() => _ArchiveViewState();
}

class _ArchiveViewState extends ConsumerState<ArchiveView> {
  ArchiveSort _sort = ArchiveSort.stars;
  double? _starFilter;

  @override
  Widget build(BuildContext context) {
    final archive = ref.watch(archiveViewModelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('내 아카이브')),
      body: AppFrame(
        child: archive.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stack) => Center(child: Text(messageOf(error))),
          data: (List<ArchiveEntry> entries) {
            if (entries.isEmpty) {
              return const _EmptyArchive();
            }
            final counts = countByStars(entries);
            final filter = counts.containsKey(_starFilter) ? _starFilter : null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    children: <Widget>[
                      ChoiceChip(
                        key: const Key('archive_filter_all'),
                        label: Text('전체 ${entries.length}'),
                        selected: filter == null,
                        onSelected: (_) => setState(() => _starFilter = null),
                      ),
                      for (final entry in counts.entries) ...<Widget>[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: Key('archive_filter_${entry.key}'),
                          label: Text('★ ${formatStars(entry.key)}  ${entry.value}'),
                          selected: filter == entry.key,
                          onSelected: (_) => setState(() => _starFilter = entry.key),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: SegmentedButton<ArchiveSort>(
                    segments: <ButtonSegment<ArchiveSort>>[
                      for (final sort in ArchiveSort.values)
                        ButtonSegment<ArchiveSort>(
                          value: sort,
                          label: Text(sort.label, key: Key('archive_sort_${sort.name}')),
                        ),
                    ],
                    selected: <ArchiveSort>{_sort},
                    onSelectionChanged: (Set<ArchiveSort> value) =>
                        setState(() => _sort = value.first),
                  ),
                ),
                Expanded(child: _buildList(entries, filter)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildList(List<ArchiveEntry> entries, double? filter) {
    final children = <Widget>[];
    if (filter == null && _sort == ArchiveSort.stars) {
      for (final group in groupArchiveByStars(entries)) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: <Widget>[
                StarRow(value: group.stars, size: 18),
                const SizedBox(width: 8),
                Text(
                  '${formatStars(group.stars)} · ${group.entries.length}편',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
        );
        for (final entry in group.entries) {
          children.add(_ArchiveTile(entry: entry, onTap: () => _edit(entry)));
        }
      }
    } else {
      for (final entry in queryArchive(entries, sort: _sort, starFilter: filter)) {
        children.add(_ArchiveTile(entry: entry, onTap: () => _edit(entry)));
      }
    }
    return ListView(
      key: const Key('archive_list'),
      padding: EdgeInsets.only(bottom: 24 + bottomSafeInset(context)),
      children: children,
    );
  }

  Future<void> _edit(ArchiveEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await showWatchedSheet(context, title: entry.title, existing: entry);
    final notifier = ref.read(archiveViewModelProvider.notifier);
    switch (result) {
      case WatchedSave(:final stars, :final memo):
        await notifier.updateEntry(entry, stars: stars, memo: memo);
      case WatchedDelete():
        await notifier.delete(entry.movieId);
        messenger.showSnackBar(SnackBar(content: Text('"${entry.title}"을(를) 삭제했습니다.')));
      case null:
        break;
    }
  }
}

class _ArchiveTile extends StatelessWidget {
  const _ArchiveTile({required this.entry, required this.onTap});

  final ArchiveEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tier = GradeTier.fromLabel(entry.tier);
    final poster = entry.posterUrl;
    return ListTile(
      key: Key('archive_entry_${entry.movieId}'),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 44,
          height: 64,
          child: poster == null
              ? const _PosterIcon()
              : Image.network(
                  poster.replaceFirst('/w500/', '/w154/'),
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                      const _PosterIcon(),
                ),
        ),
      ),
      title: Row(
        children: <Widget>[
          Flexible(child: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (tier != null) ...<Widget>[const SizedBox(width: 6), TierChip(tier: tier)],
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              StarRow(value: entry.stars, size: 14),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  <String>[
                    formatStars(entry.stars),
                    if (entry.year != null) '${entry.year}',
                    '${_date(entry.watchedAt)} 저장',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (entry.memo.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(entry.memo, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
      trailing: const Icon(Icons.edit_outlined, size: 18),
    );
  }

  String _date(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}.${two(value.month)}.${two(value.day)}';
  }
}

class _PosterIcon extends StatelessWidget {
  const _PosterIcon();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.movie_outlined, size: 20),
    );
  }
}

class _EmptyArchive extends StatelessWidget {
  const _EmptyArchive();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('archive_empty'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(32, 0, 32, bottomSafeInset(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.collections_bookmark_outlined, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('아직 저장한 영화가 없어요', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '뽑은 영화가 이미 본 영화라면 카드의 "이미 본 영화"를 눌러 내 별점과 함께 저장해 보세요.',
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
