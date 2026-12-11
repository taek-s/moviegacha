import '../../../domain/watch/watch_link_resolver.dart';
import 'external_url_opener.dart';

/// 시청 링크도 국내 평점 링크와 같은 순서(Custom Tab → 외부 브라우저 → 기본)로 엽니다.
WatchLinkOpener externalWatchOpener() {
  return const WatchLinkOpener(launch: openExternalUrl);
}
