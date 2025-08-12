# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview
This is a Flutter mobile application project called "socal_traintime" - a Southern California Metrolink train time tracking app similar to the MTA TrainTime app. The app provides real-time train schedules, trip saving functionality, and notification alerts for Metrolink services.

## Development Environment
- **Flutter Version**: 3.32.8 (stable channel)
- **Dart Version**: 3.8.1
- **Platform Support**: Android, iOS, macOS, Linux, Windows, Web
- **IDE**: Compatible with VS Code, Android Studio

## Essential Commands

### Development
```bash
# Run the app in debug mode
flutter run

# Run on specific platform
flutter run -d chrome        # Web
flutter run -d macos         # macOS
flutter run -d ios           # iOS (requires Xcode setup)
flutter run -d android       # Android (requires Android SDK)

# Hot reload during development
# Press 'r' in terminal while app is running
# Press 'R' for hot restart
```

### Building
```bash
# Build for release
flutter build apk           # Android APK
flutter build ios           # iOS (requires Xcode)
flutter build web           # Web
flutter build macos         # macOS
flutter build windows       # Windows
flutter build linux         # Linux

# Build for development/debug
flutter build apk --debug
```

### Testing and Quality
```bash
# Run all tests
flutter test

# Run analyzer (linting)
flutter analyze

# Format code
dart format .

# Get dependencies
flutter pub get

# Upgrade dependencies
flutter pub upgrade

# Check for outdated packages
flutter pub outdated
```

### Environment Setup
```bash
# Check Flutter installation and setup
flutter doctor

# Check for detailed diagnostics
flutter doctor -v
```

## Project Structure

### Core Architecture
- **Entry Point**: `lib/main.dart` - Contains the main app initialization and basic MaterialApp setup
- **Dependencies**: Minimal Flutter setup with `flutter_lints` for code analysis
- **Linting**: Uses `package:flutter_lints/flutter.yaml` configuration via `analysis_options.yaml`

### Platform-Specific Code
- `android/` - Android-specific configuration and native code
- `ios/` - iOS-specific configuration and native code
- `macos/` - macOS-specific configuration and native code
- `linux/` - Linux-specific configuration and native code
- `windows/` - Windows-specific configuration and native code
- `web/` - Web-specific assets and configuration

### Key Configuration Files
- `pubspec.yaml` - Flutter dependencies and project configuration
- `analysis_options.yaml` - Dart/Flutter linting rules (uses flutter_lints)

### Architecture Overview
- **State Management**: Provider pattern for reactive UI updates
- **Data Models**: Station, Trip, SavedTrip with JSON serialization
- **Services**: 
  - `MetrolinkService` - API integration (currently sample data)
  - `StorageService` - Local data persistence  
  - `NotificationService` - Local push notifications
- **Providers**:
  - `TripProvider` - Trip search and station management
  - `SavedTripsProvider` - Saved trip management
- **Key Screens**:
  - `TripSearchScreen` - Main search interface
  - `SavedTripsScreen` - Manage saved trips
- **UI Components**:
  - `StationSelector` - Station picker with search
  - `TripCard` - Individual trip display with real-time data
  - `SavedTripCard` - Saved trip management

## Development Notes

### Current Implementation Status
- ✅ Station selection UI with search functionality  
- ✅ Real-time trip listings with scheduled vs actual arrival times
- ✅ Trip saving and management system
- ✅ Local notification system for trip alerts
- ✅ Modern Material Design UI matching train app patterns
- ✅ Core architecture with Provider state management
- ✅ Local storage with SharedPreferences
- 🔄 Uses sample data (real Metrolink API integration pending)

### Platform Requirements
- **Android**: Android SDK setup required (`flutter doctor` shows missing Android SDK)
- **iOS/macOS**: Xcode 16.4+ required, CocoaPods needs update to 1.16.2+
- **Web**: Chrome available and working
- **Desktop**: VS Code and Android Studio configured

### Next Development Steps
1. **Real API Integration**: Replace sample data in `MetrolinkService` with actual Metrolink GTFS-RT API calls
2. **API Key Management**: Implement secure API key storage and request handling  
3. **Enhanced Features**: Add trip history, delay notifications, route maps
4. **Testing**: Add unit and widget tests for core functionality
5. **Performance**: Implement caching for station data and trip results

### Recommended Development Flow
1. Use `flutter run` for development with hot reload
2. Run `flutter analyze` before committing changes
3. Use `dart format .` to maintain consistent code formatting
4. Run `flutter test` to execute test suite
5. Use `flutter build` commands for release builds

### Real API Integration Notes
- Metrolink GTFS-RT endpoints require API key (see MetrolinkService comments)
- Static GTFS data available at: https://metrolinktrains.com/globalassets/about/gtfs/gtfs.zip  
- Real-time feeds: trips, vehicles, alerts (Protocol Buffer format)
- Update `_sampleStations` with real GTFS static data parsing