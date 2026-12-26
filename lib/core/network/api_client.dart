import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:school_erp_app/core/config/app_config.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/session.dart';

/// Thin wrapper over the Educript School ERP API (`schoolerpbackend`).
///
/// Success is `{ success: true, message, data }`; an error is
/// `{ success: false, error: { code, message } }` with a 4xx/5xx status.
/// [get] and [post] return the response's `data` field, or throw [ApiException].
class ApiClient {
  ApiClient({Dio? dio, String baseUrl = ''})
      : _dio = dio ?? _buildDio(),
        _baseUri = Uri.parse(_withSlash(baseUrl.isEmpty ? AppConfig.apiBaseUrl : baseUrl));

  final Dio _dio;
  final Uri _baseUri;

  /// Called once for a 401 on a signed-in request, so the app can sign the user out.
  VoidCallback? onUnauthorized;

  static const _timeout = Duration(seconds: 30);

  static String _withSlash(String url) => url.endsWith('/') ? url : '$url/';

  /// Every status code comes back as a response (not thrown), so [_send] can map it.
  static Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        connectTimeout: _timeout,
        sendTimeout: _timeout,
        receiveTimeout: _timeout,
        validateStatus: (_) => true,
      ),
    );
    if (kDebugMode) {
      dio.interceptors.add(
        PrettyDioLogger(
          filter: (options, args) => !options.path.contains('employee-attendance'),
          requestHeader: false, // keeps the bearer token out of the console
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          compact: true,
        ),
      );
    }
    return dio;
  }

  /// [path] is relative to the base URL, for example `auth/me`.
  Future<Object?> get(
    String path, {
    Map<String, String>? queryParameters,
    Session? session,
  }) =>
      _send('GET', path, queryParameters: queryParameters, session: session);

  Future<({Object? data, Map<String, Object?> meta})> getWithMeta(
    String path, {
    Map<String, String>? queryParameters,
    Session? session,
  }) =>
      _sendWithMeta('GET', path, queryParameters: queryParameters, session: session);

  Future<Object?> post(
    String path, {
    Map<String, Object?> body = const {},
    Session? session,
  }) =>
      _send('POST', path, body: body, session: session);

  Future<Object?> put(
    String path, {
    Map<String, Object?> body = const {},
    Session? session,
  }) =>
      _send('PUT', path, body: body, session: session);

  Future<Object?> patch(
    String path, {
    Map<String, Object?> body = const {},
    Session? session,
  }) =>
      _send('PATCH', path, body: body, session: session);

  Future<Object?> delete(
    String path, {
    Map<String, Object?> body = const {},
    Session? session,
  }) =>
      _send('DELETE', path, body: body, session: session);

  Future<Object?> postMultipart(
    String path, {
    required FormData formData,
    Session? session,
  }) =>
      _send('POST', path, body: formData, session: session, isMultipart: true);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Object? body,
    Session? session,
    bool isMultipart = false,
  }) async {
    final res = await _sendWithMeta(
      method,
      path,
      queryParameters: queryParameters,
      body: body,
      session: session,
      isMultipart: isMultipart,
    );
    return res.data;
  }

  Future<({Object? data, Map<String, Object?> meta})> _sendWithMeta(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Object? body,
    Session? session,
    bool isMultipart = false,
  }) async {
    final headers = <String, String>{
      if (!isMultipart) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (session != null) 'Authorization': 'Bearer ${session.accessToken}',
    };

    var uri = _baseUri.resolve(path);
    if (queryParameters != null && queryParameters.isNotEmpty) {
      uri = uri.replace(
        queryParameters: {
          ...uri.queryParameters,
          ...queryParameters,
        },
      );
    }

    final Response<Object?> response;
    try {
      response = await _dio.requestUri<Object?>(
        uri,
        data: method == 'GET' ? null : body ?? const <String, Object?>{},
        options: Options(method: method, headers: headers),
      );
    } on DioException catch (error) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw const ApiException(ApiException.timeoutMessage, kind: ApiErrorKind.timeout);
        default:
          debugPrint('ApiClient: $path failed: $error');
          throw const ApiException(ApiException.offlineMessage, kind: ApiErrorKind.offline);
      }
    }

    final status = response.statusCode ?? 0;
    final json = _asMap(response.data);

    if (status >= 200 && status < 300 && json?['success'] == true) {
      return (data: json?['data'], meta: _asMap(json?['meta']) ?? const <String, Object?>{});
    }

    if (status == 401 && session != null) {
      onUnauthorized?.call();
      throw ApiException(
        ApiException.sessionExpiredMessage,
        kind: ApiErrorKind.unauthorized,
        statusCode: status,
      );
    }

    // 4xx messages are written for users. 5xx text can leak internals, so show a generic one.
    final serverText = _errorText(json);
    final safe = serverText.isNotEmpty && status < 500;
    throw ApiException(
      safe ? serverText : ApiException.serverMessage,
      kind: status >= 500 ? ApiErrorKind.server : ApiErrorKind.rejected,
      statusCode: status,
    );
  }

  static Map<String, Object?>? _asMap(Object? data) =>
      data is Map<String, Object?> ? data : null;

  static String _errorText(Map<String, Object?>? json) {
    final error = _asMap(json?['error']);
    final text = error?['message'] ?? json?['message'];
    return text?.toString().trim() ?? '';
  }
}
