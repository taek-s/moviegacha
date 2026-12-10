import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../error/app_exception.dart';

class JsonHttp {
  JsonHttp(this._client);

  final http.Client _client;

  Future<Map<String, dynamic>> get(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          '영화 정보를 불러오지 못했습니다. (${response.statusCode})',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('영화 정보 형식이 올바르지 않습니다.');
      }
      return decoded;
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on IOException {
      throw const NetworkException();
    } on FormatException {
      throw const ApiException('영화 정보 형식이 올바르지 않습니다.');
    }
  }
}
