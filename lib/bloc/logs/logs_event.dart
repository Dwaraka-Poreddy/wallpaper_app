import 'package:equatable/equatable.dart';
import '../../models/app_log.dart';

abstract class LogsEvent extends Equatable {
  const LogsEvent();

  @override
  List<Object?> get props => [];
}

class LoadLogs extends LogsEvent {}

class LoadLogsByCategory extends LogsEvent {
  final String category;

  const LoadLogsByCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class LoadLogsByLevel extends LogsEvent {
  final LogLevel level;

  const LoadLogsByLevel(this.level);

  @override
  List<Object?> get props => [level];
}

class ClearAllLogs extends LogsEvent {}

class ClearOldLogs extends LogsEvent {
  final int daysToKeep;

  const ClearOldLogs({this.daysToKeep = 30});

  @override
  List<Object?> get props => [daysToKeep];
}

class FilterLogs extends LogsEvent {
  final String? category;
  final LogLevel? level;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? searchQuery;

  const FilterLogs({
    this.category,
    this.level,
    this.fromDate,
    this.toDate,
    this.searchQuery,
  });

  @override
  List<Object?> get props => [category, level, fromDate, toDate, searchQuery];
}
