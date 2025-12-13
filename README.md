# Hyatt Restaurant Table Management System

A Flutter application for managing restaurant tables, reservations, and guest assignments with real-time status tracking and reporting capabilities.

## Version Information

- **App Version**: 1.0.0+1
- **Flutter SDK**: Latest stable version
- **Dart SDK**: ^3.8.1

## Features

### Table Management
- **Table Status Tracking**: Monitor tables in three states:
  - **Available**: Empty tables ready for assignment
  - **Reserved**: Tables with pending reservations
  - **Occupied**: Tables currently in use

### Breakfast Workflow
- **Pre-Breakfast Setup**:
  - Multi-select tables for categorization
  - Assign categories: VIP (green), Email (orange), Complain (yellow)
  - Visual color coding for easy identification
  
- **Breakfast Service**:
  - Start breakfast mode to enable table operations
  - Reserve tables with guest information
  - Assign reserved tables to guests
  - Track elapsed time for occupied tables
  - Monitor waiting time for reserved tables

### Filtering & Search
- **Status Filters** (available after breakfast starts):
  - Not Arrived: View all available tables
  - Waiting: View tables with pending reservations
  - Seated: View currently occupied tables
  
- **Search**: Quick search by table/room number

### Table Information
- Guest count (adults)
- Table number assignment
- Location type (Indoor/Outdoor)
- Elapsed time tracking
- Waiting time for reservations
- Bill amount tracking

### Data Persistence
- All table states are automatically saved locally
- Breakfast state and category assignments persist across app restarts
- Uses SharedPreferences for reliable data storage

### Reporting
- Access detailed reports and analytics
- View table utilization statistics

## Getting Started

### Prerequisites
- Flutter SDK (latest stable version)
- Dart SDK ^3.8.1 or higher
- Android Studio / VS Code with Flutter extensions
- Android/iOS emulator or physical device

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd hyatt
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the application:
```bash
flutter run
```

### Dependencies
- `shared_preferences`: Local data persistence
- `dotted_line`: UI component for dividers
- `device_preview`: Development tool for multi-device preview

## Usage Workflow

### Initial Setup
1. All tables start in "Available" (empty) state
2. Multi-select tables by tapping on them
3. Assign categories using the dropdown (VIP, Email, Complain)
4. Selected tables will be color-coded accordingly

### Starting Breakfast Service
1. Click "Start Breakfast" button
2. Filter tabs (Not Arrived, Waiting, Seated) will appear
3. Click on any table to open the management dialog

### Table Operations
- **Reserve**: Create a reservation with guest details
- **Assign**: Assign a reserved table to guests
- **Clear**: Reset a table to available status

### Resetting
- Click "Reset" button to clear all tables and categories
- Returns to initial multi-select state

## Project Structure

```
lib/
├── main.dart          # Main application file with table management logic
├── report_screen.dart # Reports and analytics screen
└── file.dart          # Additional utilities
```

## Technical Details

- **State Management**: Flutter StatefulWidget with setState
- **Data Storage**: SharedPreferences for local persistence
- **UI Framework**: Material Design 3
- **Responsive Design**: Adaptive layouts for mobile and tablet devices
- **Platform Support**: Android and iOS

## Development

### Debug Mode
- Device Preview is enabled in debug mode for testing on multiple screen sizes
- Use `flutter run` for development

### Release Mode
- Device Preview is automatically disabled
- Build release APK: `flutter build apk`
- Build release iOS: `flutter build ios`

## License

This project is proprietary software for Hyatt restaurant management.

## Support

For issues or questions, please contact the development team.
