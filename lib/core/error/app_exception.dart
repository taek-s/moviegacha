abstract class AppException implements Exception {
  const AppException(this.messageKo);

  final String messageKo;

  @override
  String toString() => messageKo;
}

class NetworkException extends AppException {
  const NetworkException([
    super.messageKo = '네트워크에 연결하지 못했습니다. 연결을 확인한 뒤 다시 시도해 주세요.',
  ]);
}

class ApiException extends AppException {
  const ApiException(super.messageKo);
}

String messageOf(Object error) {
  if (error is AppException) {
    return error.messageKo;
  }
  return '알 수 없는 문제가 생겼습니다. 다시 시도해 주세요.';
}
