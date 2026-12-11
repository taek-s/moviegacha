import '../models/discover_page.dart';
import '../models/genre.dart';
import '../models/movie_detail.dart';
import '../models/person.dart';
import '../models/watch_provider.dart';

abstract class MovieRepository {
  Future<List<Genre>> genres();

  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  });

  Future<MovieDetail> movieDetail(int id);

  Future<List<PersonHit>> searchPeople(String query);

  /// 한국(KR)에서 영화를 제공하는 스트리밍 서비스 목록.
  Future<List<StreamingProvider>> watchProviders();
}
