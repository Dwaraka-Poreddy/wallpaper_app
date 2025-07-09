import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/wallpaper.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'wallpaper_updates';
  static const String _channelName = 'Wallpaper Updates';
  static const String _channelDescription =
      'Notifications for wallpaper changes';

  bool _isInitialized = false;

  /// Initialize the notification service
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      // Android initialization settings
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
      );

      // macOS initialization settings
      const DarwinInitializationSettings initializationSettingsMacOS =
          DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
      );

      // Linux initialization settings
      const LinuxInitializationSettings initializationSettingsLinux =
          LinuxInitializationSettings(
        defaultActionName: 'Open notification',
      );

      // Combined initialization settings
      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
        macOS: initializationSettingsMacOS,
        linux: initializationSettingsLinux,
      );

      // Initialize the plugin
      final bool? result = await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      if (result == true) {
        await _createNotificationChannel();
        _isInitialized = true;
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error initializing notifications: $e');
      return false;
    }
  }

  /// Create notification channel for Android
  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.defaultImportance,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      ledColor: Colors.blue,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Handle notification tap events
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // TODO: Add navigation logic here if needed
    // For example, open the wallpaper gallery or specific wallpaper
  }

  /// Request notification permissions (primarily for iOS/macOS)
  Future<bool> requestPermissions() async {
    if (Platform.isIOS || Platform.isMacOS) {
      final bool? result = await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return result ?? false;
    }

    // For Android 13+, request notification permission
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();

      final bool? granted =
          await androidImplementation?.requestNotificationsPermission();
      return granted ?? true; // Assume granted for older Android versions
    }

    return true;
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();
      return await androidImplementation?.areNotificationsEnabled() ?? false;
    }
    return true; // Assume enabled for other platforms
  }

  /// Show wallpaper update notification
  Future<void> showWallpaperUpdateNotification({
    required Wallpaper wallpaper,
    required String updateType, // 'Home Screen', 'Lock Screen', 'Both'
    bool isFromBackground = false,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return;
    }

    try {
      final int notificationId = _generateNotificationId();

      // Create notification content
      final String title = _getNotificationTitle(updateType);
      final String body = _getNotificationBody(wallpaper, updateType);

      // Get notification style
      final NotificationDetails notificationDetails =
          await _getNotificationDetails(
        wallpaper: wallpaper,
        isFromBackground: isFromBackground,
      );

      // Show the notification
      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: _createPayload(wallpaper, updateType),
      );

      debugPrint('Wallpaper update notification shown: $title - $body');
    } catch (e) {
      debugPrint('Error showing wallpaper notification: $e');
    }
  }

  /// Show background rotation status notification
  Future<void> showBackgroundRotationNotification({
    required String status,
    String? details,
    bool isError = false,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return;
    }

    try {
      final int notificationId = _generateNotificationId();

      final String title =
          isError ? '⚠️ Wallpaper Rotation Failed' : '🔄 Wallpaper Rotation';

      final String body = details ?? status;

      const NotificationDetails notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.low,
          priority: Priority.low,
          showWhen: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      );

      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: 'background_rotation:$status',
      );

      debugPrint('Background rotation notification shown: $title - $body');
    } catch (e) {
      debugPrint('Error showing background rotation notification: $e');
    }
  }

  /// Generate unique notification ID
  int _generateNotificationId() {
    return DateTime.now().millisecondsSinceEpoch.remainder(100000);
  }

  /// Get notification title based on update type
  String _getNotificationTitle(String updateType) {
    switch (updateType.toLowerCase()) {
      case 'home screen':
      case 'home':
        return '🏠 Home Screen Updated';
      case 'lock screen':
      case 'lock':
        return '🔒 Lock Screen Updated';
      case 'both':
        return '📱 Wallpaper Updated';
      default:
        return '🖼️ Wallpaper Changed';
    }
  }

  /// Get notification body based on wallpaper and update type
  String _getNotificationBody(Wallpaper wallpaper, String updateType) {
    final String wallpaperName = wallpaper.name.length > 30
        ? '${wallpaper.name.substring(0, 30)}...'
        : wallpaper.name;

    final String typeEmoji =
        wallpaper.type == WallpaperType.private ? '🔒' : '🌍';

    return '$typeEmoji "$wallpaperName" is now your ${updateType.toLowerCase()}';
  }

  /// Create payload for notification
  String _createPayload(Wallpaper wallpaper, String updateType) {
    return 'wallpaper_update:${wallpaper.id}:$updateType';
  }

  /// Get notification details with big picture style if possible
  Future<NotificationDetails> _getNotificationDetails({
    required Wallpaper wallpaper,
    bool isFromBackground = false,
  }) async {
    try {
      // Try to create big picture style notification
      final File wallpaperFile = File(wallpaper.path);
      if (await wallpaperFile.exists()) {
        final Uint8List imageBytes = await wallpaperFile.readAsBytes();

        // Create a temporary file for the notification (Android requirement)
        final String tempPath =
            await _createTempImageForNotification(imageBytes);

        return NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: isFromBackground
                ? Importance.low
                : Importance.defaultImportance,
            priority:
                isFromBackground ? Priority.low : Priority.defaultPriority,
            showWhen: true,
            icon: '@mipmap/ic_launcher',
            largeIcon: FilePathAndroidBitmap(tempPath),
            styleInformation: BigPictureStyleInformation(
              FilePathAndroidBitmap(tempPath),
              contentTitle: '🖼️ Wallpaper Updated',
              summaryText: wallpaper.name,
            ),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error creating big picture notification: $e');
    }

    // Fallback to simple notification
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance:
            isFromBackground ? Importance.low : Importance.defaultImportance,
        priority: isFromBackground ? Priority.low : Priority.defaultPriority,
        showWhen: true,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// Create temporary image file for notification
  Future<String> _createTempImageForNotification(Uint8List imageBytes) async {
    final Directory tempDir = await getTemporaryDirectory();
    final String tempPath =
        '${tempDir.path}/notification_image_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final File tempFile = File(tempPath);
    await tempFile.writeAsBytes(imageBytes);
    return tempPath;
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  /// Clear specific notification
  Future<void> clearNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  /// Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  /// Schedule a notification (for future use)
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return;
    }

    const NotificationDetails notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    // Convert DateTime to TZDateTime
    final tz.TZDateTime tzScheduledDate =
        tz.TZDateTime.from(scheduledDate, tz.local);

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tzScheduledDate,
      notificationDetails,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
