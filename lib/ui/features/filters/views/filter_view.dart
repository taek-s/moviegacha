import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/person.dart';
import '../../../../domain/models/watch_provider.dart';
import '../../../app_providers.dart';
import '../../../core/catalog/filter_options.dart';
import '../view_models/filter_view_model.dart';
import 'person_search_field.dart';

class FilterView extends ConsumerWidget {
  const FilterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(filterViewModelProvider);
    final genres = ref.watch(genreListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('필터')),
      body: AppFrame(
        child: filters.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stack) => Center(child: Text(messageOf(error))),
          data: (MovieFilters value) {
            return ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                24 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              children: <Widget>[
                _ProviderSection(selected: value.providerIds),
                const SizedBox(height: 20),
                Text('장르', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                genres.when(
                  data: (items) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final genre in items)
                        FilterChip(
                          key: Key('genre_${genre.id}'),
                          label: Text(genre.name),
                          selected: value.genreIds.contains(genre.id),
                          onSelected: (bool selected) {
                            ref.read(filterViewModelProvider.notifier).toggleGenre(genre.id);
                          },
                        ),
                    ],
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (Object error, StackTrace stack) => Text(messageOf(error)),
                ),
                const SizedBox(height: 8),
                Text(
                  '여러 장르를 고르면 그 중 하나라도 포함된 영화를 뽑습니다.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                _CodeDropdown(
                  label: '제작 국가',
                  value: _known(originCountries, value.originCountry),
                  options: originCountries,
                  onChanged: (String? code) {
                    ref.read(filterViewModelProvider.notifier).setOriginCountry(code);
                  },
                ),
                const SizedBox(height: 16),
                _CodeDropdown(
                  label: '원어',
                  value: _known(originalLanguages, value.originalLanguage),
                  options: originalLanguages,
                  onChanged: (String? code) {
                    ref.read(filterViewModelProvider.notifier).setOriginalLanguage(code);
                  },
                ),
                const SizedBox(height: 20),
                PersonSearchField(
                  role: PersonRole.director,
                  selected: value.director,
                  label: '감독',
                  hint: '이름으로 찾기',
                  onSelected: (SelectedPerson person) {
                    ref.read(filterViewModelProvider.notifier).setDirector(person);
                  },
                  onClear: () {
                    ref.read(filterViewModelProvider.notifier).setDirector(null);
                  },
                ),
                Text(
                  '고른 사람이 크루로 참여한 영화를 뽑습니다. TMDB는 감독만 따로 걸러 주지 않습니다.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                PersonSearchField(
                  role: PersonRole.cast,
                  selected: value.cast,
                  label: '출연',
                  hint: '배우 이름으로 찾기',
                  onSelected: (SelectedPerson person) {
                    ref.read(filterViewModelProvider.notifier).setCast(person);
                  },
                  onClear: () {
                    ref.read(filterViewModelProvider.notifier).setCast(null);
                  },
                ),
                const SizedBox(height: 20),
                Text('개봉 연도', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _YearDropdown(
                        label: '부터',
                        value: _yearOrNull(value.yearFrom),
                        onChanged: (int? year) {
                          ref.read(filterViewModelProvider.notifier).setYearFrom(year);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _YearDropdown(
                        label: '까지',
                        value: _yearOrNull(value.yearTo),
                        onChanged: (int? year) {
                          ref.read(filterViewModelProvider.notifier).setYearTo(year);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  '러닝타임  ${runtimeFilterLabel(value.runtimeMin, value.runtimeMax)}',
                  key: const Key('runtime_label'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                RangeSlider(
                  key: const Key('runtime_slider'),
                  values: RangeValues(
                    (value.runtimeMin ?? 0).clamp(0, MovieFilters.runtimeSliderMax).toDouble(),
                    (value.runtimeMax ?? MovieFilters.runtimeSliderMax)
                        .clamp(0, MovieFilters.runtimeSliderMax)
                        .toDouble(),
                  ),
                  min: 0,
                  max: MovieFilters.runtimeSliderMax.toDouble(),
                  divisions: MovieFilters.runtimeSliderMax ~/ 10,
                  labels: RangeLabels(
                    value.runtimeMin == null ? '제한 없음' : '${value.runtimeMin}분',
                    value.runtimeMax == null ? '제한 없음' : '${value.runtimeMax}분',
                  ),
                  onChanged: (RangeValues next) {
                    final min = next.start.round();
                    final max = next.end.round();
                    ref
                        .read(filterViewModelProvider.notifier)
                        .setRuntime(
                          min: min <= 0 ? null : min,
                          max: max >= MovieFilters.runtimeSliderMax ? null : max,
                        );
                  },
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final preset in runtimePresets)
                      ChoiceChip(
                        key: Key('runtime_preset_${preset.min ?? 0}_${preset.max ?? 0}'),
                        label: Text(preset.label),
                        selected: value.runtimeMin == preset.min && value.runtimeMax == preset.max,
                        onSelected: (bool selected) {
                          ref
                              .read(filterViewModelProvider.notifier)
                              .setRuntime(min: preset.min, max: preset.max);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'TMDB에 러닝타임이 없는 영화는 러닝타임을 정하면 빠집니다.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  value.minRating == null
                      ? '최소 평점  제한 없음'
                      : '최소 평점  ${value.minRating!.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Slider(
                  value: (value.minRating ?? 0).clamp(0, 10).toDouble(),
                  min: 0,
                  max: 10,
                  divisions: 20,
                  label: value.minRating == null ? '제한 없음' : value.minRating!.toStringAsFixed(1),
                  onChanged: (double next) {
                    ref.read(filterViewModelProvider.notifier).setMinRating(next);
                  },
                ),
                const SizedBox(height: 8),
                Text('최소 투표 수', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final count in const <int?>[null, 50, 100, 500, 1000])
                      ChoiceChip(
                        label: Text(count == null ? '제한 없음' : '$count+'),
                        selected: value.minVoteCount == count,
                        onSelected: (bool selected) {
                          ref
                              .read(filterViewModelProvider.notifier)
                              .setMinVoteCount(
                                selected ? count : null,
                              );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  key: const Key('exclude_watched_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('본 영화 제외'),
                  subtitle: const Text('내 아카이브에 저장한 영화는 뽑지 않습니다.'),
                  value: value.excludeWatched,
                  onChanged: (bool next) {
                    ref.read(filterViewModelProvider.notifier).setExcludeWatched(next);
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.read(filterViewModelProvider.notifier).reset(),
                  child: const Text('필터 초기화'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String? _known(List<LabeledCode> options, String? code) {
    if (code == null) {
      return null;
    }
    for (final option in options) {
      if (option.code == code) {
        return code;
      }
    }
    return null;
  }

  int? _yearOrNull(int? year) {
    if (year == null) {
      return null;
    }
    if (year < minSelectableYear || year > maxSelectableYear()) {
      return null;
    }
    return year;
  }
}

class _CodeDropdown extends StatelessWidget {
  const _CodeDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<LabeledCode> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          value: value,
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(value: null, child: Text('전체')),
            for (final option in options)
              DropdownMenuItem<String?>(value: option.code, child: Text(option.label)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _YearDropdown extends StatelessWidget {
  const _YearDropdown({required this.label, required this.value, required this.onChanged});

  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final maxYear = maxSelectableYear();
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          isExpanded: true,
          value: value,
          items: <DropdownMenuItem<int?>>[
            const DropdownMenuItem<int?>(value: null, child: Text('전체')),
            for (var year = maxYear; year >= minSelectableYear; year--)
              DropdownMenuItem<int?>(value: year, child: Text('$year')),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// "내 OTT" 다중 선택. 주요 국내 OTT를 먼저, 나머지는 접어서 보여 줍니다.
class _ProviderSection extends ConsumerWidget {
  const _ProviderSection({required this.selected});

  final List<int> selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final providers = ref.watch(watchProviderListProvider);
    return Column(
      key: const Key('provider_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text('내 OTT', style: theme.textTheme.titleSmall)),
            if (selected.isNotEmpty)
              TextButton(
                key: const Key('provider_clear'),
                onPressed: () => ref.read(filterViewModelProvider.notifier).clearProviders(),
                child: const Text('선택 해제'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          selected.isEmpty
              ? '구독 중인 서비스를 고르면 그 서비스에서 구독으로 볼 수 있는 영화만 뽑습니다.'
              : '고른 서비스 중 한 곳이라도 구독으로 볼 수 있는 영화만 뽑습니다. (${selected.length}개 선택)',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        providers.when(
          loading: () => const LinearProgressIndicator(),
          error: (Object error, StackTrace stack) => Row(
            children: <Widget>[
              Expanded(child: Text('OTT 목록을 불러오지 못했습니다. ${messageOf(error)}')),
              TextButton(
                onPressed: () => ref.invalidate(watchProviderListProvider),
                child: const Text('다시 시도'),
              ),
            ],
          ),
          data: (List<StreamingProvider> items) {
            final split = splitKrProviders(items);
            final hiddenSelected = split.others
                .where((StreamingProvider p) => selected.contains(p.id))
                .length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final provider in split.main) _chip(ref, provider),
                  ],
                ),
                if (split.others.isNotEmpty)
                  Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const Key('provider_more'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: Text(
                        hiddenSelected > 0
                            ? '다른 서비스 ${split.others.length}개 ($hiddenSelected개 선택)'
                            : '다른 서비스 ${split.others.length}개',
                        style: theme.textTheme.bodyMedium,
                      ),
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final provider in split.others) _chip(ref, provider),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _chip(WidgetRef ref, StreamingProvider provider) {
    final logo = provider.logoUrl;
    return FilterChip(
      key: Key('provider_${provider.id}'),
      avatar: logo == null
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                logo,
                width: 24,
                height: 24,
                fit: BoxFit.cover,
                errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                    const Icon(Icons.live_tv, size: 18),
              ),
            ),
      label: Text(providerLabel(provider)),
      selected: selected.contains(provider.id),
      showCheckmark: logo == null,
      onSelected: (bool _) =>
          ref.read(filterViewModelProvider.notifier).toggleProvider(provider.id),
    );
  }
}
