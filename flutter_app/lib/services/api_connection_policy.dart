class ApiConnectionPolicy {
  const ApiConnectionPolicy._();

  static bool isConnectionFailure(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('handshake') ||
        message.contains('connection terminated') ||
        message.contains('connection reset') ||
        message.contains('connection closed') ||
        message.contains('connection aborted') ||
        message.contains('connection refused') ||
        message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable') ||
        message.contains('timed out') ||
        message.contains('timeoutexception') ||
        message.contains('clientexception');
  }

  static bool shouldRetry(
    Object error, {
    required String method,
    required int attempt,
  }) {
    return method.toUpperCase() == 'GET' &&
        attempt == 0 &&
        isConnectionFailure(error);
  }
}
