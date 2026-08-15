import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../models/user.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return DioAuthRepository(ref.watch(dioProvider), ref.watch(tokenStorageProvider));
});

/// `null` user means signed out. `AuthGate` (Task 8) watches this to
/// decide whether to show the login screen or the storefront.
class AuthNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final tokenStorage = ref.watch(tokenStorageProvider);
    final hasToken = await tokenStorage.readAccessToken() != null;
    if (!hasToken) return null;

    try {
      return await ref.watch(authRepositoryProvider).currentUser();
    } catch (_) {
      // Saved token turned out to be invalid and un-refreshable.
      return null;
    }
  }

  Future<void> login({required String username, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).login(username: username, password: password),
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, User?>(AuthNotifier.new);
