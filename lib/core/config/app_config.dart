/// 빌드 시점에 `--dart-define`으로 주입하는 설정.
///
/// 키는 소스에 넣지 않습니다. 토큰이 없으면 데모 카탈로그로 동작합니다.
class AppConfig {
  const AppConfig({
    required this.tmdbAccessToken,
    required this.omdbApiKey,
    required this.forceDemo,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      tmdbAccessToken: String.fromEnvironment('TMDB_ACCESS_TOKEN'),
      omdbApiKey: String.fromEnvironment('OMDB_API_KEY'),
      forceDemo: bool.fromEnvironment('DEMO_MODE'),
    );
  }

  /// TMDB v4 Read Access Token. v3 API에 `Authorization: Bearer`로 전달합니다.
  final String tmdbAccessToken;

  /// OMDb API 키.
  final String omdbApiKey;

  /// true면 키가 있어도 데모 데이터를 사용합니다.
  final bool forceDemo;

  bool get demoMode => forceDemo || tmdbAccessToken.trim().isEmpty;

  bool get hasOmdbKey => omdbApiKey.trim().isNotEmpty;
}
