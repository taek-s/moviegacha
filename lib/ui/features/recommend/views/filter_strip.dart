import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/genre.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/watch_provider.dart';
import '../../../core/catalog/filter_options.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';

/// 홈 화면 맨 위의 한 줄짜리 필터 요약.
///
/// 맨 앞 "필터 N" 칩을 누르면 필터 화면이 열리고, 뒤에는 고른 조건이 작은 칩으로 가로 스크롤됩니다.
/// 오른쪽 화살표를 누르면 모든 칩을 줄바꿈해서 펼쳐 보여 주고, 기본은 접힌 한 줄입니다.
/// 조건이 없으면 은은한 칩 하나만 보입니다.
class FilterStrip extends StatefulWidget {
  const FilterStrip({
    super.key,
    required this.filters,
    required this.genres,
    required this.providers,
    required this.onOpenFilters,
  });

  final MovieFilters filters;
  final List<Genre> genres;
  final List<StreamingProvider> providers;
  final VoidCallback onOpenFilters;

  @override
  State<FilterStrip> createState() => _FilterStripState();
}

class _FilterStripState extends State<FilterStrip> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final filters = widget.filters.normalized();
    final theme = Theme.of(context);
    if (!filters.hasAny) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ActionChip(
          key: const Key('filter_summary_chip'),
          avatar: Icon(Icons.tune, size: 16, color: theme.colorScheme.onSurfaceVariant),
          label: const Text('전체 영화에서 뽑기'),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onPressed: widget.onOpenFilters,
        ),
      );
    }
    final labels = _labels(filters);
    final chips = <Widget>[
      for (final label in labels) _smallChip(label.text, key: label.key),
    ];
    final lead = ActionChip(
      key: const Key('filter_summary_chip'),
      avatar: Icon(Icons.tune, size: 16, color: theme.colorScheme.onPrimaryContainer),
      label: Text(
        '필터 ${activeFilterCount(filters)}',
        style: AppText.filterChipLabel.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
      backgroundColor: theme.colorScheme.primaryContainer,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: widget.onOpenFilters,
    );
    final toggle = IconButton(
      key: const Key('filter_expand_button'),
      tooltip: _expanded ? '필터 접기' : '필터 모두 보기',
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      padding: EdgeInsets.zero,
      onPressed: () => setState(() => _expanded = !_expanded),
      icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: AppSpacing.x12,
          child: Row(
            children: <Widget>[
              lead,
              const SizedBox(width: 6),
              Expanded(
                child: _expanded
                    ? const SizedBox.shrink()
                    : ListView.separated(
                        key: const Key('filter_strip_list'),
                        scrollDirection: Axis.horizontal,
                        itemCount: chips.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: 6),
                        itemBuilder: (BuildContext context, int index) =>
                            Center(child: chips[index]),
                      ),
              ),
              if (_expanded) const Spacer(),
              toggle,
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topLeft,
          child: _expanded
              ? Padding(
                  key: const Key('filter_strip_expanded'),
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Wrap(spacing: 6, runSpacing: 6, children: chips),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  /// 고른 조건 하나. 선택된 필터 칩(알약, ✓)이고, 누르면 필터 화면이 열립니다.
  Widget _smallChip(String text, {Key? key}) {
    return FilterChip(
      key: key,
      label: Text(text),
      selected: true,
      onSelected: (_) => widget.onOpenFilters(),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  List<({String text, Key? key})> _labels(MovieFilters f) {
    return <({String text, Key? key})>[
      for (final id in f.genreIds) (text: _genreName(id), key: null),
      if (f.originCountry != null) (text: labelFor(originCountries, f.originCountry), key: null),
      if (f.originalLanguage != null)
        (text: labelFor(originalLanguages, f.originalLanguage), key: null),
      if (f.director != null) (text: '감독 ${f.director!.name}', key: null),
      if (f.cast != null) (text: '출연 ${f.cast!.name}', key: null),
      if (f.yearFrom != null || f.yearTo != null) (text: _yearLabel(f), key: null),
      if (f.minRating != null) (text: '평점 ${f.minRating!.toStringAsFixed(1)}+', key: null),
      if (f.minVoteCount != null) (text: '투표 ${f.minVoteCount!}+', key: null),
      if (f.providerIds.isNotEmpty)
        (text: _providerLabel(f.providerIds), key: const Key('summary_providers')),
      if (f.runtimeMin != null || f.runtimeMax != null)
        (text: '러닝타임 ${runtimeFilterLabel(f.runtimeMin, f.runtimeMax)}', key: null),
    ];
  }

  String _providerLabel(List<int> ids) {
    final names = <String>[
      for (final id in ids)
        for (final provider in widget.providers)
          if (provider.id == id) providerLabel(provider),
    ];
    if (names.length == ids.length && names.length <= 2) {
      return names.join(', ');
    }
    return '내 OTT ${ids.length}개';
  }

  String _genreName(int id) {
    for (final genre in widget.genres) {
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

/// 켜져 있는 필터 종류의 수. 장르는 몇 개를 골라도 1, 나머지는 항목마다 1.
int activeFilterCount(MovieFilters filters) {
  final f = filters.normalized();
  return <bool>[
    f.genreIds.isNotEmpty,
    f.originCountry != null,
    f.originalLanguage != null,
    f.director != null,
    f.cast != null,
    f.yearFrom != null || f.yearTo != null,
    f.minRating != null,
    f.minVoteCount != null,
    f.providerIds.isNotEmpty,
    f.runtimeMin != null || f.runtimeMax != null,
  ].where((bool on) => on).length;
}
