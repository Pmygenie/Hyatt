# MyGenie Hostess - Restaurant Table Management System

A comprehensive Flutter application for managing restaurant tables, reservations, and guest assignments with real-time status tracking, multi-category support, dynamic table management, and advanced reporting capabilities.

## Version Information

- **App Name**: MyGenie Hostess
- **App Version**: 1.0.0+1
- **Flutter SDK**: Latest stable version
- **Dart SDK**: ^3.8.1

## Features

### Table Management
- **Table Status Tracking**: Monitor tables in three states:
  - **Available**: Empty tables ready for assignment
  - **Reserved**: Tables with pending reservations (waiting for guests)
  - **Occupied**: Tables currently in use

- **Dynamic Tables**: 
  - Add custom-named tables on the fly (e.g., "WC-1", "Table Smith")
  - Dynamic tables appear in a separate "NR" (Not Regular) section
  - Perfect for overflow situations when all regular tables are booked
  - Custom names are preserved across app restarts
  - Dynamic tables are automatically removed on reset/clear operations

### Multi-Category System
- **Multi-Select Categories**: A single table can have multiple categories simultaneously
  - **VIP** (Green dot): Premium guest tables
  - **Email** (Orange dot): Tables requiring email follow-up
  - **Complain** (Yellow dot): Tables with guest complaints
  
- **Visual Indicators**: 
  - Colored dots displayed vertically on the right side of each table card
  - Shows all applicable categories at a glance
  - Multiple dots appear side-by-side for tables with multiple categories

- **Category Selection UI**: 
  - Checkbox-based multi-select interface
  - Select multiple categories for selected tables at once
  - Responsive design for mobile and tablet

- **Category Filters**: 
  - Filter chips appear when breakfast starts
  - OR logic: Shows tables with ANY selected filter category
  - Filter by VIP, Email, or Complain
  - Multiple filters can be active simultaneously

### Breakfast Workflow
- **Pre-Breakfast Setup**:
  - Multi-select tables for categorization
  - Assign multiple categories per table
  - Visual color coding for easy identification
  
- **Breakfast Service**:
  - Start breakfast mode to enable table operations
  - Reserve tables with guest information (adults, children)
  - Assign reserved tables to guests
  - Track elapsed time for occupied tables
  - Monitor waiting time for reserved tables

- **Mandatory Comments**: 
  - When closing a waiting table, comments are required
  - Comments are displayed in read-only mode on occupied cards
  - Comment indicator icon shows when comments exist

### Filtering & Search
- **Status Filters** (available after breakfast starts):
  - **Not Arrived**: View all available tables
  - **Waiting**: View tables with pending reservations
  - **Seated**: View currently occupied tables
  
- **Advanced Search**:
  - Alphanumeric keyboard support
  - Search across multiple fields:
    - Table ID (e.g., "R#001", "WC-1")
    - Table number (assigned table number)
    - Comments (waiting table comments)
  - Case-insensitive partial matching
  - Expandable search bar on mobile devices
  - Search icon expands to full search bar on mobile

### Table Information
- **Guest Management**:
  - Track adults and children separately
  - Display total guest count (adults + children) on table cards
  - Guest count shown with person icon
  
- **Table Details**:
  - Table number assignment
  - Location type (Indoor/Outdoor)
  - Elapsed time tracking for occupied tables
  - Waiting time for reservations (real-time countdown)
  - Bill amount tracking
  - Comments for waiting tables (mandatory when closing)
  - Comment indicator icon on cards with comments

### Data Persistence
- **Automatic State Saving**:
  - All table states are automatically saved locally
  - Breakfast state and category assignments persist across app restarts
  - Multi-category assignments are preserved
  - Dynamic tables and their custom names are saved
  - Comments are persisted with table data
  - Active category filters are saved
  
- **Storage**: Uses SharedPreferences for reliable data storage
- **Data Recovery**: All data survives app restarts and device reboots

### Reporting & Analytics
- **Excel Reports**:
  - Export waiting time data to Excel format
  - Date range filtering
  - Day-wise and detailed reports
  - Reports saved to public Downloads folder (Android 8+)
  - Automatic file naming with current date
  - Easy access from device file manager

### Responsive Design
- **Mobile Optimized**:
  - Expandable search bar (icon → full search)
  - Responsive filter chips with proper spacing
  - Adaptive layouts for different screen sizes
  - Touch-friendly interface elements
  
- **Tablet & Desktop**:
  - Optimized grid layouts
  - Enhanced spacing and typography
  - Landscape orientation support

### App Branding
- **Custom App Icon**: Uses `assets/app_logo.png`
- **App Label**: "MyGenie Hostess" (displayed in app launcher)
- **Theme**: Material Design 3 with green primary color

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
- `permission_handler`: File system permissions (Android)
- `excel`: Excel report generation
- `path_provider`: File system paths
- `open_file`: Open generated files

## Usage Workflow

### Initial Setup
1. All tables start in "Available" (empty) state
2. Multi-select tables by tapping on them (blue highlight indicates selection)
3. Assign categories using checkboxes (VIP, Email, Complain)
4. Multiple categories can be assigned to the same table
5. Selected tables will show colored dots for assigned categories
6. Selection clears automatically after category assignment

### Starting Breakfast Service
1. Click "Start Breakfast" toggle button
2. Filter tabs (Not Arrived, Waiting, Seated) will appear
3. Category filter chips will appear below the tabs
4. Click on any table to open the management dialog

### Table Operations
- **Reserve**: 
  - Create a reservation with guest details (adults, children)
  - Add table number and location type
  - Add comments (optional at reservation, mandatory when closing)
  - Table moves to "Waiting" status
  - Waiting time countdown starts automatically

- **Assign**: 
  - Assign a reserved table to guests
  - Table moves to "Occupied" status
  - Elapsed time tracking starts
  - Comments from reservation are preserved (read-only)

- **Clear**: 
  - Reset a table to available status
  - Clears all data including comments
  - Dynamic tables are removed on clear

- **Close** (for Waiting tables):
  - Requires mandatory comments before closing
  - Comments explain why the reservation was cancelled
  - Table returns to available status

### Dynamic Tables
1. After breakfast starts, scroll to bottom of "Not Arrived" section
2. Click "Add Extra Table" button
3. Enter custom table name (e.g., "WC-1", "Table Smith")
4. If left blank, defaults to "WC-1", "WC-2", etc.
5. Dynamic table appears in "NR" section
6. All operations (Reserve, Assign, Clear) work the same as regular tables
7. Dynamic tables persist across app restarts with their custom names
8. Dynamic tables are removed on reset or clear operations

### Search Functionality
1. Click search icon (mobile) or use search bar (tablet/desktop)
2. Type any part of:
   - Table ID (e.g., "R#001", "WC-1")
   - Table number (if assigned)
   - Comments (if any)
3. Results filter in real-time
4. Search is case-insensitive and supports partial matching

### Category Filtering
1. After breakfast starts, category filter chips appear
2. Click filter chips to show tables with that category
3. Multiple filters can be active (OR logic)
4. Tables matching ANY active filter are shown
5. Click again to deactivate filter

### Resetting
- Click "Reset" button to clear all tables and categories
- Returns to initial multi-select state
- All dynamic tables are removed
- All comments are cleared
- Waiting time data in reports is preserved

## Project Structure

```
lib/
├── main.dart          # Main application file with table management logic
├── report_screen.dart # Reports and analytics screen
├── excel_report.dart  # Excel export functionality
└── file.dart          # Additional utilities
```

## Technical Details

- **State Management**: Flutter StatefulWidget with setState
- **Data Storage**: SharedPreferences for local persistence
- **Data Structure**: 
  - `Map<String, Set<String>>` for multi-category assignments
  - JSON serialization for complex data structures
- **UI Framework**: Material Design 3
- **Responsive Design**: 
  - Adaptive layouts for mobile, tablet, and desktop
  - MediaQuery-based responsive sizing
  - Orientation-aware layouts
- **Platform Support**: 
  - Android (8.0+)
  - iOS
  - Windows (development)
- **File System**: 
  - Android: Public Downloads folder (compatible with Android 8-13+)
  - Uses permission_handler for storage access
  - Hybrid approach for different Android versions

## Android Permissions

The app requires the following permissions (Android):
- `WRITE_EXTERNAL_STORAGE`: For saving reports to Downloads folder (Android 8-9)
- `MANAGE_EXTERNAL_STORAGE`: For full storage access (Android 11+)
- `READ_EXTERNAL_STORAGE`: For reading files (Android 8-9)

Permissions are requested automatically when needed.

## Development

### Debug Mode
- Device Preview is enabled in debug mode for testing on multiple screen sizes
- Use `flutter run` for development
- Hot reload supported for rapid development

### Release Mode
- Device Preview is automatically disabled
- Build release APK: `flutter build apk`
- Build release iOS: `flutter build ios`
- Build release Windows: `flutter build windows`

### App Icon Generation
- App icon is configured in `pubspec.yaml`
- Run `flutter pub run flutter_launcher_icons` to generate icons
- Icon source: `assets/app_logo.png`

## Known Issues & Limitations

- **Performance**: Large number of tables may cause occasional frame drops due to timer updates
  - Timer updates every second for all tables
  - Consider optimizing with ValueNotifier or StreamBuilder for future versions
  
- **Keyboard Warning**: Windows platform may show keyboard assertion warnings
  - This is a Flutter framework issue, not app-specific
  - Does not affect functionality
  - Can be safely ignored

## License

This project is proprietary software for MyGenie Hostess restaurant management.

## Support

For issues or questions, please contact the development team.

## Changelog

### Version 1.0.0+1
- ✅ Multi-category support (VIP, Email, Complain)
- ✅ Visual category indicators (colored dots)
- ✅ Dynamic table management (NR section)
- ✅ Mandatory comments for waiting tables
- ✅ Comment indicators on table cards
- ✅ Total guest count display (adults + children)
- ✅ Advanced search (all fields)
- ✅ Alphanumeric keyboard for search
- ✅ Expandable mobile search
- ✅ Category filters with OR logic
- ✅ Report export to Downloads folder
- ✅ Custom app icon and branding
- ✅ Responsive design improvements
- ✅ Data persistence for all features
