/// The one error type that ever reaches the UI. Repositories translate
/// whatever Dio throws into this, so screens only ever handle one shape
/// of failure instead of every possible DioException variant.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
