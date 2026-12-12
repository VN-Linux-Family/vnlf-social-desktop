import 'package:flutter_test/flutter_test.dart';
import 'package:vnlfsocialapp/src/domain/models.dart';
import 'package:vnlfsocialapp/src/features/auth/presentation/auth_error_message.dart';

void main() {
  group('authErrorMessage', () {
    test('keeps the website copy for the codes it had', () {
      expect(
        authErrorMessage(
          const HttpFailure(
            401,
            code: 'INVALID_CREDENTIALS',
            message: 'Câu máy chủ tổng hợp',
          ),
        ),
        'Email/username hoặc mật khẩu không đúng.',
      );
      expect(
        authErrorMessage(const HttpFailure(403, code: 'ACCOUNT_RESTRICTED')),
        isNot(contains('mã 403')),
      );
      expect(
        authErrorMessage(const HttpFailure(429)),
        'Bạn thao tác hơi nhanh. Thử lại sau ít giây.',
      );
      expect(
        authErrorMessage(const TransportFailure()),
        'Chưa kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
      );
    });

    test('words the VNLF ID sign-in codes', () {
      expect(
        authErrorMessage(
          const HttpFailure(403, code: 'VNLF_EMAIL_UNCONFIRMED'),
        ),
        'Tài khoản VNLF này cần xác nhận email trước. Mở '
        'id.vietnamlinuxfamily.net, đăng nhập rồi bấm link xác nhận trong '
        'email.',
      );
      expect(
        authErrorMessage(const HttpFailure(403, code: 'VNLF_ID_CONFLICT')),
        startsWith('Tài khoản VNLF này chưa nối được'),
      );
      expect(
        authErrorMessage(const HttpFailure(503, code: 'VNLF_ID_UNAVAILABLE')),
        'Chưa kết nối được VNLF ID. Thử lại sau ít phút.',
      );
    });

    test('says where accounts and passwords moved', () {
      expect(
        authErrorMessage(const HttpFailure(410, code: 'REGISTER_MOVED')),
        'Tài khoản VNLF giờ tạo ở https://id.vietnamlinuxfamily.net/register. '
        'Tạo xong quay lại đây đăng nhập.',
      );
      expect(
        authErrorMessage(const HttpFailure(410, code: 'PASSWORD_RESET_MOVED')),
        'Mật khẩu VNLF giờ đặt lại ở https://id.vietnamlinuxfamily.net/forgot.',
      );
      expect(
        authErrorMessage(const HttpFailure(410, code: 'PASSWORD_CHANGE_MOVED')),
        'Mật khẩu VNLF giờ đổi ở https://id.vietnamlinuxfamily.net/account.',
      );
      expect(
        authErrorMessage(const HttpFailure(410, code: 'EMAIL_CHANGE_MOVED')),
        startsWith(
          'Email giờ đổi ở https://id.vietnamlinuxfamily.net/account.',
        ),
      );
    });

    test('a rate limit uses the server sentence when there is one', () {
      expect(
        authErrorMessage(
          const HttpFailure(
            429,
            code: 'RATE_LIMITED',
            message: 'Bạn nhập sai mật khẩu nhiều lần quá. Đợi vài phút.',
          ),
        ),
        'Bạn nhập sai mật khẩu nhiều lần quá. Đợi vài phút.',
      );
      expect(
        authErrorMessage(const HttpFailure(429, code: 'RATE_LIMITED')),
        'Bạn thao tác hơi nhanh. Thử lại sau ít giây.',
      );
    });

    test('an unknown code shows the server message, else the status', () {
      expect(
        authErrorMessage(
          const HttpFailure(
            410,
            code: 'SOMETHING_NEW',
            message: 'Câu máy chủ tổng hợp cho mã mới.',
          ),
        ),
        'Câu máy chủ tổng hợp cho mã mới.',
      );
      expect(
        authErrorMessage(const HttpFailure(418, code: 'SOMETHING_NEW')),
        'Có lỗi xảy ra (mã 418). Thử lại sau ít phút.',
      );
    });
  });
}
