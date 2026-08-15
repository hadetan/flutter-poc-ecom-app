import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/core/error/app_exception.dart';
import 'package:flutter_poc/core/providers.dart';
import 'package:flutter_poc/core/storage/token_storage.dart';
import 'package:flutter_poc/features/auth/data/auth_repository.dart';
import 'package:flutter_poc/features/auth/providers/auth_provider.dart';
import 'package:flutter_poc/models/user.dart';

class _FakeTokenStorage implements TokenStorage {
  String? access;
  String? refresh;

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  bool loginShouldFail = false;
  static const _user = User(
    id: 1,
    username: 'emilys',
    email: 'emily@x.com',
    firstName: 'Emily',
    lastName: 'Johnson',
    image: 'https://x/image.png',
  );

  @override
  Future<User> login({required String username, required String password}) async {
    if (loginShouldFail) throw const AppException('Invalid username or password.');
    return _user;
  }

  @override
  Future<User> currentUser() async => _user;

  @override
  Future<void> logout() async {}
}

void main() {
  test('build() returns null when no token is stored', () async {
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
    ]);
    addTearDown(container.dispose);

    final user = await container.read(authProvider.future);

    expect(user, isNull);
  });

  test('login() success stores the returned user', () async {
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.future);

    await container.read(authProvider.notifier).login(username: 'emilys', password: 'emilyspass');

    expect(container.read(authProvider).value?.username, 'emilys');
  });

  test('login() failure surfaces an error state', () async {
    final fakeRepo = _FakeAuthRepository()..loginShouldFail = true;
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
      authRepositoryProvider.overrideWithValue(fakeRepo),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.future);

    await container.read(authProvider.notifier).login(username: 'x', password: 'y');

    expect(container.read(authProvider).hasError, isTrue);
  });

  test('logout() clears the user', () async {
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    await container.read(authProvider.notifier).login(username: 'emilys', password: 'emilyspass');

    await container.read(authProvider.notifier).logout();

    expect(container.read(authProvider).value, isNull);
  });
}
