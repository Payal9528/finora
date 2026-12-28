import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'token_storage.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.details,
  });

  final String message;
  final int? statusCode;
  final Object? details;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class FinoraApiConfig {
  static const String _definedBaseUrl = String.fromEnvironment(
    'FINORA_API_BASE_URL',
    defaultValue: '',
  );

  static String resolveBaseUrl() {
    if (_definedBaseUrl.isNotEmpty) {
      return _definedBaseUrl.endsWith('/')
          ? _definedBaseUrl.substring(0, _definedBaseUrl.length - 1)
          : _definedBaseUrl;
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }
}

class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    String? baseUrl,
    VoidCallback? onSessionExpired,
  // ignore: prefer_initializing_formals
  })  : _tokenStorage = tokenStorage,
  // ignore: prefer_initializing_formals
        _onSessionExpired = onSessionExpired,_dio = Dio(
  // ignore: prefer_initializing_formals
          BaseOptions(
            baseUrl: baseUrl ?? FinoraApiConfig.resolveBaseUrl(),
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 18),
            sendTimeout: const Duration(seconds: 15),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        ),
        _refreshDio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? FinoraApiConfig.resolveBaseUrl(),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 12),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  final TokenStorage _tokenStorage;
  final VoidCallback? _onSessionExpired;
  final Dio _dio;
  final Dio _refreshDio;

  Completer<String?>? _refreshCompleter;

  Dio get raw => _dio;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final skipAuth = options.extra['skipAuth'] == true;
    if (!skipAuth) {
      final access = await _tokenStorage.readAccess();
      if (access != null && access.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $access';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final status = error.response?.statusCode;
    final requestOptions = error.requestOptions;
    final isRefreshCall = requestOptions.path.contains('/auth/token/refresh');
    final alreadyRetried = requestOptions.extra['__retried'] == true;

    if (status == 401 && !isRefreshCall && !alreadyRetried) {
      final newAccess = await _refreshAccessToken();
      if (newAccess != null && newAccess.isNotEmpty) {
        requestOptions.extra['__retried'] = true;
        requestOptions.headers['Authorization'] = 'Bearer $newAccess';
        try {
          final response = await _dio.fetch<dynamic>(requestOptions);
          return handler.resolve(response);
        } on DioException catch (retryError) {
          return handler.next(retryError);
        }
      }
    }

    handler.next(error);
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refresh = await _tokenStorage.readRefresh();
      if (refresh == null || refresh.isEmpty) {
        await _tokenStorage.clear();
        _onSessionExpired?.call();
        completer.complete(null);
        return null;
      }

      final res = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/token/refresh/',
        data: {'refresh': refresh},
      );

      final data = res.data ?? const <String, dynamic>{};
      final newAccess = data['access'] as String?;
      final newRefresh = (data['refresh'] as String?) ?? refresh;

      if (newAccess == null || newAccess.isEmpty) {
        await _tokenStorage.clear();
        _onSessionExpired?.call();
        completer.complete(null);
        return null;
      }

      await _tokenStorage.saveTokens(access: newAccess, refresh: newRefresh);
      completer.complete(newAccess);
      return newAccess;
    } catch (_) {
      await _tokenStorage.clear();
      _onSessionExpired?.call();
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
  }) async {
    try {
      return await _dio.patch<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> delete<T>(String path) async {
    try {
      return await _dio.delete<T>(path);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException error) {
    final status = error.response?.statusCode;
    final payload = error.response?.data;

    String message = 'Network error. Please check your connection.';
    if (payload is Map<String, dynamic>) {
      message = (payload['detail'] as String?) ??
          (payload['message'] as String?) ??
          (payload['error'] as String?) ??
          message;
    } else if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      message = 'Request timed out. Server may be slow.';
    } else if (status == 401) {
      message = 'Session expired. Please sign in again.';
    } else if (status == 403) {
      message = 'You do not have permission for this action.';
    } else if (status != null && status >= 500) {
      message = 'FINORA server error ($status). Please retry.';
    }

    return ApiException(
      message: message,
      statusCode: status,
      details: payload,
    );
  }
}

final onSessionExpiredProvider = Provider<VoidCallback?>((ref) => null);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onSessionExpired: ref.watch(onSessionExpiredProvider),
  );
});
