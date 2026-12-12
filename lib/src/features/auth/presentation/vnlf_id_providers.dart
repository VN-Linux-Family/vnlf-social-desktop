import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers.dart';
import '../../shared/presentation/feature_samples.dart';
import '../data/auth_providers_repository.dart';
import '../domain/vnlf_id.dart';

final authProvidersRepositoryProvider = Provider<AuthProvidersRepository>(
  (ref) => offlineFeatures
      ? const FixtureAuthProvidersRepository()
      : LiveAuthProvidersRepository(ref.watch(apiClientProvider)),
);

/// Asked again each time the sign-in page opens, at most once a minute (the
/// client's GET cache). A failed answer leaves the page as it was before
/// VNLF ID: the server still says where to go if a form is sent.
final authProvidersProvider = FutureProvider.autoDispose<AuthProviders>(
  (ref) => ref.watch(authProvidersRepositoryProvider).fetch(),
);

/// Opens a VNLF ID page in the system browser; false when nothing opened.
typedef VnlfIdOpener = Future<bool> Function(Uri page);

final vnlfIdOpenerProvider = Provider<VnlfIdOpener>(
  (ref) => (page) async {
    try {
      return await launchUrl(page, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  },
);
