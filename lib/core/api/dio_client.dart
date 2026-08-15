import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

const String apiBaseUrl = 'https://dummyjson.com';

/// Builds the single Dio instance the whole app shares. All the
/// cross-cutting auth behaviour — attaching the access token, refreshing
/// it on expiry — lives here in one interceptor instead of being
/// repeated in every repository.
class DioClient {
  DioClient(this._tokenStorage) {
    _dio = Dio(BaseOptions(baseUrl: apiBaseUrl));
    _dio.interceptors.add(InterceptorsWrapper(onRequest: _onRequest, onError: _onError));
  }

  final TokenStorage _tokenStorage;
  late final Dio _dio;

  // A separate instance with no interceptors, used only for the refresh
  // call itself — reusing `_dio` there would trigger this same
  // interceptor recursively.
  final Dio _refreshDio = Dio(BaseOptions(baseUrl: apiBaseUrl));

  Dio get dio => _dio;

  // Requests that must never carry a stale Authorization header.
  static const _publicPaths = ['/auth/login', '/auth/refresh'];

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_publicPaths.contains(options.path)) {
      final token = await _tokenStorage.readAccessToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  // Deduplicates concurrent refresh attempts: if several requests 401 at
  // once, only the first triggers a network call; the rest await it.
  Future<bool>? _refreshInFlight;

  Future<void> _onError(DioException error, ErrorInterceptorHandler handler) async {
    final isUnauthorized = error.response?.statusCode == 401;
    final alreadyRetried = error.requestOptions.extra['retried'] == true;

    if (!isUnauthorized || alreadyRetried) {
      handler.next(error);
      return;
    }

    _refreshInFlight ??= _refreshTokens();
    final refreshed = await _refreshInFlight!;
    _refreshInFlight = null;

    if (!refreshed) {
      handler.next(error);
      return;
    }

    try {
      final retryOptions = error.requestOptions;
      retryOptions.extra['retried'] = true;
      final token = await _tokenStorage.readAccessToken();
      retryOptions.headers['Authorization'] = 'Bearer $token';
      final response = await _dio.fetch(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<bool> _refreshTokens() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null) return false;

    try {
      final response = await _refreshDio.post('/auth/refresh', data: {'refreshToken': refreshToken});
      await _tokenStorage.saveTokens(
        accessToken: response.data['accessToken'] as String,
        refreshToken: response.data['refreshToken'] as String,
      );
      return true;
    } on DioException {
      await _tokenStorage.clear();
      return false;
    } catch (_) {
      await _tokenStorage.clear();
      return false;
    }
  }
}
