import '../../../core/api_client.dart';
import '../../../data/field_reader.dart';
import '../domain/vnlf_id.dart';

final class LiveAuthProvidersRepository implements AuthProvidersRepository {
  LiveAuthProvidersRepository(this._client);
  final ApiClient _client;

  /// A GET: the client keeps the answer for a minute and retries 429/503
  /// with backoff. A field the server leaves out reads as off.
  @override
  Future<AuthProviders> fetch() => _client.get<AuthProviders>(
    '/api/v1/auth/providers',
    decode: (json) => AuthProviders(
      google: boolValue(json['google'], 'google'),
      discord: boolValue(json['discord'], 'discord'),
      vnlf: boolValue(json['vnlf'], 'vnlf'),
    ),
  );
}

/// Offline fixtures: the server as it was before VNLF ID.
final class FixtureAuthProvidersRepository implements AuthProvidersRepository {
  const FixtureAuthProvidersRepository([
    this.providers = const AuthProviders(),
  ]);
  final AuthProviders providers;

  @override
  Future<AuthProviders> fetch() async => providers;
}
