import '../models/discover_page.dart';
import '../models/genre.dart';
import '../models/movie_detail.dart';
import '../models/person.dart';

abstract class MovieRepository {
  Future<List<Genre>> genres();

  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  });

  Future<MovieDetail> movieDetail(int id);

  Future<List<PersonHit>> searchPeople(String query);
}
