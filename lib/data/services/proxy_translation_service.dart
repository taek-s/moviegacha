import '../../core/error/app_exception.dart';
import '../../core/network/json_http.dart';
import '../../core/network/proxy_endpoint.dart';
import '../../domain/translation/translation_service.dart';

/// 프록시의 `POST /translate`(Workers AI)로 영어를 한국어로 번역합니다.
///
/// 200이면 번역문, 503이면 `reason`이 `quota`(하루 한도)인지 아닌지로 나눕니다.
/// 그 밖의 상태(429 분당 요청 제한 포함)는 번역 불가로 보고, 호출한 화면이 원문을 보여 줍니다.
class ProxyTranslationService implements TranslationService {
  ProxyTranslationService({required this._http, required this.endpoint});

  final JsonHttp _http;
  final ProxyEndpoint endpoint;

  @override
  Future<String> translate(String text) async {
    final JsonHttpResponse response;
    try {
      response = await _http.postJson(
        endpoint.uri('/translate'),
        <String, Object?>{'text': text, 'target': 'ko'},
        headers: ProxyEndpoint.headers,
      );
    } on NetworkException {
      throw const TranslationException(TranslationFailure.network);
    }
    final json = response.json;
    if (response.statusCode == 200 && json != null) {
      final translated = json['text'];
      if (translated is String && translated.trim().isNotEmpty) {
        return translated.trim();
      }
      throw const TranslationException(TranslationFailure.unavailable);
    }
    if (response.statusCode == 503 && json != null && json['reason'] == 'quota') {
      throw const TranslationException(TranslationFailure.quota);
    }
    throw const TranslationException(TranslationFailure.unavailable);
  }
}
