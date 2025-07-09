import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'services/database_service.dart';
import 'services/background_service.dart';
import 'services/permission_service.dart';
import 'services/logging_service.dart';
import 'services/persistent_logging_service.dart';
import 'services/notification_service.dart';
import 'bloc/wallpaper/wallpaper_bloc.dart';
import 'bloc/settings/settings_bloc.dart';
import 'bloc/logs/logs_bloc.dart';
import 'ui/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Start the app with a splash screen while services initialize
  runApp(const WallpaperApp());
}

Future<void> _initializeApp() async {
  try {
    // Initialize timezone data for notifications
    tz.initializeTimeZones();

    // Initialize persistent logging first
    final persistentLogger = PersistentLoggingService();
    await persistentLogger.initialize();
    await persistentLogger.info('App started', category: 'AppInit');

    // Initialize notification service
    final notificationService = NotificationService();
    await notificationService.initialize().timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        persistentLogger.warning(
          'Notification service initialization timed out',
          category: 'Notifications',
        );
        return false;
      },
    );

    // Request notification permissions
    await notificationService.requestPermissions().timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        persistentLogger.info(
          'Notification permission request will continue in background',
          category: 'Notifications',
        );
        return false;
      },
    );

    // Initialize database service with timeout to prevent hanging
    final databaseService = DatabaseService();
    await databaseService.database.timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        LoggingService().warning(
          'Database initialization timed out',
          category: LoggingService.categoryGeneral,
        );
        persistentLogger.error(
          'Database initialization timed out',
          category: 'Database',
        );
        throw TimeoutException('Database initialization took too long');
      },
    );

    // Initialize regular logging
    final logger = LoggingService();
    await logger.info('App started', category: LoggingService.categoryGeneral);

    // Initialize background service with timeout
    final backgroundService = BackgroundService();
    await backgroundService.initialize().timeout(
      const Duration(seconds: 1),
      onTimeout: () {
        logger.warning(
          'Background service initialization timed out',
          category: LoggingService.categoryGeneral,
        );
        return;
      },
    );

    // Request permissions - don't wait too long
    final permissionService = PermissionService();
    permissionService.requestStoragePermission().timeout(
      const Duration(seconds: 1),
      onTimeout: () {
        logger.info(
          'Permission request will continue in background',
          category: LoggingService.categoryGeneral,
        );
        return false;
      },
    );
  } catch (e) {
    // Log error but don't crash the app
    final logger = LoggingService();
    await logger.error(
      'Error during app initialization: $e',
      category: LoggingService.categoryGeneral,
      stackTrace: e.toString(),
    );
  }
}

class WallpaperApp extends StatelessWidget {
  const WallpaperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => WallpaperBloc()),
        BlocProvider(create: (context) => SettingsBloc()),
        BlocProvider(create: (context) => LogsBloc()),
      ],
      child: MaterialApp(
        title: 'Wallpaper Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.interTextTheme(),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            brightness: Brightness.dark,
          ),
          textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        ),
        themeMode: ThemeMode.system,
        home: FutureBuilder(
          // We need to make sure app initialization completes before showing the home screen
          future: _initializeApp(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.done) {
              // Once initialization is complete, go to home screen
              // HomeScreen will load wallpapers in its initState
              return const HomeScreen();
            } else {
              // Show loading indicator while initializing
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.wallpaper,
                        size: 60,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 24),
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      const Text('Loading app...'),
                    ],
                  ),
                ),
              );
            }
          },
        ),
      ),
    );
  }
}
