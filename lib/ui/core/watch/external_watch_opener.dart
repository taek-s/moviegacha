import 'package:url_launcher/url_launcher.dart';

import '../../../domain/watch/watch_link_resolver.dart';

/// 설치된 앱이 유니버설 링크를 받을 수 있게 외부 앱으로 엽니다.
WatchLinkOpener externalWatchOpener() {
  return WatchLinkOpener(
    launch: (Uri uri) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    },
  );
}
