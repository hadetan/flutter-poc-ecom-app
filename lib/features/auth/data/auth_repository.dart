import 'package:dio/dio.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../../../models/auth_tokens.dart';
import '../../../models/user.dart';

abstract class AuthRepository {
  Future<User> login({required String username, required String password});

  /// Confirms the token saved from a previous session is still valid and
  /// returns the user it belongs to. Relies on DioClient's interceptor to
  /// transparently refresh an expired access token before this fails.
  Future<User> currentUser();

  Future<void> logout();
}

class DioAuthRepository implements AuthRepository {
  DioAuthRepository(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  @override
  Future<User> login({required String username, required String password}) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'username': username,
        'password': password,
      });
      final data = response.data as Map<String, dynamic>;
      final tokens = AuthTokens.fromJson(data);
      await _tokenStorage.saveTokens(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken);
      return User.fromJson(data);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<User> currentUser() async {
    try {
      final response = await _dio.get('/auth/me');
      return User.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AppException(_messageFor(e));
    }
  }

  @override
  Future<void> logout() => _tokenStorage.clear();

  String _messageFor(DioException e) {
    if (e.response?.statusCode == 400) return 'Invalid username or password.';
    return 'Could not reach the server. Please try again.';
  }
}
