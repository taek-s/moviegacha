class MovieSummary {
  const MovieSummary({
    required this.id,
    required this.title,
    required this.originalTitle,
    required this.voteAverage,
    required this.voteCount,
    this.posterPath,
    this.releaseDate,
    this.genreIds = const <int>[],
    this.adult = false,
  });

  final int id;
  final String title;
  final String originalTitle;
  final String? posterPath;
  final String? releaseDate;
  final double voteAverage;
  final int voteCount;
  final List<int> genreIds;
  final bool adult;
}

class DiscoverPage {
  const DiscoverPage({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
  });

  final int page;
  final int totalPages;
  final int totalResults;
  final List<MovieSummary> results;
}
