import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/ui/core/watch/external_url_opener.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  final uri = Uri.https('m.search.naver.com', '/search.naver', <String, String>{
    'query': '기생충 2019 영화',
  });

  test('tries a Custom Tab first so app links cannot swallow the search', () async {
    final modes = <LaunchMode>[];
    final ok = await openWebUrl(
      uri,
      launch: (Uri url, LaunchMode mode) async {
        modes.add(mode);
        return true;
      },
    );
    expect(ok, isTrue);
    expect(modes, <LaunchMode>[LaunchMode.inAppBrowserView]);
  });

  test('falls back to the external browser, then the platform default', () async {
    final modes = <LaunchMode>[];
    final ok = await openWebUrl(
      uri,
      launch: (Uri url, LaunchMode mode) async {
        modes.add(mode);
        if (mode == LaunchMode.inAppBrowserView) {
          throw StateError('no custom tabs');
        }
        return mode == LaunchMode.platformDefault;
      },
    );
    expect(ok, isTrue);
    expect(modes, webLaunchOrder);
  });

  test('keeps the Korean query percent-encoded and refuses non-web schemes', () async {
    expect(uri.toString(), contains('%EA%B8%B0%EC%83%9D%EC%B6%A9'));
    expect(uri.queryParameters['query'], '기생충 2019 영화');
    var called = false;
    final ok = await openWebUrl(
      Uri.parse('intent://x#Intent;end'),
      launch: (Uri url, LaunchMode mode) async => called = true,
    );
    expect(ok, isFalse);
    expect(called, isFalse);
  });
}
