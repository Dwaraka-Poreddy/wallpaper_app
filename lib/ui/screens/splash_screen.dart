import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import 'home_screen.dart';
import '../../services/logging_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _logger = LoggingService();
  bool _isInitializing = true;
  String _statusMessage = 'Loading...';
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      setState(() {
        _statusMessage = 'Initializing services...';
      });

      // Perform initialization
      await _initServices();

      if (!mounted) return;

      // Pre-load wallpapers
      setState(() {
        _statusMessage = 'Loading wallpapers...';
      });

      // Navigate to HomeScreen after initialization
      setState(() {
        _isInitializing = false;
      });

      // Delay navigation slightly to show completion message
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      });
    } catch (e) {
      if (!mounted) return;

      _logger.error(
        'Error initializing app: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );

      setState(() {
        _hasError = true;
        _errorMessage = 'Failed to initialize app: ${e.toString()}';
        _isInitializing = false;
      });
    }
  }

  Future<void> _initServices() async {
    // This function will call the initialization from main.dart
    // We're moving the actual initialization logic here for better error handling
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo/icon
            Icon(
              Icons.wallpaper,
              size: 80,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 24),

            // App name
            Text(
              'Wallpaper Manager',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 48),

            if (_isInitializing) ...[
              // Loading indicator
              CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),

              // Status message
              Text(
                _statusMessage,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onBackground,
                ),
              ),
            ],

            if (!_isInitializing && _hasError) ...[
              Icon(
                Icons.error_outline,
                size: 40,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Error',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _errorMessage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onBackground,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isInitializing = true;
                    _hasError = false;
                    _statusMessage = 'Retrying...';
                  });
                  _initializeApp();
                },
                child: const Text('Retry'),
              ),
            ],

            if (!_isInitializing && !_hasError) ...[
              Icon(
                Icons.check_circle,
                size: 40,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                'Loading complete!',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
