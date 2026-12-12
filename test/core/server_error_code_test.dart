import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vnlfsocialapp/src/core/api_client.dart';

void main() {
  test(
    'version conflict preserves the server error code without retrying',
    () async {
      var calls = 0;
      final client = ApiClient(
        throttleInterval: Duration.zero,
        hostKey: Object(),
        transport: (_) async {
          calls++;
          return ApiResponse(
            statusCode: 409,
            body: '{"code":"ARTICLE_VERSION_CONFLICT","message":"synthetic detail"}',
          );
        },
      );
      await expectLater(
        client.request<void>('PATCH', '/api/v1/articles/synthetic'),
        throwsA(
          isA<HttpFailure>().having(
            (error) => error.code,
            'server code',
            'ARTICLE_VERSION_CONFLICT',
          ),
        ),
      );
      expect(calls, 1);
    },
  );
  test('the server message travels with the code, as one clean line', () async {
    final client = ApiClient(
      throttleInterval: Duration.zero,
      hostKey: Object(),
      transport: (_) async => ApiResponse(
        statusCode: 410,
        body: jsonEncode({
          'code': 'REGISTER_MOVED',
          'message': '  Câu tổng hợp\ncó xuống dòng.  ',
          'requestId': 'synthetic',
        }),
      ),
    );
    await expectLater(
      client.request<void>('POST', '/api/v1/auth/register', body: '{}'),
      throwsA(
        isA<HttpFailure>()
            .having((error) => error.code, 'code', 'REGISTER_MOVED')
            .having(
              (error) => error.message,
              'message',
              'Câu tổng hợp có xuống dòng.',
            ),
      ),
    );
    final long = ApiClient(
      throttleInterval: Duration.zero,
      hostKey: Object(),
      transport: (_) async => ApiResponse(
        statusCode: 400,
        body: jsonEncode({'code': 'SYNTHETIC', 'message': 'a' * 400}),
      ),
    );
    await expectLater(
      long.request<void>('POST', '/synthetic', body: '{}'),
      throwsA(
        isA<HttpFailure>().having(
          (error) => error.message?.length,
          'clipped length',
          301,
        ),
      ),
    );
  });
  test('a retryable 503 on a POST is reported once, not retried', () async {
    var calls = 0;
    final client = ApiClient(
      throttleInterval: Duration.zero,
      hostKey: Object(),
      retryDelay: (_) async {},
      transport: (_) async {
        calls++;
        return ApiResponse(
          statusCode: 503,
          body: jsonEncode({
            'code': 'VNLF_ID_UNAVAILABLE',
            'message': 'Chưa kết nối được VNLF ID.',
            'retryable': true,
          }),
        );
      },
    );
    await expectLater(
      client.request<void>('POST', '/api/v1/auth/login', body: '{}'),
      throwsA(
        isA<HttpFailure>().having(
          (error) => error.code,
          'code',
          'VNLF_ID_UNAVAILABLE',
        ),
      ),
    );
    expect(calls, 1);
  });
  test('HTML error page still becomes an HTTP failure', () async {
    final client = ApiClient(
      throttleInterval: Duration.zero,
      hostKey: Object(),
      transport: (_) async => ApiResponse(
        statusCode: 403,
        body: '<html>synthetic proxy failure</html>',
      ),
    );
    await expectLater(
      client.get<Object>('/synthetic'),
      throwsA(
        isA<HttpFailure>()
            .having((error) => error.statusCode, 'status', 403)
            .having((error) => error.code, 'code', isNull)
            .having((error) => error.message, 'message', isNull),
      ),
    );
  });
}
