import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/database_service.dart';
import 'services/background_service.dart';
import 'services/permission_service.dart';
import 'services/logging_service.dart';
import 'bloc/wallpaper/wallpaper_bloc.dart';
import 'bloc/settings/settings_bloc.dart';
import 'bloc/logs/logs_bloc.dart';
import 'ui/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _initializeApp();

  runApp(const WallpaperApp());
}

Future<void> _initializeApp() async {
  // Initialize database service first
  final databaseService = DatabaseService();
  await databaseService.database; // This triggers initialization

  // Initialize other services
  final backgroundService = BackgroundService();
  await backgroundService.initialize();

  final logger = LoggingService();
  await logger.info('App started', category: LoggingService.categoryGeneral);

  // Request permissions
  final permissionService = PermissionService();
  await permissionService.requestAllPermissions();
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
        home: const HomeScreen(),
      ),
    );
  }
}
