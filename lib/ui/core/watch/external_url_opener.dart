import 'package:url_launcher/url_launcher.dart';

/// 설치된 앱이나 브라우저로 주소를 엽니다. 열지 못하면 false.
Future<bool> openExternalUrl(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}
