/// 빌드 시점에 `--dart-define`으로 주입하는 설정.
///
/// 앱에는 API 키가 없습니다. TMDB와 OMDb는 Cloudflare Workers 프록시(`worker/`)를 거쳐
/// 호출하고, 키는 Worker 비밀 값에만 있습니다.
class AppConfig {
  const AppConfig({required this.apiBaseUrl, required this.forceDemo});

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      apiBaseUrl: String.fromEnvironment('API_BASE_URL', defaultValue: defaultApiBaseUrl),
      forceDemo: bool.fromEnvironment('DEMO_MODE'),
    );
  }

  /// 배포된 무비가챠 프록시 주소.
  static const String defaultApiBaseUrl = 'https://moviegacha-api.moviegacha.workers.dev';

  /// 프록시 기본 주소. 끝의 `/`는 없어도 되고 있어도 됩니다.
  final String apiBaseUrl;

  /// true면 데모 데이터를 사용합니다.
  final bool forceDemo;

  /// `DEMO_MODE=true`이거나 `API_BASE_URL`을 비워 빌드하면 데모 카탈로그로 동작합니다.
  bool get demoMode => forceDemo || apiBaseUrl.trim().isEmpty;
}
