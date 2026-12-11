import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moviegacha/core/network/json_http.dart';
import 'package:moviegacha/core/network/proxy_endpoint.dart';
import 'package:moviegacha/data/services/proxy_translation_service.dart';
import 'package:moviegacha/domain/translation/translation_service.dart';

ProxyTranslationService _service(MockClientHandler handler) {
  return ProxyTranslationService(
    http: JsonHttp(MockClient(handler)),
    endpoint: ProxyEndpoint('https://proxy.test'),
  );
}

http.Response _json(int status, Map<String, dynamic> body) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: const <String, String>{'content-type': 'application/json; charset=utf-8'},
  );
}

Future<TranslationFailure> _failureOf(Future<String> call) async {
  try {
    await call;
  } on TranslationException catch (error) {
    return error.failure;
  }
  fail('expected a TranslationException');
}

void main() {
  test('posts the text with the app header and no keys, and returns the Korean text', () async {
    late http.Request seen;
    final service = _service((http.Request request) async {
      seen = request;
      return _json(200, <String, dynamic>{'text': ' 안녕하세요 ', 'cached': false});
    });
    expect(await service.translate('Hello'), '안녕하세요');
    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://proxy.test/translate');
    expect(seen.headers['X-App'], 'moviegacha');
    expect(seen.headers.containsKey('Authorization'), isFalse);
    expect(jsonDecode(seen.body), <String, dynamic>{'text': 'Hello', 'target': 'ko'});
  });

  test('a 503 with reason quota means the daily limit was used up', () async {
    final service = _service(
      (_) async =>
          _json(503, <String, dynamic>{'error': 'translate_unavailable', 'reason': 'quota'}),
    );
    expect(await _failureOf(service.translate('Hello')), TranslationFailure.quota);
  });

  test('other server errors and bad bodies are "unavailable"', () async {
    final failing = _service(
      (_) async =>
          _json(503, <String, dynamic>{'error': 'translate_unavailable', 'reason': 'error'}),
    );
    expect(await _failureOf(failing.translate('Hello')), TranslationFailure.unavailable);
    final limited = _service((_) async => _json(429, <String, dynamic>{'error': 'rate limited'}));
    expect(await _failureOf(limited.translate('Hello')), TranslationFailure.unavailable);
    final empty = _service((_) async => _json(200, <String, dynamic>{'text': ''}));
    expect(await _failureOf(empty.translate('Hello')), TranslationFailure.unavailable);
    final html = _service((_) async => http.Response('<html>', 502));
    expect(await _failureOf(html.translate('Hello')), TranslationFailure.unavailable);
  });

  test('a network error is reported as such', () async {
    final service = _service((_) async => throw http.ClientException('offline'));
    expect(await _failureOf(service.translate('Hello')), TranslationFailure.network);
  });
}
