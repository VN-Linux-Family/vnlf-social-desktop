/// VNLF ID (`https://id.vietnamlinuxfamily.net`), the shared VNLF account
/// (website docs 96). Once the server turns it on, new accounts, forgotten
/// passwords, password and email changes happen on its pages; signing in
/// with a password still goes through `POST /api/v1/auth/login`.
const vnlfIdOrigin = 'https://id.vietnamlinuxfamily.net';

/// Shown in copy where a full address would be noise.
const vnlfIdHost = 'id.vietnamlinuxfamily.net';

/// The VNLF ID pages the website links to (`vnlfIdPage` in its
/// `lib/vnlf-id.ts`).
enum VnlfIdPage { register, forgot, account }

Uri vnlfIdUri(VnlfIdPage page) => Uri.parse('$vnlfIdOrigin/${page.name}');

/// Which ways to sign in the server has on (`GET /api/v1/auth/providers`).
/// The app reads only [vnlf]; Google and Discord finish on the website.
final class AuthProviders {
  const AuthProviders({
    this.google = false,
    this.discord = false,
    this.vnlf = false,
  });

  final bool google;
  final bool discord;

  /// VNLF ID handles new accounts and passwords.
  final bool vnlf;
}

abstract interface class AuthProvidersRepository {
  Future<AuthProviders> fetch();
}
