/// 무비가챠 API 프록시(Cloudflare Worker) 주소를 만듭니다.
///
/// Worker가 TMDB 토큰과 OMDb 키를 붙이므로 앱 요청에는 키가 없습니다.
class ProxyEndpoint {
  ProxyEndpoint(String baseUrl) : base = Uri.parse(_trimSlash(baseUrl.trim()));

  final Uri base;

  /// Worker가 확인하는 앱 식별 헤더. 인증이 아니라 단순 남용을 거르는 용도입니다.
  static const Map<String, String> headers = <String, String>{
    'Accept': 'application/json',
    'X-App': 'moviegacha',
  };

  Uri uri(String path, [Map<String, String> query = const <String, String>{}]) {
    return base.replace(
      path: '${base.path}$path',
      queryParameters: query.isEmpty ? null : query,
    );
  }

  static String _trimSlash(String value) {
    var result = value;
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
