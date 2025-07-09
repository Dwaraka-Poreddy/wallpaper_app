# Wallpaper Manager App

A comprehensive Flutter application for managing wallpapers and lockscreen wallpapers on Android devices.

## Features

### Core Functionality
- **Wallpaper Management**: Select photos from gallery or download from URLs
- **Local Storage**: Store images locally for fast access and offline use
- **Device Integration**: Update device wallpaper and lockscreen from local/network images
- **Privacy Controls**: Categorize images as public/private with biometric authentication
- **Auto-Apply**: Random wallpaper selection with configurable intervals
- **Background Service**: Automatic wallpaper updates based on user preferences

### Advanced Features
- **Global Logging**: Comprehensive logging system with categorization and search
- **State Management**: Built with BLoC pattern for reactive UI updates
- **Clean Architecture**: Separation of concerns with services, models, and UI layers
- **Material Design 3**: Modern UI with proper theming and accessibility

## Architecture

### State Management
- **BLoC Pattern**: Used for wallpapers, settings, and logs management
- **Events & States**: Reactive programming with clear data flow

### Services Layer
- **DatabaseService**: SQLite integration for local data persistence
- **StorageService**: File system operations for image storage
- **WallpaperService**: Android wallpaper API integration
- **AuthService**: Biometric authentication for private content
- **LoggingService**: Comprehensive logging with categories and levels
- **BackgroundService**: WorkManager integration for scheduled tasks
- **PermissionService**: Android permissions handling

### Data Models
- **Wallpaper**: Image metadata with privacy and category information
- **AppSettings**: User preferences and configuration
- **AppLog**: Structured logging entries with metadata

## Permissions Required

The app requires the following Android permissions:
- `WRITE_EXTERNAL_STORAGE`: For saving downloaded images
- `READ_EXTERNAL_STORAGE`: For accessing gallery images
- `INTERNET`: For downloading images from URLs
- `SET_WALLPAPER`: For changing device wallpaper
- `USE_BIOMETRIC`: For biometric authentication
- `WAKE_LOCK`: For background services

## Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd wallpaper_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

## Building

### Debug Build
```bash
flutter build apk --debug
```

### Release Build
```bash
flutter build apk --release
```

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── wallpaper.dart
│   ├── app_settings.dart
│   └── app_log.dart
├── services/                 # Business logic services
│   ├── database_service.dart
│   ├── storage_service.dart
│   ├── wallpaper_service.dart
│   ├── auth_service.dart
│   ├── logging_service.dart
│   ├── background_service.dart
│   ├── settings_service.dart
│   └── permission_service.dart
├── bloc/                     # State management
│   ├── wallpaper/
│   ├── settings/
│   └── logs/
└── ui/                       # User interface
    ├── screens/
    │   ├── home_screen.dart
    │   ├── wallpapers_screen.dart
    │   ├── settings_screen.dart
    │   └── logs_screen.dart
    └── widgets/
        ├── wallpaper_grid.dart
        ├── quick_actions_card.dart
        ├── stats_card.dart
        └── add_wallpaper_dialog.dart
```

## Dependencies

### Core Dependencies
- `flutter_bloc`: State management
- `sqflite`: Local database
- `shared_preferences`: Settings storage
- `path_provider`: File system paths

### Image & Network
- `http` & `dio`: Network requests
- `image_picker`: Gallery access
- `cached_network_image`: Image caching
- `file_picker`: File selection

### Android Integration
- `flutter_wallpaper_manager`: Wallpaper setting
- `permission_handler`: Android permissions
- `local_auth`: Biometric authentication
- `workmanager`: Background tasks

### UI & Utilities
- `google_fonts`: Typography
- `icons_plus`: Additional icons
- `intl`: Internationalization
- `uuid`: Unique identifiers

## Usage

### Adding Wallpapers
1. **From Gallery**: Tap "Add from Gallery" to select images from device
2. **From URL**: Tap "Add from URL" and enter image URL to download
3. **Privacy Setting**: Choose public or private categorization

### Setting Wallpapers
1. **Manual**: Long-press any wallpaper to set as wallpaper or lockscreen
2. **Random**: Use quick actions to set random wallpapers
3. **Auto-Apply**: Enable in settings for automatic wallpaper changes

### Managing Privacy
- **Public Images**: Accessible without authentication
- **Private Images**: Require biometric authentication to view or use
- **Authentication**: Supports fingerprint, face unlock, and PIN

### Background Updates
- **Enable/Disable**: Toggle automatic wallpaper updates in settings
- **Interval**: Configure update frequency (hourly, daily, weekly)
- **Mode Selection**: Choose from all wallpapers or category-specific

### Logs & Monitoring
- **View Logs**: Access comprehensive app logs from the logs tab
- **Filter & Search**: Filter by category, level, date range, or search terms
- **Export**: Share or save log files for debugging

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues, feature requests, or questions:
- Create an issue on GitHub
- Check existing documentation
- Review the logs for debugging information

## Acknowledgments

- Flutter team for the excellent framework
- Package maintainers for the dependencies used
- Material Design team for design guidelines
