import 'package:equatable/equatable.dart';

enum LogLevel { debug, info, warning, error }

class AppLog extends Equatable {
  final String id;
  final String message;
  final LogLevel level;
  final DateTime timestamp;
  final String? stackTrace;
  final Map<String, dynamic>? metadata;
  final String category;

  const AppLog({
    required this.id,
    required this.message,
    required this.level,
    required this.timestamp,
    required this.category,
    this.stackTrace,
    this.metadata,
  });

  AppLog copyWith({
    String? id,
    String? message,
    LogLevel? level,
    DateTime? timestamp,
    String? stackTrace,
    Map<String, dynamic>? metadata,
    String? category,
  }) {
    return AppLog(
      id: id ?? this.id,
      message: message ?? this.message,
      level: level ?? this.level,
      timestamp: timestamp ?? this.timestamp,
      stackTrace: stackTrace ?? this.stackTrace,
      metadata: metadata ?? this.metadata,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'message': message,
      'level': level.index,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'stackTrace': stackTrace,
      'metadata': metadata?.toString(),
      'category': category,
    };
  }

  factory AppLog.fromJson(Map<String, dynamic> json) {
    return AppLog(
      id: json['id'],
      message: json['message'],
      level: LogLevel.values[json['level']],
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
      stackTrace: json['stackTrace'],
      // Handle metadata that's stored as a string
      metadata:
          null, // We're not parsing the metadata for now as it's stored as a string
      category: json['category'],
    );
  }

  @override
  List<Object?> get props => [
        id,
        message,
        level,
        timestamp,
        stackTrace,
        metadata,
        category,
      ];
}
