import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local_database.dart';
import '../models/app_log.dart';

class AppLogger {
  AppLogger._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static bool _handlersInstalled = false;
  static bool _isRecordingInternalError = false;

  static void installGlobalErrorHandlers() {
    if (_handlersInstalled) {
      return;
    }
    _handlersInstalled = true;

    final previousFlutterError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      previousFlutterError?.call(details);
      unawaited(
        fatal(
          category: 'flutter',
          action: 'Error de interfaz',
          message: details.exceptionAsString(),
          error: details.exception,
          stackTrace: details.stack,
          details: details.context?.toDescription(),
        ),
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        fatal(
          category: 'plataforma',
          action: 'Excepción no controlada',
          message: error.toString(),
          error: error,
          stackTrace: stack,
        ),
      );
      return false;
    };
  }

  static Future<void> log({
    required LogLevel level,
    required String category,
    required String action,
    required String message,
    String? details,
  }) async {
    final now = DateTime.now();
    final entry = AppLog(
      level: level,
      category: category,
      action: action,
      message: message,
      details: details,
      createdAt: now,
      logDate: AppLog.formatDateKey(now),
    );

    try {
      await LocalDatabase.instance.insertLog(entry);
      revision.value++;
    } catch (dbError, dbStack) {
      if (!_isRecordingInternalError) {
        _isRecordingInternalError = true;
        debugPrint(
          '[AppLogger][FALLBACK] No se pudo guardar el registro ($category/$action): $dbError\n$dbStack',
        );
        _isRecordingInternalError = false;
      }
    }
  }

  static Future<void> success({
    required String category,
    required String action,
    required String message,
    String? details,
  }) {
    return log(
      level: LogLevel.success,
      category: category,
      action: action,
      message: message,
      details: details,
    );
  }

  static Future<void> info({
    required String category,
    required String action,
    required String message,
    String? details,
  }) {
    return log(
      level: LogLevel.info,
      category: category,
      action: action,
      message: message,
      details: details,
    );
  }

  static Future<void> warning({
    required String category,
    required String action,
    required String message,
    String? details,
  }) {
    return log(
      level: LogLevel.warning,
      category: category,
      action: action,
      message: message,
      details: details,
    );
  }

  static Future<void> error({
    required String category,
    required String action,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    String? details,
  }) {
    return log(
      level: LogLevel.error,
      category: category,
      action: action,
      message: message,
      details: _combineDetails(details, error, stackTrace),
    );
  }

  static Future<void> fatal({
    required String category,
    required String action,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    String? details,
  }) {
    return log(
      level: LogLevel.fatal,
      category: category,
      action: action,
      message: message,
      details: _combineDetails(details, error, stackTrace),
    );
  }

  static Future<T?> runGuarded<T>({
    required String category,
    required String action,
    required Future<T> Function() task,
    String Function(T result)? successMessage,
  }) async {
    try {
      final result = await task();
      if (successMessage != null) {
        await success(
          category: category,
          action: action,
          message: successMessage(result),
        );
      }
      return result;
    } catch (err, stack) {
      await error(
        category: category,
        action: action,
        message: 'Falló la operación: $err',
        error: err,
        stackTrace: stack,
      );
      return null;
    }
  }

  static String? _combineDetails(
    String? extraDetails,
    Object? error,
    StackTrace? stackTrace,
  ) {
    final parts = <String>[];
    if (extraDetails != null && extraDetails.trim().isNotEmpty) {
      parts.add(extraDetails.trim());
    }
    if (error != null) {
      parts.add('Error: $error');
    }
    if (stackTrace != null) {
      parts.add('Traza:\n$stackTrace');
    }
    if (parts.isEmpty) {
      return null;
    }
    return parts.join('\n\n');
  }
}
