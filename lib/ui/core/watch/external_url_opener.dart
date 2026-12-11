import 'package:url_launcher/url_launcher.dart';

/// 웹 주소를 여는 순서. 모두 실패하면 false.
///
/// 1. [LaunchMode.inAppBrowserView] (Android Custom Tab / iOS SFSafariViewController):
///    Netflix·왓챠피디아·네이버처럼 자기 도메인을 App Link로 가져가는 앱이 깔려 있어도
///    주소를 그대로 브라우저 탭에서 열어 검색어가 사라지지 않습니다.
/// 2. [LaunchMode.externalApplication]: Custom Tab을 못 열면 기본 브라우저(또는 그 주소를 받는 앱).
/// 3. [LaunchMode.platformDefault]: 마지막 시도.
///
/// Android 11+ 패키지 가시성: AndroidManifest의 queries에 https VIEW와
/// android.support.customtabs.action.CustomTabsService를 선언해 두었습니다.
Future<bool> openExternalUrl(Uri uri) => openWebUrl(uri, launch: _launch);

Future<bool> _launch(Uri url, LaunchMode mode) => launchUrl(url, mode: mode);

/// [launch]는 테스트에서 바꿔 끼웁니다.
Future<bool> openWebUrl(
  Uri uri, {
  required Future<bool> Function(Uri url, LaunchMode mode) launch,
}) async {
  if (uri.scheme != 'https' && uri.scheme != 'http') {
    return false;
  }
  for (final mode in webLaunchOrder) {
    try {
      if (await launch(uri, mode)) {
        return true;
      }
    } on Object {
      // 다음 방법으로 넘어갑니다.
    }
  }
  return false;
}

const List<LaunchMode> webLaunchOrder = <LaunchMode>[
  LaunchMode.inAppBrowserView,
  LaunchMode.externalApplication,
  LaunchMode.platformDefault,
];
