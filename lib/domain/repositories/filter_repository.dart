import '../models/movie_filters.dart';

abstract class FilterRepository {
  Future<MovieFilters> load();

  Future<void> save(MovieFilters filters);
}
