import 'package:flutter/cupertino.dart';

enum LogLevel {
  success('success', 'Éxito'),
  info('info', 'Info'),
  warning('warning', 'Aviso'),
  error('error', 'Error'),
  fatal('fatal', 'Crítico');

  const LogLevel(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static LogLevel fromDb(String? value) {
    return LogLevel.values.firstWhere(
      (level) => level.dbValue == value,
      orElse: () => LogLevel.info,
    );
  }

  CupertinoDynamicColor get color {
    switch (this) {
      case LogLevel.success:
        return CupertinoColors.systemGreen;
      case LogLevel.info:
        return CupertinoColors.systemBlue;
      case LogLevel.warning:
        return CupertinoColors.systemOrange;
      case LogLevel.error:
        return CupertinoColors.systemRed;
      case LogLevel.fatal:
        return CupertinoColors.systemPurple;
    }
  }

  IconData get icon {
    switch (this) {
      case LogLevel.success:
        return CupertinoIcons.check_mark_circled_solid;
      case LogLevel.info:
        return CupertinoIcons.info_circle_fill;
      case LogLevel.warning:
        return CupertinoIcons.exclamationmark_triangle_fill;
      case LogLevel.error:
        return CupertinoIcons.xmark_octagon_fill;
      case LogLevel.fatal:
        return CupertinoIcons.bolt_horizontal_circle_fill;
    }
  }
}

class AppLog {
  final int? id;
  final LogLevel level;
  final String category;
  final String action;
  final String message;
  final String? details;
  final DateTime createdAt;
  final String logDate;

  const AppLog({
    this.id,
    required this.level,
    required this.category,
    required this.action,
    required this.message,
    this.details,
    required this.createdAt,
    required this.logDate,
  });

  static String formatDateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'level': level.dbValue,
      'category': category,
      'action': action,
      'message': message,
      'details': details,
      'created_at': createdAt.toIso8601String(),
      'log_date': logDate,
    };
  }

  factory AppLog.fromMap(Map<String, Object?> map) {
    final createdAt =
        DateTime.tryParse((map['created_at'] as String?) ?? '') ??
        DateTime.now();
    return AppLog(
      id: map['id'] as int?,
      level: LogLevel.fromDb(map['level'] as String?),
      category: (map['category'] as String?) ?? 'general',
      action: (map['action'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      details: map['details'] as String?,
      createdAt: createdAt,
      logDate: (map['log_date'] as String?) ?? formatDateKey(createdAt),
    );
  }
}

