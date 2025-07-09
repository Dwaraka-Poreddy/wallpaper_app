import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../bloc/logs/logs_bloc.dart';
import '../../bloc/logs/logs_event.dart';
import '../../bloc/logs/logs_state.dart';
import '../../models/app_log.dart';
import '../../services/persistent_logging_service.dart';

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategory;
  LogLevel? _selectedLevel;

  @override
  void initState() {
    super.initState();
    context.read<LogsBloc>().add(LoadLogs());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(),
            tooltip: 'Filter Logs',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Refresh'),
                ),
              ),
              const PopupMenuItem(
                value: 'clear_old',
                child: ListTile(
                  leading: Icon(Icons.history),
                  title: Text('Clear Old Logs'),
                ),
              ),
              const PopupMenuItem(
                value: 'clear_all',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep),
                  title: Text('Clear All Logs'),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showBackgroundTaskLogs,
        icon: const Icon(Icons.schedule),
        label: const Text('Background Tasks'),
        tooltip: 'View Background Task Logs',
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search logs...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilters();
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => _applyFilters(),
            ),
          ),

          // Logs content
          Expanded(
            child: BlocConsumer<LogsBloc, LogsState>(
              listener: (context, state) {
                if (state is LogsError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: Theme.of(context).colorScheme.error,
                    ),
                  );
                } else if (state is LogsOperationSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state is LogsLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is LogsError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading logs',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(state.message),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            context.read<LogsBloc>().add(LoadLogs());
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                if (state is LogsLoaded || state is LogsOperationSuccess) {
                  final logs = state is LogsLoaded
                      ? state.logs
                      : (state as LogsOperationSuccess).logs;
                  final activeFilter =
                      state is LogsLoaded ? state.activeFilter : null;

                  if (logs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.article_outlined,
                            size: 64,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No logs available',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (activeFilter != null) ...[
                            const SizedBox(height: 8),
                            Text('Active filter: $activeFilter'),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                _clearFilters();
                              },
                              child: const Text('Clear Filters'),
                            ),
                          ],
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      if (activeFilter != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Row(
                            children: [
                              Icon(
                                Icons.filter_alt,
                                size: 16,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Filter: $activeFilter',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              TextButton(
                                onPressed: _clearFilters,
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: logs.length,
                          itemBuilder: (context, index) {
                            final log = logs[index];
                            return _buildLogTile(log);
                          },
                        ),
                      ),
                    ],
                  );
                }

                return const Center(child: Text('No logs available'));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogTile(AppLog log) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM dd, HH:mm:ss');

    Color levelColor = theme.colorScheme.outline;
    IconData levelIcon = Icons.info_outline;

    switch (log.level) {
      case LogLevel.debug:
        levelColor = theme.colorScheme.outline;
        levelIcon = Icons.bug_report_outlined;
        break;
      case LogLevel.info:
        levelColor = theme.colorScheme.primary;
        levelIcon = Icons.info_outline;
        break;
      case LogLevel.warning:
        levelColor = theme.colorScheme.tertiary;
        levelIcon = Icons.warning_outlined;
        break;
      case LogLevel.error:
        levelColor = theme.colorScheme.error;
        levelIcon = Icons.error_outline;
        break;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () => _showLogDetailDialog(log),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(levelIcon, color: levelColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      log.message,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: levelColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: levelColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      log.level.name.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: levelColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      log.category,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateFormat.format(log.timestamp),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'refresh':
        context.read<LogsBloc>().add(LoadLogs());
        break;
      case 'clear_old':
        _showClearOldLogsDialog();
        break;
      case 'clear_all':
        _showClearAllLogsDialog();
        break;
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Filter Logs'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('All Categories')),
                  ...[
                    'General',
                    'Wallpaper',
                    'Authentication',
                    'Network',
                    'Storage',
                    'Background',
                    'UI',
                    'Permissions'
                  ].map((category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      )),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<LogLevel>(
                value: _selectedLevel,
                decoration: const InputDecoration(labelText: 'Level'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('All Levels')),
                  ...LogLevel.values.map((level) => DropdownMenuItem(
                        value: level,
                        child: Text(level.name.toUpperCase()),
                      )),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedLevel = value;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyFilters();
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _applyFilters() {
    context.read<LogsBloc>().add(FilterLogs(
          category: _selectedCategory,
          level: _selectedLevel,
          searchQuery:
              _searchController.text.isNotEmpty ? _searchController.text : null,
        ));
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedLevel = null;
      _searchController.clear();
    });
    context.read<LogsBloc>().add(LoadLogs());
  }

  void _showClearOldLogsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Old Logs'),
        content: const Text('How many days of logs would you like to keep?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<LogsBloc>().add(const ClearOldLogs(daysToKeep: 7));
            },
            child: const Text('Keep 7 days'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<LogsBloc>().add(const ClearOldLogs(daysToKeep: 30));
            },
            child: const Text('Keep 30 days'),
          ),
        ],
      ),
    );
  }

  void _showClearAllLogsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Logs'),
        content: const Text(
          'Are you sure you want to clear all logs? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<LogsBloc>().add(ClearAllLogs());
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showLogDetailDialog(AppLog log) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm:ss');

    Color levelColor = theme.colorScheme.outline;
    IconData levelIcon = Icons.info_outline;

    switch (log.level) {
      case LogLevel.debug:
        levelColor = theme.colorScheme.outline;
        levelIcon = Icons.bug_report_outlined;
        break;
      case LogLevel.info:
        levelColor = theme.colorScheme.primary;
        levelIcon = Icons.info_outline;
        break;
      case LogLevel.warning:
        levelColor = theme.colorScheme.tertiary;
        levelIcon = Icons.warning_outlined;
        break;
      case LogLevel.error:
        levelColor = theme.colorScheme.error;
        levelIcon = Icons.error_outline;
        break;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(levelIcon, color: levelColor, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Log Details',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Level and Category
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: levelColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: levelColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        log.level.name.toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: levelColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          log.category,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Timestamp
                Text(
                  'Timestamp',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    dateFormat.format(log.timestamp),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Message
                Text(
                  'Message',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    log.message,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),

                // Stack Trace (if available)
                if (log.stackTrace != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Stack Trace',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        log.stackTrace!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],

                // Metadata (if available)
                if (log.metadata != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Metadata',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 150),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        log.metadata.toString(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showBackgroundTaskLogs() async {
    final persistentLogger = PersistentLoggingService();

    try {
      // Get background task logs and stats
      final backgroundLogs =
          await persistentLogger.getBackgroundTaskLogs(lines: 100);
      final stats = await persistentLogger.getBackgroundTaskStats();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.schedule),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Background Task Logs',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 500,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Statistics
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Statistics',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text('Total Attempts: ${stats['total_attempts'] ?? 0}'),
                      Text('Successful: ${stats['successful_attempts'] ?? 0}'),
                      Text('Failed: ${stats['failed_attempts'] ?? 0}'),
                      Text('Success Rate: ${stats['success_rate'] ?? '0.0'}%'),
                      if (stats['last_attempt'] != null)
                        Text('Last Attempt: ${stats['last_attempt']}'),
                      if (stats['last_success'] != null)
                        Text('Last Success: ${stats['last_success']}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Important Notice
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color:
                                Theme.of(context).colorScheme.onErrorContainer,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Android Limitations',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• Short intervals (< 15min) only work when app is active\n'
                        '• Background tasks have 15-minute minimum when app is killed\n'
                        '• Battery optimization may prevent background execution',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Logs
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outline
                          .withOpacity(0.3),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                      backgroundLogs.isEmpty
                          ? 'No background task logs available'
                          : backgroundLogs,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await persistentLogger.clearLogs();
                if (!context.mounted) return;
                Navigator.of(context).pop();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Background logs cleared')),
                );
              },
              child: const Text('Clear Logs'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading background logs: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}
