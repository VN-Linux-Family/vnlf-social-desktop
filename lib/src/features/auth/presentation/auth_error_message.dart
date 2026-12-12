import '../../../domain/models.dart';
import '../../../i18n/vi.dart';
import '../domain/vnlf_id.dart';

/// Như website: câu báo lỗi của máy chủ theo mã lỗi; không có phản hồi thì
/// báo chưa kết nối được máy chủ. Mã ứng dụng chưa biết mà máy chủ có gửi
/// `message` thì hiện câu đó thay cho "Có lỗi xảy ra (mã N)".
String authErrorMessage(Object error) => switch (error) {
  HttpFailure(code: 'INVALID_CREDENTIALS') => vi.api.auth.emailHoacMatKhauKhong,
  HttpFailure(code: 'IDENTITY_TAKEN') => vi.api.auth.emailHoacUsernameDaDuoc,
  HttpFailure(code: 'ACCOUNT_PENDING_DELETION') =>
    vi.api.auth.taiKhoanDangChoXoa,
  HttpFailure(code: 'ACCOUNT_RESTRICTED') => vi.api.auth.taiKhoanHienKhongThe,
  // Đăng nhập qua VNLF ID (docs 96 của web).
  HttpFailure(code: 'VNLF_EMAIL_UNCONFIRMED') => format(
    vi.app.auth.vnlfCanXacNhanEmail,
    {'site': vnlfIdHost},
  ),
  HttpFailure(code: 'VNLF_ID_CONFLICT') => vi.app.auth.vnlfChuaNoiDuoc,
  HttpFailure(code: 'VNLF_ID_UNAVAILABLE') => vi.app.auth.vnlfIdChuaKetNoi,
  HttpFailure(code: 'REGISTER_MOVED') => _movedTo(
    vi.app.auth.dangKyOVnlfId,
    VnlfIdPage.register,
  ),
  HttpFailure(code: 'PASSWORD_RESET_MOVED') => _movedTo(
    vi.app.auth.datLaiMatKhauOVnlfId,
    VnlfIdPage.forgot,
  ),
  HttpFailure(code: 'PASSWORD_CHANGE_MOVED') => _movedTo(
    vi.app.auth.doiMatKhauOVnlfId,
    VnlfIdPage.account,
  ),
  HttpFailure(code: 'EMAIL_CHANGE_MOVED') => _movedTo(
    vi.app.auth.doiEmailOVnlfId,
    VnlfIdPage.account,
  ),
  RateLimited() => vi.api.rateLimit.banThaoTacQuaNhanh,
  // Cùng mã cho "thao tác hơi nhanh" và VNLF ID "sai mật khẩu nhiều lần quá":
  // câu của máy chủ nói đúng trường hợp nào.
  HttpFailure(code: 'RATE_LIMITED', :final String message) => message,
  HttpFailure(code: 'RATE_LIMITED') ||
  HttpFailure(statusCode: 429) => vi.api.rateLimit.banThaoTacQuaNhanh,
  HttpFailure(code: 'RATE_LIMIT_UNAVAILABLE') =>
    vi.api.rateLimit.dichVuTamThoiChua,
  HttpFailure(statusCode: 401) => vi.api.auth.emailHoacMatKhauKhong,
  HttpFailure(statusCode: 409) => vi.api.auth.emailHoacUsernameDaDuoc,
  HttpFailure(statusCode: 422) => vi.miscViews.kiemTraLaiThongTin,
  StorageFailure() => vi.app.chuaLuuDuocPhien,
  HttpFailure(:final String message) => message,
  HttpFailure(:final statusCode) => format(vi.common.yeuCauThatBai, {
    'status': statusCode,
  }),
  _ => vi.miscViews.chuaKetNoiDuocMayChu,
};

String _movedTo(String template, VnlfIdPage page) =>
    format(template, {'url': '${vnlfIdUri(page)}'});
