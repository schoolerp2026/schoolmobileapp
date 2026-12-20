/// Why a request failed, so the UI can pick the right message and action.
enum ApiErrorKind { offline, timeout, unauthorized, rejected, server }

/// An error that is safe to show to the user: [message] is already written for people.
class ApiException implements Exception {
  const ApiException(this.message, {required this.kind, this.statusCode});

  static const offlineMessage =
      'Unable to reach the server. Check your internet connection and try again.';
  static const timeoutMessage = 'The server took too long to respond. Please try again.';
  static const serverMessage = 'Something went wrong on our side. Please try again later.';
  static const sessionExpiredMessage = 'Your session has expired. Please sign in again.';

  final String message;
  final ApiErrorKind kind;
  final int? statusCode;

  @override
  String toString() => message;
}
