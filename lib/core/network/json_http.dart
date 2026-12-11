import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../error/app_exception.dart';

class JsonHttpResponse {
  const JsonHttpResponse({required this.statusCode, required this.json});

  final int statusCode;
  final Map<String, dynamic>? json;
}

class JsonHttp {
  JsonHttp(this._client);

  final http.Client _client;

  Future<Map<String, dynamic>> get(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    final result = await getWithStatus(uri, headers: headers);
    if (result.statusCode < 200 || result.statusCode >= 300 || result.json == null) {
      throw ApiException('영화 정보를 불러오지 못했습니다. (${result.statusCode})');
    }
    return result.json!;
  }

  /// JSON 본문을 POST합니다. 상태 코드와 JSON 본문(있으면)을 그대로 돌려줍니다.
  Future<JsonHttpResponse> postJson(
    Uri uri,
    Map<String, Object?> body, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 40),
  }) async {
    try {
      final response = await _client
          .post(
            uri,
            headers: <String, String>{
              ...?headers,
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
      Map<String, dynamic>? decoded;
      try {
        final value = jsonDecode(utf8.decode(response.bodyBytes));
        if (value is Map<String, dynamic>) {
          decoded = value;
        }
      } on FormatException {
        decoded = null;
      }
      return JsonHttpResponse(statusCode: response.statusCode, json: decoded);
    } on TimeoutException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on IOException {
      throw const NetworkException();
    }
  }

  /// 본문이 JSON이면 오류 상태 코드도 그대로 돌려줍니다. OMDb 한도 응답을 구분할 때 씁니다.
  Future<JsonHttpResponse> getWithStatus(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 20));
      Map<String, dynamic>? decoded;
      if (response.body.isNotEmpty) {
        try {
          final value = jsonDecode(response.body);
          if (value is Map<String, dynamic>) {
            decoded = value;
          }
        } on FormatException {
          decoded = null;
        }
      }
      if ((response.statusCode < 200 || response.statusCode >= 300) && decoded == null) {
        return JsonHttpResponse(statusCode: response.statusCode, json: null);
      }
      if (response.statusCode >= 200 && response.statusCode < 300 && decoded == null) {
        throw const ApiException('영화 정보 형식이 올바르지 않습니다.');
      }
      return JsonHttpResponse(statusCode: response.statusCode, json: decoded);
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on IOException {
      throw const NetworkException();
    }
  }
}
