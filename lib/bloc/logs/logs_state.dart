import 'package:equatable/equatable.dart';
import '../../models/app_log.dart';

abstract class LogsState extends Equatable {
  const LogsState();

  @override
  List<Object?> get props => [];
}

class LogsInitial extends LogsState {}

class LogsLoading extends LogsState {}

class LogsLoaded extends LogsState {
  final List<AppLog> logs;
  final Map<String, int> categoryCount;
  final Map<LogLevel, int> levelCount;
  final String? activeFilter;

  const LogsLoaded({
    required this.logs,
    required this.categoryCount,
    required this.levelCount,
    this.activeFilter,
  });

  @override
  List<Object?> get props => [logs, categoryCount, levelCount, activeFilter];
}

class LogsError extends LogsState {
  final String message;
  final String? details;

  const LogsError({
    required this.message,
    this.details,
  });

  @override
  List<Object?> get props => [message, details];
}

class LogsOperationSuccess extends LogsState {
  final String message;
  final List<AppLog> logs;
  final Map<String, int> categoryCount;
  final Map<LogLevel, int> levelCount;

  const LogsOperationSuccess({
    required this.message,
    required this.logs,
    required this.categoryCount,
    required this.levelCount,
  });

  @override
  List<Object?> get props => [message, logs, categoryCount, levelCount];
}
