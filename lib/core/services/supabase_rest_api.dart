import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_client.dart';

/// HTTP boundary for Supabase PostgREST. UI code never constructs requests.
class SupabaseRestApi {
  SupabaseRestApi({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl:
                    '${SupabaseConfig.url.replaceFirst(RegExp(r'/$'), '')}/rest/v1/',
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
                sendTimeout: const Duration(seconds: 12),
                responseType: ResponseType.json,
              ),
            );

  static final SupabaseRestApi instance = SupabaseRestApi();

  final Dio _dio;

  Future<List<Map<String, dynamic>>> select(
    String table, {
    required Map<String, String> filters,
    String columns = '*',
    String? order,
    int? limit,
  }) async {
    try {
      Future<Response<List<dynamic>>> request() async =>
          _dio.get<List<dynamic>>(
            table,
            queryParameters: {
              'select': columns,
              ...filters,
              if (order != null) 'order': order,
              if (limit != null) 'limit': limit,
            },
            options: Options(headers: await _requestHeaders()),
          );
      final response = await _retryServerError(request);
      final rows = response.data;
      if (rows == null) return const [];
      return rows
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false);
    } on DioException catch (error) {
      throw SupabaseApiException.fromDio(error);
    } on FormatException {
      rethrow;
    } catch (error) {
      if (error is SupabaseApiException) rethrow;
      throw const SupabaseApiException(
          'Something went wrong. Please try again.');
    }
  }

  Future<List<Map<String, dynamic>>> rpc(
    String function, {
    required Map<String, dynamic> body,
  }) async {
    try {
      Future<Response<List<dynamic>>> request() async =>
          _dio.post<List<dynamic>>(
            'rpc/$function',
            data: body,
            options: Options(headers: await _requestHeaders()),
          );
      final response = await _retryServerError(request);
      final rows = response.data;
      if (rows == null) return const [];
      return rows
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false);
    } on DioException catch (error) {
      throw SupabaseApiException.fromDio(error);
    } catch (error) {
      if (error is SupabaseApiException) rethrow;
      throw const SupabaseApiException(
          'Something went wrong. Please try again.');
    }
  }

  Future<Response<List<dynamic>>> _retryServerError(
    Future<Response<List<dynamic>>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == null || status < 500 || status >= 600) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return request();
    }
  }

  Future<Map<String, String>> _requestHeaders() async {
    final headers = <String, String>{
      'apikey': SupabaseConfig.publishableKey,
      'Accept': 'application/json',
    };
    try {
      final accessToken =
          Supabase.instance.client.auth.currentSession?.accessToken;
      if (accessToken != null && accessToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $accessToken';
      }
    } on AssertionError {
      // Public catalog reads can run before an authenticated session exists.
    }
    return headers;
  }
}

class SupabaseApiException implements Exception {
  const SupabaseApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory SupabaseApiException.fromDio(DioException error) {
    final statusCode = error.response?.statusCode;
    final message = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        'The server is taking too long to respond. Please try again.',
      DioExceptionType.connectionError =>
        'No internet connection. Check your network and try again.',
      _ when statusCode == 401 || statusCode == 403 =>
        'Supabase denied the request. Check the project key and access policies.',
      _ when statusCode != null && statusCode >= 500 =>
        'The Supabase service is temporarily unavailable. Please try again.',
      _ => 'Could not load store data. Please try again.',
    };
    return SupabaseApiException(message, statusCode: statusCode);
  }

  @override
  String toString() => message;
}
