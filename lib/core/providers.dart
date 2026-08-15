import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api/dio_client.dart';
import 'storage/token_storage.dart';

// These are the app's only "wiring" providers — they construct the
// low-level clients everything else depends on. Feature providers are
// built on top of `dioProvider`, never on `Dio()` directly.

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage(ref.watch(secureStorageProvider));
});

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(ref.watch(tokenStorageProvider));
});

final dioProvider = Provider((ref) => ref.watch(dioClientProvider).dio);
