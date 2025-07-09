import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/app_log.dart';
import '../../services/logging_service.dart';
import 'logs_event.dart';
import 'logs_state.dart';

class LogsBloc extends Bloc<LogsEvent, LogsState> {
  final LoggingService _loggingService;

  LogsBloc({
    LoggingService? loggingService,
  })  : _loggingService = loggingService ?? LoggingService(),
        super(LogsInitial()) {
    on<LoadLogs>(_onLoadLogs);
    on<LoadLogsByCategory>(_onLoadLogsByCategory);
    on<LoadLogsByLevel>(_onLoadLogsByLevel);
    on<ClearAllLogs>(_onClearAllLogs);
    on<ClearOldLogs>(_onClearOldLogs);
    on<FilterLogs>(_onFilterLogs);
  }

  Future<void> _onLoadLogs(
    LoadLogs event,
    Emitter<LogsState> emit,
  ) async {
    try {
      emit(LogsLoading());

      final logs = await _loggingService.getAllLogs();
      final categoryCount = _calculateCategoryCount(logs);
      final levelCount = _calculateLevelCount(logs);

      emit(LogsLoaded(
        logs: logs,
        categoryCount: categoryCount,
        levelCount: levelCount,
      ));

      await _loggingService.info(
        'Logs loaded: ${logs.length} entries',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _loggingService.error(
        'Error loading logs: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(message: 'Failed to load logs', details: e.toString()));
    }
  }

  Future<void> _onLoadLogsByCategory(
    LoadLogsByCategory event,
    Emitter<LogsState> emit,
  ) async {
    try {
      emit(LogsLoading());

      final logs = await _loggingService.getLogsByCategory(event.category);
      final allLogs = await _loggingService.getAllLogs();
      final categoryCount = _calculateCategoryCount(allLogs);
      final levelCount = _calculateLevelCount(allLogs);

      emit(LogsLoaded(
        logs: logs,
        categoryCount: categoryCount,
        levelCount: levelCount,
        activeFilter: 'Category: ${event.category}',
      ));

      await _loggingService.info(
        'Logs loaded by category ${event.category}: ${logs.length} entries',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _loggingService.error(
        'Error loading logs by category: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(
          message: 'Failed to load logs by category', details: e.toString()));
    }
  }

  Future<void> _onLoadLogsByLevel(
    LoadLogsByLevel event,
    Emitter<LogsState> emit,
  ) async {
    try {
      emit(LogsLoading());

      final logs = await _loggingService.getLogsByLevel(event.level);
      final allLogs = await _loggingService.getAllLogs();
      final categoryCount = _calculateCategoryCount(allLogs);
      final levelCount = _calculateLevelCount(allLogs);

      emit(LogsLoaded(
        logs: logs,
        categoryCount: categoryCount,
        levelCount: levelCount,
        activeFilter: 'Level: ${event.level.name}',
      ));

      await _loggingService.info(
        'Logs loaded by level ${event.level.name}: ${logs.length} entries',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _loggingService.error(
        'Error loading logs by level: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(
          message: 'Failed to load logs by level', details: e.toString()));
    }
  }

  Future<void> _onClearAllLogs(
    ClearAllLogs event,
    Emitter<LogsState> emit,
  ) async {
    try {
      await _loggingService.clearAllLogs();

      // Reload logs after clearing
      final logs = await _loggingService.getAllLogs();
      final categoryCount = _calculateCategoryCount(logs);
      final levelCount = _calculateLevelCount(logs);

      emit(LogsOperationSuccess(
        message: 'All logs cleared successfully',
        logs: logs,
        categoryCount: categoryCount,
        levelCount: levelCount,
      ));
    } catch (e) {
      await _loggingService.error(
        'Error clearing all logs: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(message: 'Failed to clear logs', details: e.toString()));
    }
  }

  Future<void> _onClearOldLogs(
    ClearOldLogs event,
    Emitter<LogsState> emit,
  ) async {
    try {
      await _loggingService.clearOldLogs(daysToKeep: event.daysToKeep);

      // Reload logs after clearing
      final logs = await _loggingService.getAllLogs();
      final categoryCount = _calculateCategoryCount(logs);
      final levelCount = _calculateLevelCount(logs);

      emit(LogsOperationSuccess(
        message: 'Old logs cleared (kept ${event.daysToKeep} days)',
        logs: logs,
        categoryCount: categoryCount,
        levelCount: levelCount,
      ));
    } catch (e) {
      await _loggingService.error(
        'Error clearing old logs: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(
          message: 'Failed to clear old logs', details: e.toString()));
    }
  }

  Future<void> _onFilterLogs(
    FilterLogs event,
    Emitter<LogsState> emit,
  ) async {
    try {
      emit(LogsLoading());

      List<AppLog> allLogs = await _loggingService.getAllLogs();
      List<AppLog> filteredLogs = allLogs;

      // Apply filters
      if (event.category != null) {
        filteredLogs = filteredLogs
            .where((log) => log.category == event.category)
            .toList();
      }

      if (event.level != null) {
        filteredLogs =
            filteredLogs.where((log) => log.level == event.level).toList();
      }

      if (event.fromDate != null) {
        filteredLogs = filteredLogs
            .where((log) => log.timestamp.isAfter(event.fromDate!))
            .toList();
      }

      if (event.toDate != null) {
        filteredLogs = filteredLogs
            .where((log) => log.timestamp.isBefore(event.toDate!))
            .toList();
      }

      if (event.searchQuery != null && event.searchQuery!.isNotEmpty) {
        final query = event.searchQuery!.toLowerCase();
        filteredLogs = filteredLogs
            .where((log) =>
                log.message.toLowerCase().contains(query) ||
                log.category.toLowerCase().contains(query))
            .toList();
      }

      final categoryCount = _calculateCategoryCount(allLogs);
      final levelCount = _calculateLevelCount(allLogs);

      // Build filter description
      final filterParts = <String>[];
      if (event.category != null) {
        filterParts.add('Category: ${event.category}');
      }
      if (event.level != null) {
        filterParts.add('Level: ${event.level!.name}');
      }
      if (event.searchQuery != null && event.searchQuery!.isNotEmpty) {
        filterParts.add('Search: ${event.searchQuery}');
      }
      if (event.fromDate != null) {
        filterParts
            .add('From: ${event.fromDate!.toLocal().toString().split(' ')[0]}');
      }
      if (event.toDate != null) {
        filterParts
            .add('To: ${event.toDate!.toLocal().toString().split(' ')[0]}');
      }

      final activeFilter =
          filterParts.isNotEmpty ? filterParts.join(', ') : null;

      emit(LogsLoaded(
        logs: filteredLogs,
        categoryCount: categoryCount,
        levelCount: levelCount,
        activeFilter: activeFilter,
      ));

      await _loggingService.info(
        'Logs filtered: ${filteredLogs.length} entries match criteria',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _loggingService.error(
        'Error filtering logs: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(LogsError(message: 'Failed to filter logs', details: e.toString()));
    }
  }

  Map<String, int> _calculateCategoryCount(List<AppLog> logs) {
    final count = <String, int>{};
    for (final log in logs) {
      count[log.category] = (count[log.category] ?? 0) + 1;
    }
    return count;
  }

  Map<LogLevel, int> _calculateLevelCount(List<AppLog> logs) {
    final count = <LogLevel, int>{};
    for (final log in logs) {
      count[log.level] = (count[log.level] ?? 0) + 1;
    }
    return count;
  }
}
