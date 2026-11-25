import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/services/api_connection_policy.dart';

void main() {
  group('ApiConnectionPolicy', () {
    test('recognizes TLS handshake termination as a connection failure', () {
      expect(
        ApiConnectionPolicy.isConnectionFailure(
          Exception(
              'HandshakeException: Connection terminated during handshake'),
        ),
        isTrue,
      );
    });

    test('recognizes timeouts and socket errors as connection failures', () {
      expect(
        ApiConnectionPolicy.isConnectionFailure(
          Exception('TimeoutException: request timed out'),
        ),
        isTrue,
      );
      expect(
        ApiConnectionPolicy.isConnectionFailure(
          Exception('SocketException: Connection reset by peer'),
        ),
        isTrue,
      );
    });

    test(
        'does not classify ordinary API validation messages as connection errors',
        () {
      expect(
        ApiConnectionPolicy.isConnectionFailure(
          Exception('Nomor telepon tidak valid'),
        ),
        isFalse,
      );
    });

    test('retries a failed GET once', () {
      final handshake = Exception('Connection terminated during handshake');

      expect(
        ApiConnectionPolicy.shouldRetry(
          handshake,
          method: 'GET',
          attempt: 0,
        ),
        isTrue,
      );
      expect(
        ApiConnectionPolicy.shouldRetry(
          handshake,
          method: 'GET',
          attempt: 1,
        ),
        isFalse,
      );
    });

    test('does not automatically retry a mutating request', () {
      final handshake = Exception('Connection terminated during handshake');

      expect(
        ApiConnectionPolicy.shouldRetry(
          handshake,
          method: 'POST',
          attempt: 0,
        ),
        isFalse,
      );
      expect(
        ApiConnectionPolicy.shouldRetry(
          handshake,
          method: 'PUT',
          attempt: 0,
        ),
        isFalse,
      );
    });
  });
}
