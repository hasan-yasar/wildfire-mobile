import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/api/api_client.dart';
import 'package:wildfire/features/auth/auth_api.dart';

void main() {
  group('problemDetail', () {
    test('reads "detail" from a Problem Details map (backend 10.4 format)', () {
      expect(problemDetail({'title': 'Unauthorized', 'status': 401, 'detail': 'Invalid username or password'}),
          'Invalid username or password');
    });

    test('parses a Problem Details body that arrived as text', () {
      expect(problemDetail('{"status":429,"detail":"Too many failed attempts, try again in 2 minutes"}'),
          'Too many failed attempts, try again in 2 minutes');
    });

    test('returns null for bodies without a detail', () {
      expect(problemDetail(null), isNull);
      expect(problemDetail('<html>Bad Gateway</html>'), isNull);
      expect(problemDetail({'error': 'x'}), isNull);
    });
  });

  test('TokenPair.toString hides the tokens', () {
    final pair = TokenPair.fromJson({
      'accessToken': 'eyJhbGciOi.secret.part',
      'tokenType': 'Bearer',
      'expiresIn': 900,
      'refreshToken': 'refresh-secret-value',
    });
    expect(pair.expiresIn, 900);
    expect(pair.toString(), isNot(contains('secret')));
  });
}
