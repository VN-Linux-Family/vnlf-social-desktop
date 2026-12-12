import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vnlfsocialapp/src/app/providers.dart';
import 'package:vnlfsocialapp/src/core/api_client.dart';
import 'package:vnlfsocialapp/src/domain/models.dart';
import 'package:vnlfsocialapp/src/domain/repositories.dart';
import 'package:vnlfsocialapp/src/features/auth/data/auth_providers_repository.dart';
import 'package:vnlfsocialapp/src/features/auth/domain/password_reset.dart';
import 'package:vnlfsocialapp/src/features/auth/domain/vnlf_id.dart';
import 'package:vnlfsocialapp/src/features/auth/presentation/login_screen.dart';
import 'package:vnlfsocialapp/src/features/auth/presentation/vnlf_id_providers.dart';

void main() {
  group('LiveAuthProvidersRepository', () {
    ApiClient client(Map<String, Object?> body, List<ApiRequest> seen) =>
        ApiClient(
          hostKey: Object(),
          throttleInterval: Duration.zero,
          transport: (request) async {
            seen.add(request);
            return ApiResponse(statusCode: 200, body: jsonEncode(body));
          },
        );

    test('reads the VNLF ID switch with a GET', () async {
      final seen = <ApiRequest>[];
      final providers = await LiveAuthProvidersRepository(
        client({'google': true, 'discord': false, 'vnlf': true}, seen),
      ).fetch();
      expect(seen.single.method, 'GET');
      expect(seen.single.path, '/api/v1/auth/providers');
      expect(providers.google, isTrue);
      expect(providers.discord, isFalse);
      expect(providers.vnlf, isTrue);
    });

    test('a server without the switch reads as off', () async {
      final providers = await LiveAuthProvidersRepository(
        client({'google': true, 'discord': true}, []),
      ).fetch();
      expect(providers.vnlf, isFalse);
    });

    test('a malformed switch is a parse failure, not a guess', () async {
      await expectLater(
        LiveAuthProvidersRepository(client({'google': true, 'vnlf': 'yes'}, []))
            .fetch(),
        throwsA(isA<ParseFailure>()),
      );
    });
  });

  group('sign-in page with VNLF ID', () {
    testWidgets('registering opens the VNLF ID page instead of the form', (
      tester,
    ) async {
      final opened = <Uri>[];
      await _pumpLogin(
        tester,
        mode: AuthMode.register,
        providers: const _Providers(AuthProviders(vnlf: true)),
        opened: opened,
      );

      expect(find.byKey(const Key('reg-email-field')), findsNothing);
      expect(find.text('Tạo tài khoản'), findsNothing);
      expect(
        find.text(
          'Tài khoản VNLF giờ tạo ở id.vietnamlinuxfamily.net. Tạo xong quay '
          'lại đây đăng nhập.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Một tài khoản cho vietnamlinuxfamily.net, trang ứng dụng và App '
          'Center trên CaramOS.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Tạo tài khoản VNLF'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://id.vietnamlinuxfamily.net/register')]);
    });

    testWidgets(
      'a forgotten password opens VNLF ID; signing in keeps the form',
      (tester) async {
        final opened = <Uri>[];
        final resets = <String>[];
        await _pumpLogin(
          tester,
          providers: const _Providers(AuthProviders(vnlf: true)),
          opened: opened,
          resets: resets,
        );

        expect(find.byKey(const Key('login-id-field')), findsOneWidget);
        expect(find.byKey(const Key('login-password-field')), findsOneWidget);

        await tester.tap(find.text('Quên mật khẩu?'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('reg-email-field')), findsNothing);
        expect(
          find.text('Mật khẩu VNLF giờ đặt lại ở id.vietnamlinuxfamily.net.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Mở trang đặt lại mật khẩu'));
        await tester.pumpAndSettle();
        expect(opened, [Uri.parse('https://id.vietnamlinuxfamily.net/forgot')]);
        expect(resets, isEmpty);

        await tester.tap(find.text('Quay lại đăng nhập'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('login-id-field')), findsOneWidget);
      },
    );

    testWidgets('a browser that does not open leaves the address on screen', (
      tester,
    ) async {
      await _pumpLogin(
        tester,
        mode: AuthMode.register,
        providers: const _Providers(AuthProviders(vnlf: true)),
        opened: [],
        opens: false,
      );

      await tester.tap(find.text('Tạo tài khoản VNLF'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Không mở được trình duyệt. Bạn mở '
          'https://id.vietnamlinuxfamily.net/register bằng trình duyệt nhé.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('VNLF ID off keeps the forms', (tester) async {
      await _pumpLogin(
        tester,
        mode: AuthMode.register,
        providers: const _Providers(AuthProviders(google: true)),
        opened: [],
      );

      expect(find.byKey(const Key('reg-email-field')), findsOneWidget);
      expect(find.text('Tạo tài khoản VNLF'), findsNothing);
      expect(find.text('Đăng ký tự do · Chưa cần xác minh email'), findsOne);
    });

    testWidgets('an unanswered switch falls back to the forms', (tester) async {
      await _pumpLogin(
        tester,
        mode: AuthMode.register,
        providers: const _Providers(null),
        opened: [],
      );

      expect(find.byKey(const Key('reg-email-field')), findsOneWidget);
      expect(find.text('Tạo tài khoản VNLF'), findsNothing);
    });

    testWidgets('a 410 from the server switches to the VNLF ID button', (
      tester,
    ) async {
      final opened = <Uri>[];
      await _pumpLogin(
        tester,
        mode: AuthMode.register,
        providers: const _Providers(null),
        opened: opened,
        auth: const _FailingAuth(HttpFailure(410, code: 'REGISTER_MOVED')),
      );

      await tester.enterText(
        find.byKey(const Key('reg-username-field')),
        'thanhvien',
      );
      await tester.enterText(
        find.byKey(const Key('reg-email-field')),
        'ban@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('reg-password-field')),
        'matkhau-dai-du',
      );
      await tester.enterText(
        find.byKey(const Key('reg-confirm-field')),
        'matkhau-dai-du',
      );
      await tester.pump();
      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('https://id.vietnamlinuxfamily.net/register'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('reg-email-field')), findsNothing);
      await tester.tap(find.text('Tạo tài khoản VNLF'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://id.vietnamlinuxfamily.net/register')]);
    });

    testWidgets('an unconfirmed VNLF email offers the account page', (
      tester,
    ) async {
      final opened = <Uri>[];
      await _pumpLogin(
        tester,
        providers: const _Providers(AuthProviders(vnlf: true)),
        opened: opened,
        auth: const _FailingAuth(
          HttpFailure(403, code: 'VNLF_EMAIL_UNCONFIRMED'),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('login-id-field')),
        'thanhvien',
      );
      await tester.enterText(
        find.byKey(const Key('login-password-field')),
        'matkhau',
      );
      await tester.pump();
      await tester.tap(find.text('Vào VNLF Social'));
      await tester.pumpAndSettle();

      expect(find.textContaining('cần xác nhận email trước'), findsOneWidget);
      await tester.tap(find.text('Mở trang tài khoản VNLF'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://id.vietnamlinuxfamily.net/account')]);
    });
  });
}

Future<void> _pumpLogin(
  WidgetTester tester, {
  AuthMode mode = AuthMode.login,
  required AuthProvidersRepository providers,
  required List<Uri> opened,
  bool opens = true,
  List<String>? resets,
  AuthRepository auth = const _FailingAuth(HttpFailure(500)),
}) async {
  // Desktop width, so the whole form and its button fit on screen.
  tester.view
    ..physicalSize = const Size(1440, 1000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      authProvidersRepositoryProvider.overrideWithValue(providers),
      vnlfIdOpenerProvider.overrideWithValue((page) async {
        opened.add(page);
        return opens;
      }),
      passwordResetRepositoryProvider.overrideWithValue(
        _RecordingReset(resets ?? []),
      ),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Text('Home Page')),
      GoRoute(
        path: '/login',
        builder: (_, _) => LoginScreen(initialMode: mode),
      ),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The server's switch, or no answer at all when [value] is null.
class _Providers implements AuthProvidersRepository {
  const _Providers(this.value);
  final AuthProviders? value;

  @override
  Future<AuthProviders> fetch() async =>
      value ?? (throw const TransportFailure());
}

class _RecordingReset implements PasswordResetRepository {
  _RecordingReset(this.calls);
  final List<String> calls;

  @override
  Future<void> requestReset(String email) async => calls.add(email);
}

class _FailingAuth implements AuthRepository {
  const _FailingAuth(this.failure);
  final AppFailure failure;

  @override
  Future<Session?> currentSession() async => null;

  @override
  Future<Session> login(String login, String password) async => throw failure;

  @override
  Future<Session> register(
    String email,
    String username,
    String password,
  ) async => throw failure;

  @override
  Future<void> logout() async {}
}
