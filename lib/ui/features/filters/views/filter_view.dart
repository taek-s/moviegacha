import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/person.dart';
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
                const SizedBox(height: 24),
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
