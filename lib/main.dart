import 'dart:convert';

import 'package:dotted_line/dotted_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_preview/device_preview.dart';
import 'report_screen.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: !kReleaseMode, // Only enable in debug mode
      builder: (context) => const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green, useMaterial3: true),
      home: const RestaurantHomePage(),
      // Device Preview configuration
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
    );
  }
}

enum TableStatus { available, occupied, reserved }

class Table {
  final String id;
  TableStatus status;
  int? guests;
  int? items;
  String? elapsedTime;
  String? billAmount;
  String? reservationTime;
  DateTime? occupiedTime;
  String? tableNumber;
  DateTime? waitingStartTime;
  String? waitingTime;
  int? adult;
  int? children;
  String? locationType; // "indoor" or "outdoor"
  String? comments; // Waiting comments
  bool isDynamic; // Flag for dynamically added tables

  Table({
    required this.id,
    required this.status,
    this.guests,
    this.items,
    this.elapsedTime,
    this.billAmount,
    this.reservationTime,
    this.occupiedTime,
    this.tableNumber,
    this.waitingStartTime,
    this.waitingTime,
    this.adult,
    this.children,
    this.locationType,
    this.comments,
    this.isDynamic = false,
  });
}

class RestaurantHomePage extends StatefulWidget {
  const RestaurantHomePage({super.key});

  @override
  State<RestaurantHomePage> createState() => _RestaurantHomePageState();
}

class _RestaurantHomePageState extends State<RestaurantHomePage> {
  // String? selectedMode = 'Waiting';
  String? selectedMode;

  final TextEditingController _searchController = TextEditingController();

  // Multi-select and breakfast state
  bool _breakfastStarted = false;
  Set<String> _selectedTables = {};
  Map<String, Set<String>> _tableCategories =
      {}; // Multiple categories per table: 'vip', 'email', 'complain'
  Set<String> _activeCategoryFilters =
      {}; // Active category filters for filtering tables
  bool _isSearchExpanded = false; // Track if search is expanded on mobile

  // Helper function to format room ID: R1 -> R#001, R134 -> R#134
  String _formatRoomId(String roomId) {
    // Extract number from room ID (handles both R1 and R#001 formats)
    final numericPart = roomId.replaceAll(RegExp(r'[^0-9]'), '');
    final number = int.tryParse(numericPart) ?? 0;
    return 'R#${number.toString().padLeft(3, '0')}';
  }

  List<Table> tables = [
    // First section: R#001 to R#025
    Table(id: 'R#001', status: TableStatus.available),
    Table(id: 'R#002', status: TableStatus.available),
    Table(id: 'R#003', status: TableStatus.available),
    Table(id: 'R#004', status: TableStatus.available),
    Table(id: 'R#005', status: TableStatus.available),
    Table(id: 'R#006', status: TableStatus.available),
    Table(id: 'R#007', status: TableStatus.available),
    Table(id: 'R#008', status: TableStatus.available),
    Table(id: 'R#009', status: TableStatus.available),
    Table(id: 'R#010', status: TableStatus.available),
    Table(id: 'R#011', status: TableStatus.available),
    Table(id: 'R#012', status: TableStatus.available),
    Table(id: 'R#013', status: TableStatus.available),
    Table(id: 'R#014', status: TableStatus.available),
    Table(id: 'R#015', status: TableStatus.available),
    Table(id: 'R#016', status: TableStatus.available),
    Table(id: 'R#017', status: TableStatus.available),
    Table(id: 'R#018', status: TableStatus.available),
    Table(id: 'R#019', status: TableStatus.available),
    Table(id: 'R#020', status: TableStatus.available),
    Table(id: 'R#021', status: TableStatus.available),
    Table(id: 'R#022', status: TableStatus.available),
    Table(id: 'R#023', status: TableStatus.available),
    Table(id: 'R#024', status: TableStatus.available),
    Table(id: 'R#025', status: TableStatus.available),

    // Second section: R#104 to R#138
    Table(id: 'R#104', status: TableStatus.available),
    Table(id: 'R#105', status: TableStatus.available),
    Table(id: 'R#106', status: TableStatus.available),
    Table(id: 'R#107', status: TableStatus.available),
    Table(id: 'R#108', status: TableStatus.available),
    Table(id: 'R#109', status: TableStatus.available),
    Table(id: 'R#110', status: TableStatus.available),
    Table(id: 'R#111', status: TableStatus.available),
    Table(id: 'R#112', status: TableStatus.available),
    Table(id: 'R#113', status: TableStatus.available),
    Table(id: 'R#114', status: TableStatus.available),
    Table(id: 'R#115', status: TableStatus.available),
    Table(id: 'R#116', status: TableStatus.available),
    Table(id: 'R#117', status: TableStatus.available),
    Table(id: 'R#118', status: TableStatus.available),
    Table(id: 'R#119', status: TableStatus.available),
    Table(id: 'R#120', status: TableStatus.available),
    Table(id: 'R#121', status: TableStatus.available),
    Table(id: 'R#122', status: TableStatus.available),
    Table(id: 'R#123', status: TableStatus.available),
    Table(id: 'R#124', status: TableStatus.available),
    Table(id: 'R#125', status: TableStatus.available),
    Table(id: 'R#126', status: TableStatus.available),
    Table(id: 'R#127', status: TableStatus.available),
    Table(id: 'R#128', status: TableStatus.available),
    Table(id: 'R#129', status: TableStatus.available),
    Table(id: 'R#130', status: TableStatus.available),
    Table(id: 'R#131', status: TableStatus.available),
    Table(id: 'R#132', status: TableStatus.available),
    Table(id: 'R#133', status: TableStatus.available),
    Table(id: 'R#134', status: TableStatus.available),
    Table(id: 'R#135', status: TableStatus.available),
    Table(id: 'R#136', status: TableStatus.available),
    Table(id: 'R#137', status: TableStatus.available),
    Table(id: 'R#138', status: TableStatus.available),

    // Third section: R#203 to R#241
    Table(id: 'R#203', status: TableStatus.available),
    Table(id: 'R#204', status: TableStatus.available),
    Table(id: 'R#205', status: TableStatus.available),
    Table(id: 'R#206', status: TableStatus.available),
    Table(id: 'R#207', status: TableStatus.available),
    Table(id: 'R#208', status: TableStatus.available),
    Table(id: 'R#209', status: TableStatus.available),
    Table(id: 'R#210', status: TableStatus.available),
    Table(id: 'R#211', status: TableStatus.available),
    Table(id: 'R#212', status: TableStatus.available),
    Table(id: 'R#213', status: TableStatus.available),
    Table(id: 'R#214', status: TableStatus.available),
    Table(id: 'R#215', status: TableStatus.available),
    Table(id: 'R#216', status: TableStatus.available),
    Table(id: 'R#217', status: TableStatus.available),
    Table(id: 'R#218', status: TableStatus.available),
    Table(id: 'R#219', status: TableStatus.available),
    Table(id: 'R#220', status: TableStatus.available),
    Table(id: 'R#221', status: TableStatus.available),
    Table(id: 'R#222', status: TableStatus.available),
    Table(id: 'R#223', status: TableStatus.available),
    Table(id: 'R#224', status: TableStatus.available),
    Table(id: 'R#225', status: TableStatus.available),
    Table(id: 'R#226', status: TableStatus.available),
    Table(id: 'R#227', status: TableStatus.available),
    Table(id: 'R#228', status: TableStatus.available),
    Table(id: 'R#229', status: TableStatus.available),
    Table(id: 'R#230', status: TableStatus.available),
    Table(id: 'R#231', status: TableStatus.available),
    Table(id: 'R#232', status: TableStatus.available),
    Table(id: 'R#233', status: TableStatus.available),
    Table(id: 'R#234', status: TableStatus.available),
    Table(id: 'R#235', status: TableStatus.available),
    Table(id: 'R#236', status: TableStatus.available),
    Table(id: 'R#237', status: TableStatus.available),
    Table(id: 'R#238', status: TableStatus.available),
    Table(id: 'R#239', status: TableStatus.available),
    Table(id: 'R#240', status: TableStatus.available),
    Table(id: 'R#241', status: TableStatus.available),

    // Fourth section: R#301 to R#341
    Table(id: 'R#301', status: TableStatus.available),
    Table(id: 'R#302', status: TableStatus.available),
    Table(id: 'R#303', status: TableStatus.available),
    Table(id: 'R#304', status: TableStatus.available),
    Table(id: 'R#305', status: TableStatus.available),
    Table(id: 'R#306', status: TableStatus.available),
    Table(id: 'R#307', status: TableStatus.available),
    Table(id: 'R#308', status: TableStatus.available),
    Table(id: 'R#309', status: TableStatus.available),
    Table(id: 'R#310', status: TableStatus.available),
    Table(id: 'R#311', status: TableStatus.available),
    Table(id: 'R#312', status: TableStatus.available),
    Table(id: 'R#313', status: TableStatus.available),
    Table(id: 'R#314', status: TableStatus.available),
    Table(id: 'R#315', status: TableStatus.available),
    Table(id: 'R#316', status: TableStatus.available),
    Table(id: 'R#317', status: TableStatus.available),
    Table(id: 'R#318', status: TableStatus.available),
    Table(id: 'R#319', status: TableStatus.available),
    Table(id: 'R#320', status: TableStatus.available),
    Table(id: 'R#321', status: TableStatus.available),
    Table(id: 'R#322', status: TableStatus.available),
    Table(id: 'R#323', status: TableStatus.available),
    Table(id: 'R#324', status: TableStatus.available),
    Table(id: 'R#325', status: TableStatus.available),
    Table(id: 'R#326', status: TableStatus.available),
    Table(id: 'R#327', status: TableStatus.available),
    Table(id: 'R#328', status: TableStatus.available),
    Table(id: 'R#329', status: TableStatus.available),
    Table(id: 'R#330', status: TableStatus.available),
    Table(id: 'R#331', status: TableStatus.available),
    Table(id: 'R#332', status: TableStatus.available),
    Table(id: 'R#333', status: TableStatus.available),
    Table(id: 'R#334', status: TableStatus.available),
    Table(id: 'R#335', status: TableStatus.available),
    Table(id: 'R#336', status: TableStatus.available),
    Table(id: 'R#337', status: TableStatus.available),
    Table(id: 'R#338', status: TableStatus.available),
    Table(id: 'R#339', status: TableStatus.available),
    Table(id: 'R#340', status: TableStatus.available),
    Table(id: 'R#341', status: TableStatus.available),

    // Fifth section: R#403 to R#439
    Table(id: 'R#403', status: TableStatus.available),
    Table(id: 'R#404', status: TableStatus.available),
    Table(id: 'R#405', status: TableStatus.available),
    Table(id: 'R#406', status: TableStatus.available),
    Table(id: 'R#407', status: TableStatus.available),
    Table(id: 'R#408', status: TableStatus.available),
    Table(id: 'R#409', status: TableStatus.available),
    Table(id: 'R#410', status: TableStatus.available),
    Table(id: 'R#411', status: TableStatus.available),
    Table(id: 'R#412', status: TableStatus.available),
    Table(id: 'R#413', status: TableStatus.available),
    Table(id: 'R#414', status: TableStatus.available),
    Table(id: 'R#415', status: TableStatus.available),
    Table(id: 'R#416', status: TableStatus.available),
    Table(id: 'R#417', status: TableStatus.available),
    Table(id: 'R#418', status: TableStatus.available),
    Table(id: 'R#419', status: TableStatus.available),
    Table(id: 'R#420', status: TableStatus.available),
    Table(id: 'R#421', status: TableStatus.available),
    Table(id: 'R#422', status: TableStatus.available),
    Table(id: 'R#423', status: TableStatus.available),
    Table(id: 'R#424', status: TableStatus.available),
    Table(id: 'R#425', status: TableStatus.available),
    Table(id: 'R#426', status: TableStatus.available),
    Table(id: 'R#427', status: TableStatus.available),
    Table(id: 'R#428', status: TableStatus.available),
    Table(id: 'R#429', status: TableStatus.available),
    Table(id: 'R#430', status: TableStatus.available),
    Table(id: 'R#431', status: TableStatus.available),
    Table(id: 'R#432', status: TableStatus.available),
    Table(id: 'R#433', status: TableStatus.available),
    Table(id: 'R#434', status: TableStatus.available),
    Table(id: 'R#435', status: TableStatus.available),
    Table(id: 'R#436', status: TableStatus.available),
    Table(id: 'R#437', status: TableStatus.available),
    Table(id: 'R#438', status: TableStatus.available),
    Table(id: 'R#439', status: TableStatus.available),
  ];

  @override
  void initState() {
    super.initState();
    // Update elapsed time for occupied tables every minute
    _loadTableState(); // Load saved state
    _loadBreakfastState(); // Load breakfast state
    _migrateTableIds(); // Migrate old format IDs to new format
    _startTimer();
    _searchController.addListener(() {
      setState(() {}); // Rebuild when search text changes
    });
  }

  // Migrate old format IDs (R1, R2, etc.) to new format (R#001, R#002, etc.)
  void _migrateTableIds() {
    bool needsSave = false;
    setState(() {
      for (int i = 0; i < tables.length; i++) {
        // Skip dynamic tables - they should keep their custom names
        if (tables[i].isDynamic) continue;

        final oldId = tables[i].id;
        final newId = _formatRoomId(oldId);
        if (oldId != newId) {
          tables[i] = Table(
            id: newId,
            status: tables[i].status,
            guests: tables[i].guests,
            items: tables[i].items,
            elapsedTime: tables[i].elapsedTime,
            billAmount: tables[i].billAmount,
            reservationTime: tables[i].reservationTime,
            occupiedTime: tables[i].occupiedTime,
            tableNumber: tables[i].tableNumber,
            waitingStartTime: tables[i].waitingStartTime,
            waitingTime: tables[i].waitingTime,
            adult: tables[i].adult,
            children: tables[i].children,
            locationType: tables[i].locationType,
            comments: tables[i].comments,
            isDynamic: tables[i].isDynamic,
          );
          needsSave = true;
        }
      }
    });
    if (needsSave) {
      _saveTableState(); // Save migrated IDs
    }
  }

  Future<void> _saveWaitingTime(String tableId, int waitingSeconds) async {
    try {
      print('Saving waiting time for $tableId: $waitingSeconds seconds');
      final prefs = await SharedPreferences.getInstance();
      final key = 'waiting_time_$tableId';
      final now = DateTime.now();
      final timestamp = now
          .toIso8601String(); // Format: 2024-01-15T10:30:00.000Z

      // Read existing data
      final existingTimes = prefs.getStringList(key) ?? [];
      print('Existing sessions for $tableId: $existingTimes');

      // Add new session with timestamp: format "seconds|timestamp"
      existingTimes.add('$waitingSeconds|$timestamp');

      // Save back to SharedPreferences
      final success = await prefs.setStringList(key, existingTimes);
      print(
        'Save result for $tableId: $success, Total entries: ${existingTimes.length}',
      );

      // Verify the save
      final verify = prefs.getStringList(key) ?? [];
      print('Verified sessions for $tableId after save: $verify');
    } catch (e) {
      print('Error saving waiting time for $tableId: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Save table state to SharedPreferences
  Future<void> _saveTableState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> tableDataList = [];

      for (var table in tables) {
        Map<String, dynamic> tableData = {
          'id': table.id,
          'status': table.status.index, // 0=available, 1=occupied, 2=reserved
          'guests': table.guests,
          'items': table.items,
          'elapsedTime': table.elapsedTime,
          'billAmount': table.billAmount,
          'reservationTime': table.reservationTime,
          'occupiedTime': table.occupiedTime?.toIso8601String(),
          'tableNumber': table.tableNumber,
          'waitingStartTime': table.waitingStartTime?.toIso8601String(),
          'waitingTime': table.waitingTime,
          'adult': table.adult,
          'children': table.children,
          'locationType': table.locationType,
          'comments': table.comments,
          'isDynamic': table.isDynamic,
        };
        tableDataList.add(jsonEncode(tableData));
      }

      await prefs.setStringList('tables_state', tableDataList);
      print('Table state saved successfully');
    } catch (e) {
      print('Error saving table state: $e');
    }
  }

  // Load table state from SharedPreferences
  Future<void> _loadTableState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tableDataList = prefs.getStringList('tables_state');

      if (tableDataList != null && tableDataList.isNotEmpty) {
        setState(() {
          tables = tableDataList.map((jsonString) {
            Map<String, dynamic> data = jsonDecode(jsonString);

            // Preserve original ID for dynamic tables, format regular tables
            final loadedId = data['id'] as String;
            final isDynamic = data['isDynamic'] ?? false;
            final formattedId = isDynamic ? loadedId : _formatRoomId(loadedId);

            return Table(
              id: formattedId,
              status: TableStatus.values[data['status']],
              guests: data['guests'],
              items: data['items'],
              elapsedTime: data['elapsedTime'],
              billAmount: data['billAmount'],
              reservationTime: data['reservationTime'],
              occupiedTime: data['occupiedTime'] != null
                  ? DateTime.parse(data['occupiedTime'])
                  : null,
              tableNumber: data['tableNumber'],
              waitingStartTime: data['waitingStartTime'] != null
                  ? DateTime.parse(data['waitingStartTime'])
                  : null,
              waitingTime: data['waitingTime'],
              adult: data['adult'],
              children: data['children'],
              locationType: data['locationType'],
              comments: data['comments'],
              isDynamic: data['isDynamic'] ?? false,
            );
          }).toList();
        });
        print('Table state loaded successfully');
      }
    } catch (e) {
      print('Error loading table state: $e');
    }
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          for (var table in tables) {
            if (table.status == TableStatus.occupied &&
                table.occupiedTime != null) {
              final elapsed = DateTime.now().difference(table.occupiedTime!);
              final minutes = elapsed.inMinutes;
              table.elapsedTime = '$minutes Min';
            }
            if (table.status == TableStatus.reserved &&
                table.waitingStartTime != null) {
              final elapsed = DateTime.now().difference(
                table.waitingStartTime!,
              );
              final minutes = elapsed.inMinutes;
              final seconds = elapsed.inSeconds % 60;
              if (minutes > 0) {
                table.waitingTime = '$minutes Min ${seconds}s';
              } else {
                table.waitingTime = '${seconds}s';
              }
            }
          }
        });
        _startTimer(); // Continue timer
      }
    });
  }

  // Responsive helper functions
  // Update these responsive helper functions to handle tablets better
  double _getResponsiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    // Better scaling for tablets
    double scaleFactor;
    if (isLandscape) {
      scaleFactor = (screenWidth / 1920).clamp(0.5, 1.2);
    } else {
      // Tablet-specific handling
      if (screenWidth >= 600 && screenWidth < 900) {
        scaleFactor = 1.0; // Fixed scale for small tablets
      } else if (screenWidth >= 900 && screenWidth < 1200) {
        scaleFactor = 1.1; // Slightly larger for medium tablets
      } else if (screenWidth >= 1200) {
        scaleFactor = 1.2; // Large tablets/desktop
      } else {
        scaleFactor = (screenWidth / 428).clamp(0.7, 1.0); // Mobile
      }
    }

    return (baseSize * scaleFactor).clamp(8.0, baseSize * 2.0);
  }

  double _getResponsiveIconSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    double scaleFactor;
    if (isLandscape) {
      scaleFactor = (screenWidth / 1920).clamp(0.5, 1.2);
    } else {
      // Tablet-specific handling
      if (screenWidth >= 600 && screenWidth < 900) {
        scaleFactor = 1.0;
      } else if (screenWidth >= 900 && screenWidth < 1200) {
        scaleFactor = 1.1;
      } else if (screenWidth >= 1200) {
        scaleFactor = 1.2;
      } else {
        scaleFactor = (screenWidth / 428).clamp(0.7, 1.0);
      }
    }

    return (baseSize * scaleFactor).clamp(12.0, baseSize * 2.0);
  }

  double _getResponsivePadding(BuildContext context, double basePadding) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    double scaleFactor;
    if (isLandscape) {
      scaleFactor = (screenWidth / 1920).clamp(0.5, 1.2);
    } else {
      // Tablet-specific handling
      if (screenWidth >= 600 && screenWidth < 900) {
        scaleFactor = 1.0;
      } else if (screenWidth >= 900 && screenWidth < 1200) {
        scaleFactor = 1.1;
      } else if (screenWidth >= 1200) {
        scaleFactor = 1.2;
      } else {
        scaleFactor = (screenWidth / 428).clamp(0.7, 1.0);
      }
    }

    return (basePadding * scaleFactor).clamp(4.0, basePadding * 2.0);
  }

  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    if (isLandscape) {
      // Landscape mode
      if (screenWidth < 600) return 4;
      if (screenWidth < 900) return 6;
      if (screenWidth < 1200) return 8;
      if (screenWidth < 1600) return 10;
      if (screenWidth < 2000) return 12;
      return 14;
    } else {
      // Portrait mode
      if (screenWidth < 360) return 2; // Small phones
      if (screenWidth < 480) return 3; // Medium phones
      if (screenWidth < 600) return 4; // Large phones
      if (screenWidth < 840) return 5; // Small tablets
      if (screenWidth < 1200) return 6; // Tablets
      return 7; // Large tablets
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final isMobilePortrait = !isLandscape && screenWidth < 600;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: _buildAppBar(),
      body: GestureDetector(
        onTap: () {
          // Close search when tapping outside (only on mobile when expanded)
          if (isMobilePortrait && _isSearchExpanded) {
            setState(() {
              _isSearchExpanded = false;
            });
            FocusScope.of(context).unfocus();
          }
        },
        child: Column(
          children: [
            // Show tabs below appbar in portrait mode on mobile (only when breakfast started)
            if (isMobilePortrait && _breakfastStarted) _buildTabsSection(),
            // Show category dropdown when tables are selected and breakfast hasn't started
            if (!_breakfastStarted && _selectedTables.isNotEmpty)
              _buildCategoryDropdown(),
            Expanded(child: _buildTableGrid()),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final isMobilePortrait = !isLandscape && screenWidth < 600;
    final isSmallScreen = screenWidth < 600;
    final padding = _getResponsivePadding(context, 16);
    final fontSize = _getResponsiveFontSize(context, 16);
    final smallFontSize = _getResponsiveFontSize(context, 14);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: padding * 0.5,
      ),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Selected: ${_selectedTables.length}',
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: padding * 0.5),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey, width: 1),
              borderRadius: BorderRadius.circular(4),
            ),
            padding: EdgeInsets.all(padding * 0.5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Categories:',
                  style: TextStyle(
                    fontSize: smallFontSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: padding * 0.5),
                isSmallScreen
                    ? Wrap(
                        spacing: isMobilePortrait
                            ? padding * 0.25
                            : padding * 0.5,
                        runSpacing: isMobilePortrait
                            ? padding * 0.25
                            : padding * 0.5,
                        children: [
                          _buildCategoryCheckbox(
                            'vip',
                            Colors.green,
                            'VIP',
                            smallFontSize,
                          ),
                          _buildCategoryCheckbox(
                            'email',
                            Colors.orange,
                            'Email',
                            smallFontSize,
                          ),
                          _buildCategoryCheckbox(
                            'complain',
                            Colors.yellow,
                            'Complain',
                            smallFontSize,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          // VIP Checkbox
                          Expanded(
                            child: _buildCategoryCheckbox(
                              'vip',
                              Colors.green,
                              'VIP',
                              smallFontSize,
                            ),
                          ),
                          // Email Checkbox
                          Expanded(
                            child: _buildCategoryCheckbox(
                              'email',
                              Colors.orange,
                              'Email',
                              smallFontSize,
                            ),
                          ),
                          // Complain Checkbox
                          Expanded(
                            child: _buildCategoryCheckbox(
                              'complain',
                              Colors.yellow,
                              'Complain',
                              smallFontSize,
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCheckbox(
    String category,
    Color color,
    String label,
    double fontSize,
  ) {
    return CheckboxListTile(
      activeColor: Colors.deepOrangeAccent,
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: fontSize),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      value: _selectedTables.isEmpty
          ? false
          : _selectedTables.isNotEmpty &&
                _selectedTables.every(
                  (tableId) => (_tableCategories[tableId] ?? <String>{})
                      .contains(category),
                ),
      tristate: true,
      onChanged: _selectedTables.isEmpty
          ? null
          : (bool? value) {
              setState(() {
                for (var tableId in _selectedTables) {
                  _tableCategories.putIfAbsent(tableId, () => <String>{});
                  if (value == true) {
                    _tableCategories[tableId]!.add(category);
                  } else {
                    _tableCategories[tableId]!.remove(category);
                  }
                  // Remove empty sets
                  if (_tableCategories[tableId]!.isEmpty) {
                    _tableCategories.remove(tableId);
                  }
                }
                // Clear selection after assigning categories
                _selectedTables.clear();
              });
              _saveBreakfastState();
            },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final isMobilePortrait = !isLandscape && screenWidth < 600;

    // Better breakpoints
    final isTinyScreen = screenWidth < 380;
    final isSmallTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeTablet = screenWidth >= 900;

    // Adaptive sizing
    final iconSize = isTinyScreen
        ? 16.0
        : (isSmallTablet ? 22.0 : 24.0); // Increased
    final padding = isTinyScreen
        ? 4.0
        : (isSmallTablet ? 8.0 : 10.0); // Increased
    final iconButtonSize = isTinyScreen
        ? 28.0
        : (isSmallTablet ? 42.0 : 46.0); // Increased significantly

    // Search width calculation
    final searchWidth = isTinyScreen ? 70.0 : (isSmallTablet ? 180.0 : 220.0);

    return AppBar(
      backgroundColor: Colors.white,
      toolbarHeight: 56,
      leadingWidth: iconButtonSize + (padding * 2),
      titleSpacing: isTinyScreen ? 4 : 8,
      leading: Container(
        margin: EdgeInsets.all(padding),
        // decoration: BoxDecoration(
        //   color: Colors.green,
        //   borderRadius: BorderRadius.circular(8),
        // ),
        child: Image.asset(
          'assets/app_logo.png',
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Icon(Icons.person, color: Colors.white, size: iconSize);
          },
        ),
      ),
      title: !isMobilePortrait && _breakfastStarted
          ? SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildResponsiveTabs(
                    screenWidth,
                    isTinyScreen,
                    isSmallTablet,
                    isLargeTablet,
                  ),
                ],
              ),
            )
          : null,
      actions: [
        // Mobile: Expandable search, Desktop: Regular search
        if (isMobilePortrait)
          _buildMobileSearch(isTinyScreen, iconSize, iconButtonSize, padding)
        else
          _buildDesktopSearch(
            isTinyScreen,
            searchWidth,
            iconSize,
            iconButtonSize,
            padding,
          ),

        // Only show other elements when search is not expanded (mobile) or always (desktop)
        if (!isMobilePortrait || !_isSearchExpanded) ...[
          // Category filter chips (only when breakfast started) - hide on mobile since they're shown below tabs
          if (_breakfastStarted && !isMobilePortrait)
            _buildCategoryFilterChipsForAppBar(),

          // Report button
          Container(
            margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
            width: iconButtonSize + 2,
            height: iconButtonSize + 2,
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(6),
            ),
            child: IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ReportScreen()),
                );
              },
              icon: Icon(
                Icons.bar_chart,
                color: Colors.white,
                size: iconSize * 0.9,
              ),
              padding: EdgeInsets.zero,
              splashRadius: 20,
            ),
          ),
          // Start Breakfast / Reset button
          Container(
            margin: EdgeInsets.only(right: padding, left: padding * 0.5),
            constraints: BoxConstraints(
              minWidth: isTinyScreen ? 40 : 80,
              maxWidth: isTinyScreen ? 50 : 100,
            ),
            height: iconButtonSize,
            child: ElevatedButton(
              onPressed: () {
                if (_breakfastStarted) {
                  _showResetConfirmation();
                } else {
                  _startBreakfast();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _breakfastStarted ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
                // padding: EdgeInsets.symmetric(horizontal:_breakfastStarted ?  0 : padding * 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                minimumSize: Size(0, 0),
              ),
              child: Text(
                _breakfastStarted ? 'Reset' : 'Start', // Start Breakfast
                style: TextStyle(
                  fontSize: isTinyScreen ? 10 : 12,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResponsiveTabs(
    double screenWidth,
    bool isTinyScreen,
    bool isSmallTablet,
    bool isLargeTablet,
  ) {
    // Calculate available space for tabs
    // Screen width minus leading, actions, and margins
    final reservedSpace = isTinyScreen ? 200 : (isSmallTablet ? 280 : 340);
    final availableWidth = screenWidth - reservedSpace;

    // Adaptive font and padding
    final tabFontSize = isTinyScreen ? 10.0 : (isSmallTablet ? 21.0 : 25.0);
    final tabHorizontalPadding = isTinyScreen
        ? 6.0
        : (isSmallTablet ? 10.0 : 14.0);
    final tabVerticalPadding = isTinyScreen ? 4.0 : (isSmallTablet ? 5.0 : 6.0);
    final tabSpacing = isTinyScreen ? 4.0 : (isSmallTablet ? 6.0 : 8.0);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: availableWidth),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAdaptiveModeButton(
              'Not Arrived',
              selectedMode == 'Not Arrived',
              tabHorizontalPadding,
              tabVerticalPadding,
              tabFontSize,
            ),
            SizedBox(width: tabSpacing),
            _buildAdaptiveModeButton(
              'Waiting',
              selectedMode == 'Waiting',
              tabHorizontalPadding,
              tabVerticalPadding,
              tabFontSize,
            ),
            SizedBox(width: tabSpacing),
            _buildAdaptiveModeButton(
              'Seated',
              selectedMode == 'Seated',
              tabHorizontalPadding,
              tabVerticalPadding,
              tabFontSize,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdaptiveModeButton(
    String label,
    bool isActive,
    double horizontalPadding,
    double verticalPadding,
    double fontSize,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          if (selectedMode == label) {
            selectedMode = null;
          } else {
            selectedMode = label;
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: isActive ? Colors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.w500,
            fontSize: fontSize,
          ),
          maxLines: 1,
          overflow: TextOverflow.clip,
        ),
      ),
    );
  }

  Widget _buildTabsSection() {
    final padding = _getResponsivePadding(context, 16);
    final verticalPadding = _getResponsivePadding(context, 12);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: padding,
            vertical: verticalPadding,
          ),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildModeButton('Not Arrived', selectedMode == 'Not Arrived'),
              SizedBox(width: padding * 0.5),
              _buildModeButton('Waiting', selectedMode == 'Waiting'),
              SizedBox(width: padding * 0.5),
              _buildModeButton('Seated', selectedMode == 'Seated'),
            ],
          ),
        ),
        if (_breakfastStarted) ...[
          SizedBox(height: padding * 0.75),
          _buildCategoryFilterChips(),
          Container(
            margin: EdgeInsets.only(top: padding * 0.75),
            child: DottedLine(
              dashColor: Colors.grey[400]!,
              dashLength: 5,
              dashGapLength: 3,
              lineThickness: 1,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileSearch(
    bool isTinyScreen,
    double iconSize,
    double iconButtonSize,
    double padding,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (!_isSearchExpanded) {
      // Show search icon when collapsed
      return Container(
        margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
        width: iconButtonSize + 2,
        height: iconButtonSize + 2,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.deepOrangeAccent, width: 1),
        ),
        child: IconButton(
          onPressed: () {
            setState(() {
              _isSearchExpanded = true;
            });
            // Focus on search field after expansion
            Future.delayed(Duration(milliseconds: 100), () {
              FocusScope.of(context).requestFocus(FocusNode());
            });
          },
          icon: Icon(
            Icons.search,
            color: Colors.deepOrangeAccent,
            size: iconSize * 0.85,
          ),
          padding: EdgeInsets.zero,
          splashRadius: 20,
        ),
      );
    } else {
      // Show expanded search bar - calculate available width
      // Account for leading icon, padding, and margins
      final availableWidth =
          screenWidth -
          (iconButtonSize + (padding * 2)) - // leading
          (padding * 2) - // margins
          20; // extra buffer
      return Container(
        margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
        width: availableWidth > 200 ? availableWidth : screenWidth * 0.7,
        height: iconButtonSize - 2,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.deepOrangeAccent, width: 1),
        ),
        child: TextField(
          controller: _searchController,
          autofocus: true,
          textAlign: TextAlign.start,
          keyboardType: TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-.,]')),
          ],
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: 'Search',
            hintStyle: TextStyle(fontSize: 11),
            prefixIcon: Icon(
              Icons.search,
              size: iconSize * 0.85,
              color: Colors.deepOrangeAccent,
            ),
            suffixIcon: IconButton(
              icon: Icon(Icons.close, size: iconSize * 0.85),
              onPressed: () {
                setState(() {
                  _isSearchExpanded = false;
                  _searchController.clear();
                });
                FocusScope.of(context).unfocus();
              },
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(
                minWidth: iconSize * 1.5,
                minHeight: iconButtonSize - 2,
              ),
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: iconSize * 1.8,
              minHeight: iconButtonSize - 2,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            isDense: true,
          ),
          style: TextStyle(fontSize: 12),
          onChanged: (value) => setState(() {}),
        ),
      );
    }
  }

  Widget _buildDesktopSearch(
    bool isTinyScreen,
    double searchWidth,
    double iconSize,
    double iconButtonSize,
    double padding,
  ) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
      constraints: BoxConstraints(
        maxWidth: searchWidth,
        minWidth: isTinyScreen ? 60 : 100,
      ),
      height: iconButtonSize - 2,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.deepOrangeAccent, width: 1),
      ),
      child: Center(
        child: TextField(
          controller: _searchController,
          textAlign: TextAlign.start,
          keyboardType: TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-.,]')),
          ],
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: isTinyScreen ? '' : 'Search',
            hintStyle: TextStyle(fontSize: 11),
            prefixIcon: Icon(
              Icons.search,
              size: iconSize * 0.85,
              color: Colors.deepOrangeAccent,
            ),
            prefixIconConstraints: BoxConstraints(
              minWidth: iconSize * 1.8,
              minHeight: iconButtonSize - 2,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            isDense: true,
          ),
          style: TextStyle(fontSize: 12),
          onChanged: (value) => setState(() {}),
        ),
      ),
    );
  }

  Widget _buildCategoryFilterChipsForAppBar() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final padding = _getResponsivePadding(context, 8);
    final fontSize = _getResponsiveFontSize(context, isSmallScreen ? 10 : 12);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
      child: Wrap(
        spacing: padding * 0.5,
        runSpacing: padding * 0.5,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(
            backgroundColor: Colors.white,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isSmallScreen ? 8 : 10,
                  height: isSmallScreen ? 8 : 10,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                // SizedBox(width: 4),
                // Flexible(
                //   child: Text(
                //     'VIP',
                //     style: TextStyle(fontSize: fontSize),
                //     overflow: TextOverflow.ellipsis,
                //   ),
                // ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 2 : 4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            selected: _activeCategoryFilters.contains('vip'),
            onSelected: (bool selected) {
              setState(() {
                if (selected) {
                  _activeCategoryFilters.add('vip');
                } else {
                  _activeCategoryFilters.remove('vip');
                }
              });
              _saveBreakfastState();
            },
            selectedColor: Colors.green.withOpacity(0.2),
            showCheckmark: false,
          ),
          FilterChip(
            backgroundColor: Colors.white,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isSmallScreen ? 8 : 10,
                  height: isSmallScreen ? 8 : 10,
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
                // SizedBox(width: 4),
                // Flexible(
                //   child: Text(
                //     'Email',
                //     style: TextStyle(fontSize: fontSize),
                //     overflow: TextOverflow.ellipsis,
                //   ),
                // ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 2 : 4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            selected: _activeCategoryFilters.contains('email'),
            onSelected: (bool selected) {
              setState(() {
                if (selected) {
                  _activeCategoryFilters.add('email');
                } else {
                  _activeCategoryFilters.remove('email');
                }
              });
              _saveBreakfastState();
            },
            selectedColor: Colors.orange.withOpacity(0.2),
            showCheckmark: false,
          ),
          FilterChip(
            backgroundColor: Colors.white,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isSmallScreen ? 8 : 10,
                  height: isSmallScreen ? 8 : 10,
                  decoration: BoxDecoration(
                    color: Colors.yellow,
                    shape: BoxShape.circle,
                  ),
                ),
                // SizedBox(width: 4),
                // Flexible(
                //   child: Text(
                //     'Complain',
                //     style: TextStyle(fontSize: fontSize),
                //     overflow: TextOverflow.ellipsis,
                //   ),
                // ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 2 : 4),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            selected: _activeCategoryFilters.contains('complain'),
            onSelected: (bool selected) {
              setState(() {
                if (selected) {
                  _activeCategoryFilters.add('complain');
                } else {
                  _activeCategoryFilters.remove('complain');
                }
              });
              _saveBreakfastState();
            },
            selectedColor: Colors.yellow.withOpacity(0.2),
            showCheckmark: false,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilterChips() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final padding = _getResponsivePadding(context, 8);
    final fontSize = _getResponsiveFontSize(context, isSmallScreen ? 10 : 12);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: padding * 0.5,
        vertical: padding * 0.25,
      ),
      child: Center(
        child: Wrap(
          spacing: padding * 0.5,
          runSpacing: padding * 0.5,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              backgroundColor: Colors.white,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: isSmallScreen ? 6 : 8,
                    height: isSmallScreen ? 6 : 8,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'VIP',
                      style: TextStyle(fontSize: fontSize),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 4 : 8),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              selected: _activeCategoryFilters.contains('vip'),
              onSelected: (bool selected) {
                setState(() {
                  if (selected) {
                    _activeCategoryFilters.add('vip');
                  } else {
                    _activeCategoryFilters.remove('vip');
                  }
                });
                _saveBreakfastState();
              },
              selectedColor: Colors.green.withOpacity(0.2),
              showCheckmark: false,
            ),
            FilterChip(
              backgroundColor: Colors.white,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: isSmallScreen ? 6 : 8,
                    height: isSmallScreen ? 6 : 8,
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Email',
                      style: TextStyle(fontSize: fontSize),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 4 : 8),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              selected: _activeCategoryFilters.contains('email'),
              onSelected: (bool selected) {
                setState(() {
                  if (selected) {
                    _activeCategoryFilters.add('email');
                  } else {
                    _activeCategoryFilters.remove('email');
                  }
                });
                _saveBreakfastState();
              },
              selectedColor: Colors.orange.withOpacity(0.2),
              showCheckmark: false,
            ),
            FilterChip(
              backgroundColor: Colors.white,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: isSmallScreen ? 6 : 8,
                    height: isSmallScreen ? 6 : 8,
                    decoration: BoxDecoration(
                      color: Colors.yellow,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Complain',
                      style: TextStyle(fontSize: fontSize),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 4 : 8),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              selected: _activeCategoryFilters.contains('complain'),
              onSelected: (bool selected) {
                setState(() {
                  if (selected) {
                    _activeCategoryFilters.add('complain');
                  } else {
                    _activeCategoryFilters.remove('complain');
                  }
                });
                _saveBreakfastState();
              },
              selectedColor: Colors.yellow.withOpacity(0.2),
              showCheckmark: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeButton(String label, bool isActive) {
    final fontSize = _getResponsiveFontSize(context, 14);
    final horizontalPadding = _getResponsivePadding(context, 16);
    final verticalPadding = _getResponsivePadding(context, 8);

    return GestureDetector(
      onTap: () {
        setState(() {
          // If clicking on the already active tab, unselect it
          if (selectedMode == label) {
            selectedMode = null;
          } else {
            // Otherwise, select the clicked tab
            selectedMode = label;
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: isActive ? Colors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.w500,
            fontSize: fontSize,
          ),
        ),
      ),
    );
  }

  Widget _buildTableGrid() {
    // Filter tables based on selected mode
    List<Table> filteredTables = tables.where((table) {
      // Filter by status based on selected mode (if a mode is selected)
      if (selectedMode != null) {
        if (selectedMode == 'Not Arrived') {
          if (table.status != TableStatus.available) return false;
        } else if (selectedMode == 'Waiting') {
          if (table.status != TableStatus.reserved) return false;
        } else if (selectedMode == 'Seated') {
          if (table.status != TableStatus.occupied) return false;
        }
      }

      // Filter by search query (room ID)
      final searchQuery = _searchController.text.toLowerCase().trim();
      if (searchQuery.isNotEmpty) {
        // Normalize search query to match new format (R1 -> R#001)
        final normalizedSearch = _formatRoomId(searchQuery);
        final normalizedTableId = _formatRoomId(table.id);
        if (!normalizedTableId.toLowerCase().contains(
              normalizedSearch.toLowerCase(),
            ) &&
            !table.id.toLowerCase().contains(searchQuery)) {
          return false;
        }
      }

      // Filter by category filters (OR logic - show if table has ANY selected filter)
      if (_activeCategoryFilters.isNotEmpty && _breakfastStarted) {
        final tableCategories = _tableCategories[table.id] ?? <String>{};
        // Check if table has at least one of the active filter categories
        if (!_activeCategoryFilters.any(
          (filter) => tableCategories.contains(filter),
        )) {
          return false;
        }
      }

      return true;
    }).toList();

    // Separate regular and dynamic tables
    List<Table> regularTables = filteredTables
        .where((table) => !table.isDynamic)
        .toList();
    List<Table> dynamicTables = filteredTables
        .where((table) => table.isDynamic)
        .toList();

    // Helper function to extract numeric part from table ID
    int extractNumber(String id) {
      final numericPart = id.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(numericPart) ?? 0;
    }

    // Helper function to parse waiting time string to total seconds
    int parseWaitingTimeToSeconds(String? waitingTimeStr) {
      if (waitingTimeStr == null || waitingTimeStr.isEmpty) return 0;

      int totalSeconds = 0;

      // Parse minutes (e.g., "37 Min 22s" or "37 Min")
      final minuteMatch = RegExp(
        r'(\d+)\s*Min',
        caseSensitive: false,
      ).firstMatch(waitingTimeStr);
      if (minuteMatch != null) {
        totalSeconds += int.parse(minuteMatch.group(1)!) * 60;
      }

      // Parse seconds (e.g., "22s" or "37 Min 22s")
      final secondMatch = RegExp(
        r'(\d+)\s*s',
        caseSensitive: false,
      ).firstMatch(waitingTimeStr);
      if (secondMatch != null) {
        totalSeconds += int.parse(secondMatch.group(1)!);
      }

      // If no minutes or seconds found, try to parse as just seconds (e.g., "45s")
      if (minuteMatch == null && secondMatch == null) {
        final onlySeconds = int.tryParse(
          waitingTimeStr.replaceAll(RegExp(r'[^0-9]'), ''),
        );
        if (onlySeconds != null) {
          totalSeconds = onlySeconds;
        }
      }

      return totalSeconds;
    }

    // Sort regular tables based on selected mode
    if (selectedMode == 'Waiting') {
      // Sort by waiting time - longest waiting first
      regularTables.sort((a, b) {
        // Calculate waiting time in seconds for both tables
        int aSeconds = 0;
        int bSeconds = 0;

        // If waitingStartTime exists, calculate current waiting duration
        if (a.waitingStartTime != null) {
          final duration = DateTime.now().difference(a.waitingStartTime!);
          aSeconds = duration.inSeconds;
        } else if (a.waitingTime != null) {
          // Fallback to parsing waitingTime string
          aSeconds = parseWaitingTimeToSeconds(a.waitingTime);
        }

        if (b.waitingStartTime != null) {
          final duration = DateTime.now().difference(b.waitingStartTime!);
          bSeconds = duration.inSeconds;
        } else if (b.waitingTime != null) {
          // Fallback to parsing waitingTime string
          bSeconds = parseWaitingTimeToSeconds(b.waitingTime);
        }

        // Sort by seconds descending (longest waiting first)
        if (aSeconds != bSeconds) {
          return bSeconds.compareTo(aSeconds);
        }

        // If same waiting time, sort by ID
        return extractNumber(a.id).compareTo(extractNumber(b.id));
      });
    } else if (selectedMode == 'Not Arrived') {
      regularTables.sort((a, b) {
        return extractNumber(a.id).compareTo(extractNumber(b.id));
      });
    } else if (selectedMode == 'Seated') {
      regularTables.sort((a, b) {
        return extractNumber(a.id).compareTo(extractNumber(b.id));
      });
    } else {
      // When no mode is selected, sort by status: Empty first, then Reserved, then Occupied
      regularTables.sort((a, b) {
        // First, sort by status priority: available (0) < reserved (1) < occupied (2)
        int statusPriority(TableStatus status) {
          switch (status) {
            case TableStatus.available:
              return 0;
            case TableStatus.reserved:
              return 1;
            case TableStatus.occupied:
              return 2;
          }
        }

        final aPriority = statusPriority(a.status);
        final bPriority = statusPriority(b.status);

        if (aPriority != bPriority) {
          return aPriority.compareTo(bPriority);
        }

        // If same status, sort by ID
        return extractNumber(a.id).compareTo(extractNumber(b.id));
      });
    }

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final padding = _getResponsivePadding(context, 16);
    final spacing = _getResponsivePadding(context, 6);
    final crossAxisCount = _getCrossAxisCount(context);
    final childAspectRatio = isLandscape ? 1.0 : 0.85;
    // NEW: For Waiting/Seated, use a single GridView (vertical scroll, multiple rows) instead of horizontal ListView
    // This prevents tall single-row takeover and uses compact grid sizing
    if (selectedMode == 'Waiting') {
      if (filteredTables.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.all(padding),
        child: GridView.builder(
          shrinkWrap:
              true, // NEW: Allows it to fit in Expanded without full expansion
          physics:
              const NeverScrollableScrollPhysics(), // NEW: Handled by parent's scroll if needed
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount:
                crossAxisCount, // Reuse grid count for consistent sizing
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio:
                childAspectRatio, // Keeps cards compact (not overly tall)
          ),
          itemCount: filteredTables.length,
          itemBuilder: (context, index) {
            return _buildTableCard(filteredTables[index]);
          },
        ),
      );
    }

    // Group tables by section based on room number ranges
    List<List<Table>> sections = [
      [], // Section 1: R#001 to R#025
      [], // Section 2: R#104 to R#138
      [], // Section 3: R#203 to R#241
      [], // Section 4: R#301 to R#341
      [], // Section 5: R#403 to R#439
    ];

    for (var table in regularTables) {
      final numericPart = table.id.replaceAll(RegExp(r'[^0-9]'), '');
      final number = int.tryParse(numericPart) ?? 0;

      if (number >= 1 && number <= 25) {
        sections[0].add(table);
      } else if (number >= 104 && number <= 138) {
        sections[1].add(table);
      } else if (number >= 203 && number <= 241) {
        sections[2].add(table);
      } else if (number >= 301 && number <= 341) {
        sections[3].add(table);
      } else if (number >= 403 && number <= 439) {
        sections[4].add(table);
      }
    }

    // Build divider widget
    Widget buildDivider() {
      return Container(
        margin: EdgeInsets.symmetric(vertical: padding * 1.5),
        child: DottedLine(
          dashColor: Colors.grey[400]!,
          dashLength: 5,
          dashGapLength: 3,
          lineThickness: 1,
        ),
      );
    }

    // Build grid for a section
    Widget buildSectionGrid(List<Table> sectionTables) {
      if (sectionTables.isEmpty) return const SizedBox.shrink();

      // For Waiting and Seated tabs, use horizontal row layout
      if (selectedMode == 'Waiting') {
        // Calculate card dimensions exactly as GridView does
        final screenWidth = MediaQuery.of(context).size.width;
        final availableWidth = screenWidth - (padding * 2);
        final totalSpacing = spacing * (crossAxisCount - 1);
        final cardWidth = (availableWidth - totalSpacing) / crossAxisCount;
        final cardHeight = cardWidth / childAspectRatio;

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: cardHeight,
            minHeight: cardHeight,
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: sectionTables.length,
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  right: index < sectionTables.length - 1 ? spacing : 0,
                ),
                child: SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: _buildTableCard(sectionTables[index]),
                ),
              );
            },
          ),
        );
      }
      // For other tabs, use grid layout
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: sectionTables.length,
        itemBuilder: (context, index) {
          return _buildTableCard(sectionTables[index]);
        },
      );
    }

    // For Waiting and Seated tabs, show all tables in a single horizontal row
    if (selectedMode == 'Waiting') {
      // Calculate card dimensions
      final availableWidth = MediaQuery.of(context).size.width - (padding * 2);
      final totalSpacing = spacing * (crossAxisCount - 1);
      final cardWidth = (availableWidth - totalSpacing) / crossAxisCount;
      final cardHeight = cardWidth / childAspectRatio;

      return Padding(
        padding: EdgeInsets.all(padding),
        child: SizedBox(
          height: cardHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: filteredTables.length,
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  right: index < filteredTables.length - 1 ? spacing : 0,
                ),
                child: SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: _buildTableCard(filteredTables[index]),
                ),
              );
            },
          ),
        ),
      );
    }

    // For other tabs, use section-based grid layout
    return Padding(
      padding: EdgeInsets.all(padding),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Section 1: R#001 to R#025
            if (sections[0].isNotEmpty) ...[
              buildSectionGrid(sections[0]),
              if ((selectedMode == 'Not Arrived' || selectedMode == null) &&
                  (sections[1].isNotEmpty ||
                      sections[2].isNotEmpty ||
                      sections[3].isNotEmpty ||
                      sections[4].isNotEmpty))
                buildDivider(),
              if ((selectedMode == 'Waiting' || selectedMode == 'Seated') &&
                  (sections[1].isNotEmpty ||
                      sections[2].isNotEmpty ||
                      sections[3].isNotEmpty ||
                      sections[4].isNotEmpty))
                SizedBox(height: padding * 0.5),
            ],
            // Section 2: R#104 to R#138
            if (sections[1].isNotEmpty) ...[
              buildSectionGrid(sections[1]),
              if ((selectedMode == 'Not Arrived' || selectedMode == null) &&
                  (sections[2].isNotEmpty ||
                      sections[3].isNotEmpty ||
                      sections[4].isNotEmpty))
                buildDivider(),
              if ((selectedMode == 'Waiting' || selectedMode == 'Seated') &&
                  (sections[2].isNotEmpty ||
                      sections[3].isNotEmpty ||
                      sections[4].isNotEmpty))
                SizedBox(height: padding * 0.5),
            ],
            // Section 3: R#203 to R#241
            if (sections[2].isNotEmpty) ...[
              buildSectionGrid(sections[2]),
              if ((selectedMode == 'Not Arrived' || selectedMode == null) &&
                  (sections[3].isNotEmpty || sections[4].isNotEmpty))
                buildDivider(),
              if ((selectedMode == 'Waiting' || selectedMode == 'Seated') &&
                  (sections[3].isNotEmpty || sections[4].isNotEmpty))
                SizedBox(height: padding * 0.5),
            ],
            // Section 4: R#301 to R#341
            if (sections[3].isNotEmpty) ...[
              buildSectionGrid(sections[3]),
              if ((selectedMode == 'Not Arrived' || selectedMode == null) &&
                  sections[4].isNotEmpty)
                buildDivider(),
              if ((selectedMode == 'Waiting' || selectedMode == 'Seated') &&
                  sections[4].isNotEmpty)
                SizedBox(height: padding * 0.5),
            ],
            // Section 5: R#403 to R#439
            if (sections[4].isNotEmpty) buildSectionGrid(sections[4]),

            // Section 6: Dynamic Tables (NR)
            if (_breakfastStarted && dynamicTables.isNotEmpty) ...[
              // Divider above NR section (only no filter)
              if (selectedMode == null || selectedMode == 'Not Arrived')
                buildDivider(),
              // NR Section Header (only no filter)
              if (selectedMode == null)
                Text(
                  'NR',
                  style: TextStyle(
                    fontSize: _getResponsiveFontSize(context, 18),
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
              SizedBox(height: padding * 0.5),
              // Dynamic tables grid (always show when dynamic tables exist)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                // padding: EdgeInsets.symmetric(horizontal: padding),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  childAspectRatio: childAspectRatio,
                ),
                itemCount: dynamicTables.length,
                itemBuilder: (context, index) {
                  return _buildTableCard(dynamicTables[index]);
                },
              ),
            ],

            // Add Table Button (only visible in Not Arrived or no filter)
            if (_breakfastStarted && (selectedMode == null)) ...[
              // SizedBox(height: padding),
              // Divider above Add Table button
              buildDivider(),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: padding),
                child: _buildAddDynamicTableButton(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAddDynamicTableButton() {
    return GestureDetector(
      onTap: () => _showAddDynamicTableDialog(),
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade400, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_business_outlined, color: Colors.grey),
            Text(
              "Add Extra Table",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDynamicTableDialog() {
    TextEditingController nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text("Extra Table Name"),
        titleTextStyle: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        content: SizedBox(
          width: double.maxFinite, // Add this to fix layout issue
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dotted line divider
              DottedLine(
                dashColor: Colors.grey.shade400,
                dashLength: 5,
                dashGapLength: 3,
                lineThickness: 1,
              ),
              const SizedBox(height: 16),

              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: "Enter Table No. or Name (Default: WC)",
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel", style: TextStyle(color: Colors.black)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrangeAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () {
              String name = nameController.text.trim();
              if (name.isEmpty) {
                int wcCount =
                    tables.where((t) => t.id.startsWith("WC")).length + 1;
                name = "WC-$wcCount";
              }
              setState(() {
                tables.add(
                  Table(
                    id: name,
                    status: TableStatus.available,
                    isDynamic: true,
                  ),
                );
              });
              _saveTableState();
              Navigator.pop(context);
            },
            child: Text("Add", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildTableCard(Table table) {
    final bool isOccupied = table.status == TableStatus.occupied;
    final bool isReserved = table.status == TableStatus.reserved;
    final bool isAvailable = table.status == TableStatus.available;
    final cardPadding = _getResponsivePadding(context, 8);
    final smallPadding = _getResponsivePadding(context, 4);
    final iconSize = _getResponsiveIconSize(context, 14);
    final fontSize = _getResponsiveFontSize(context, 14);
    final smallFontSize = _getResponsiveFontSize(context, 11);
    final tinyFontSize = _getResponsiveFontSize(context, 9);
    final spacing = _getResponsivePadding(context, 8);
    final addButtonSize = _getResponsiveIconSize(context, 48);

    // Check if table is selected
    final isSelected = _selectedTables.contains(table.id);

    // Get categories for this table
    final tableCategories = _tableCategories[table.id] ?? <String>{};

    // Determine primary category color for border/background (use first category found)
    Color? categoryColor;
    if (tableCategories.contains('vip')) {
      categoryColor = Colors.green;
    } else if (tableCategories.contains('email')) {
      categoryColor = Colors.orange;
    } else if (tableCategories.contains('complain')) {
      categoryColor = Colors.yellow;
    }

    return GestureDetector(
      onTap: () {
        // If breakfast hasn't started and table is available, enable multi-select
        if (!_breakfastStarted && isAvailable) {
          setState(() {
            if (isSelected) {
              // Only remove from selection, keep the category
              _selectedTables.remove(table.id);
            } else {
              _selectedTables.add(table.id);
            }
          });
        } else if (_breakfastStarted) {
          // After breakfast starts, open dialog on click
          _showTableDialog(table);
        }
      },
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: categoryColor != null
                  ? categoryColor.withOpacity(0.2)
                  : (isSelected
                        ? Colors.blue.withOpacity(0.2)
                        : Colors.grey[100]),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? Colors.blue
                    : (categoryColor ?? Colors.grey[300]!),
                width: isSelected ? 3 : 2,
              ),
            ),
            child: isOccupied
                ? _buildOccupiedCard(
                    table,
                    cardPadding,
                    smallPadding,
                    iconSize,
                    fontSize,
                    smallFontSize,
                    tinyFontSize,
                    spacing,
                  )
                : isReserved
                ? _buildReservedCard(
                    table,
                    cardPadding,
                    smallPadding,
                    iconSize,
                    fontSize,
                    smallFontSize,
                    tinyFontSize,
                    spacing,
                  )
                : _buildAvailableCard(
                    table,
                    cardPadding,
                    smallPadding,
                    fontSize,
                    iconSize,
                    addButtonSize,
                    isSelected,
                  ),
          ),
          // Category dots on right side (vertical)
          if (tableCategories.isNotEmpty)
            Positioned(
              right: 9,
              top: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (tableCategories.contains('vip'))
                    Container(
                      margin: EdgeInsets.only(bottom: 2),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 0.5),
                      ),
                    ),
                  if (tableCategories.contains('email'))
                    Container(
                      margin: EdgeInsets.only(bottom: 2),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 0.5),
                      ),
                    ),
                  if (tableCategories.contains('complain'))
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.yellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 0.5),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Occupied table layout - Green theme
  Widget _buildOccupiedCard(
    Table table,
    double cardPadding,
    double smallPadding,
    double iconSize,
    double fontSize,
    double smallFontSize,
    double tinyFontSize,
    double spacing,
  ) {
    return Padding(
      padding: EdgeInsets.all(cardPadding),
      child: Column(
        children: [
          // Top row: Person icon+count (left) and Time (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Person icon and count - Always show
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.people, size: iconSize, color: Colors.grey[700]),
                  SizedBox(width: 3),
                  Text(
                    '${(table.adult ?? 0) + (table.children ?? 0)}',
                    style: TextStyle(
                      fontSize: smallFontSize,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[900],
                    ),
                  ),
                ],
              ),
              // Right: Elapsed time
              Text(
                table.elapsedTime ?? '',
                style: TextStyle(
                  fontSize: tinyFontSize,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          // Table Number - below person icon (with comment indicator if comment exists)
          if ((table.tableNumber != null && table.tableNumber!.isNotEmpty) ||
              (table.comments != null && table.comments!.isNotEmpty)) ...[
            SizedBox(height: smallPadding * 0.5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (table.tableNumber != null && table.tableNumber!.isNotEmpty)
                  Text(
                    table.tableNumber!,
                    style: TextStyle(
                      fontSize: tinyFontSize,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                // Comment indicator icon (only show if comment exists)
                if (table.comments != null && table.comments!.isNotEmpty)
                  Icon(
                    Icons.comment,
                    size: iconSize * 0.8,
                    color: Colors.grey[700],
                  ),
              ],
            ),
          ],

          // Location Type - below table number, centered
          if (table.locationType != null) ...[
            SizedBox(height: smallPadding * 0.5),
            Center(
              child: Text(
                table.locationType == 'indoor' ? 'IN' : 'OUT',
                style: TextStyle(
                  fontSize: tinyFontSize,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          // Center: Table ID badge
          Expanded(
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: cardPadding * 1.5,
                  vertical: smallPadding,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  table.id,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize,
                  ),
                ),
              ),
            ),
          ),

          // Bottom: Clear button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              // onPressed: () => _clearTable(table),
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[600],
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: smallPadding * 0.8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 0,
                minimumSize: Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Clear',
                style: TextStyle(
                  fontSize: smallFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reserved table layout - Yellow theme
  Widget _buildReservedCard(
    Table table,
    double cardPadding,
    double smallPadding,
    double iconSize,
    double fontSize,
    double smallFontSize,
    double tinyFontSize,
    double spacing,
  ) {
    return Padding(
      padding: EdgeInsets.all(cardPadding),
      child: Column(
        children: [
          // Top row: Person icon+count (left) and Waiting Time (right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Person icon and count - Always show
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.people, size: iconSize, color: Colors.grey[700]),
                  SizedBox(width: 3),
                  Text(
                    '${(table.adult ?? 0) + (table.children ?? 0)}',
                    style: TextStyle(
                      fontSize: smallFontSize,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[900],
                    ),
                  ),
                ],
              ),
              // Right: Waiting time
              Text(
                table.reservationTime ?? '0s',
                style: TextStyle(
                  fontSize: tinyFontSize,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          // Table Number - below person icon (with comment indicator if comment exists)
          if ((table.tableNumber != null && table.tableNumber!.isNotEmpty) ||
              (table.comments != null && table.comments!.isNotEmpty)) ...[
            SizedBox(height: smallPadding * 0.5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (table.tableNumber != null && table.tableNumber!.isNotEmpty)
                  Text(
                    table.tableNumber!,
                    style: TextStyle(
                      fontSize: tinyFontSize,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                // Comment indicator icon (only show if comment exists)
                if (table.comments != null && table.comments!.isNotEmpty)
                  Icon(
                    Icons.comment,
                    size: iconSize * 0.8,
                    color: Colors.grey[700],
                  ),
              ],
            ),
          ],

          // Location Type - below table number, centered
          if (table.locationType != null) ...[
            SizedBox(height: smallPadding * 0.5),
            Center(
              child: Text(
                table.locationType == 'indoor' ? 'IN' : 'OUT',
                style: TextStyle(
                  fontSize: tinyFontSize,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          // Center: Table ID badge
          Expanded(
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: cardPadding * 1.5,
                  vertical: smallPadding,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  table.id,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize,
                  ),
                ),
              ),
            ),
          ),

          Text(
            table.waitingTime ?? '0s',
            style: TextStyle(
              fontSize: fontSize,
              color: Colors.grey[700],
              fontWeight: FontWeight.bold,
            ),
          ),
          // Bottom: Waiting button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: smallPadding * 0.8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 0,
                minimumSize: Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Waiting',
                style: TextStyle(
                  fontSize: smallFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Available table - Centered layout
  Widget _buildAvailableCard(
    Table table,
    double cardPadding,
    double smallPadding,
    double fontSize,
    double iconSize,
    double addButtonSize,
    bool isSelected,
  ) {
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Table ID Badge - Centered
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: cardPadding * 1.5,
                  vertical: smallPadding,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  table.id,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize,
                  ),
                ),
              ),

              SizedBox(height: cardPadding),

              // Circular add button
              Container(
                width: addButtonSize,
                height: addButtonSize,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.3),
                      spreadRadius: 2,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.add,
                  color: Colors.white,
                  size: iconSize * 1.5,
                ),
              ),
            ],
          ),
        ),
        // Selection indicator
        if (isSelected)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check,
                color: Colors.white,
                size: iconSize * 0.8,
              ),
            ),
          ),
      ],
    );
  }

  void _clearTable(Table table) {
    setState(() {
      final index = tables.indexWhere((t) => t.id == table.id);
      if (index != -1) {
        tables[index] = Table(
          id: table.id,
          status: TableStatus.available,
          guests: null,
          items: null,
          elapsedTime: null,
          billAmount: null,
          reservationTime: null,
          occupiedTime: null,
          tableNumber: null,
          waitingStartTime: null,
          waitingTime: null,
          adult: null,
          children: null,
          locationType: null,
          comments: null,
        );
      }
    });
    _saveTableState(); // Save after clearing
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Reset All Tables'),
          titleTextStyle: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
          content: SizedBox(
            width: double.maxFinite, // Add this to fix layout issue
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dotted line divider
                DottedLine(
                  dashColor: Colors.grey.shade400,
                  dashLength: 5,
                  dashGapLength: 3,
                  lineThickness: 1,
                ),
                const SizedBox(height: 16),
                // Content text
                const Text(
                  'Are you sure you want to reset all tables to empty? This action cannot be undone.',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog on No
              },
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () {
                _resetAllTables();
                Navigator.of(context).pop(); // Close dialog after reset
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  void _startBreakfast() {
    setState(() {
      _breakfastStarted = true;
      _selectedTables.clear(); // Clear selections after starting
    });
    _saveBreakfastState();
  }

  void _resetAllTables() {
    setState(() {
      _breakfastStarted = false;
      _selectedTables.clear();
      _tableCategories.clear();
      _activeCategoryFilters.clear();
      // Remove all dynamic tables and reset regular tables
      tables.removeWhere((table) => table.isDynamic);
      for (int i = 0; i < tables.length; i++) {
        tables[i] = Table(
          id: tables[i].id,
          status: TableStatus.available,
          guests: null,
          items: null,
          elapsedTime: null,
          billAmount: null,
          reservationTime: null,
          occupiedTime: null,
          tableNumber: null,
          waitingStartTime: null,
          waitingTime: null,
          adult: null,
          children: null,
          locationType: null,
          comments: null,
          isDynamic: false,
        );
      }
    });
    _saveTableState(); // Save after clearing
    _saveBreakfastState();
  }

  Future<void> _saveBreakfastState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('breakfast_started', _breakfastStarted);
      await prefs.setStringList('selected_tables', _selectedTables.toList());
      await prefs.setStringList(
        'active_category_filters',
        _activeCategoryFilters.toList(),
      );

      // Save categories as JSON (convert Set<String> to List<String> for each table)
      final categoriesMap = <String, List<String>>{};
      _tableCategories.forEach((tableId, categories) {
        categoriesMap[tableId] = categories.toList();
      });
      final categoriesJson = jsonEncode(categoriesMap);
      await prefs.setString('table_categories', categoriesJson);
    } catch (e) {
      print('Error saving breakfast state: $e');
    }
  }

  Future<void> _loadBreakfastState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final breakfastStarted = prefs.getBool('breakfast_started') ?? false;
      final selectedList = prefs.getStringList('selected_tables') ?? [];
      final selectedTables = selectedList.toSet();
      final activeFiltersList =
          prefs.getStringList('active_category_filters') ?? [];
      final activeFilters = activeFiltersList.toSet();

      // Load categories from JSON (convert List<String> back to Set<String> for each table)
      Map<String, Set<String>> tableCategories = {};
      final categoriesJson = prefs.getString('table_categories');
      if (categoriesJson != null) {
        try {
          final categoriesMap = Map<String, dynamic>.from(
            jsonDecode(categoriesJson),
          );
          categoriesMap.forEach((tableId, categoriesList) {
            if (categoriesList is List) {
              // Handle new format: Map<String, List<String>>
              tableCategories[tableId] = (categoriesList)
                  .map((e) => e.toString())
                  .toSet();
            } else if (categoriesList is String) {
              // Handle old format: Map<String, String> - migrate to new format
              tableCategories[tableId] = {categoriesList};
            }
          });
        } catch (e) {
          print('Error parsing categories JSON: $e');
        }
      }

      // Update state in setState to trigger UI rebuild
      if (mounted) {
        setState(() {
          _breakfastStarted = breakfastStarted;
          _selectedTables = selectedTables;
          _tableCategories = tableCategories;
          _activeCategoryFilters = activeFilters;
        });
      }
    } catch (e) {
      print('Error loading breakfast state: $e');
    }
  }

  void _showTableDialog(Table table) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return _TableDialog(
          table: table,
          onUpdate: (updatedTable, wasReserved) async {
            final index = tables.indexWhere((t) => t.id == updatedTable.id);
            if (index != -1) {
              final oldTable = tables[index];
              // If table was reserved and is now being assigned, save waiting time
              if (wasReserved &&
                  oldTable.status == TableStatus.reserved &&
                  updatedTable.status == TableStatus.occupied &&
                  oldTable.waitingStartTime != null) {
                final waitingDuration = DateTime.now().difference(
                  oldTable.waitingStartTime!,
                );
                final waitingSeconds = waitingDuration.inSeconds;
                await _saveWaitingTime(updatedTable.id, waitingSeconds);
              }

              setState(() {
                // If dynamic table is being closed/cleared, remove it from the list
                if (updatedTable.isDynamic &&
                    updatedTable.status == TableStatus.available) {
                  tables.removeAt(index);
                } else {
                  // Create a new table instance to ensure proper state update
                  tables[index] = Table(
                    id: updatedTable.id,
                    status: updatedTable.status,
                    guests: updatedTable.guests,
                    items: updatedTable.items,
                    elapsedTime: updatedTable.elapsedTime,
                    billAmount: updatedTable.billAmount,
                    reservationTime: updatedTable.reservationTime,
                    occupiedTime: updatedTable.occupiedTime,
                    tableNumber: updatedTable.tableNumber,
                    waitingStartTime: updatedTable.waitingStartTime,
                    waitingTime: updatedTable.waitingTime,
                    adult: updatedTable.adult,
                    children: updatedTable.children,
                    locationType: updatedTable.locationType,
                    comments: updatedTable.comments,
                    isDynamic: updatedTable.isDynamic,
                  );
                }
              });
              _saveTableState(); // Save immediately after update
            }
          },
        );
      },
    );
  }

  Widget _buildBottomButtons(Table table) {
    final buttonFontSize = _getResponsiveFontSize(context, 6);
    final buttonPadding = _getResponsivePadding(context, 4);
    final iconSize = _getResponsiveIconSize(context, 14);
    final addButtonSize = _getResponsiveIconSize(context, 24);

    if (table.status == TableStatus.occupied) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => _clearTable(table),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: buttonPadding),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
            ),
            minimumSize: const Size(0, 0),
          ),
          child: Text(
            'Clear',
            style: TextStyle(
              fontSize: buttonFontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else if (table.status == TableStatus.reserved) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black87,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: buttonPadding),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
            ),
            minimumSize: const Size(0, 0),
          ),
          child: Text(
            'Waiting',
            style: TextStyle(
              fontSize: buttonFontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else {
      // Available table
      return Center(
        child: Container(
          width: addButtonSize,
          height: addButtonSize,
          decoration: const BoxDecoration(
            color: Colors.grey,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.add, color: Colors.white, size: iconSize),
        ),
      );
    }
  }
}

class _TableDialog extends StatefulWidget {
  final Table table;
  final Future<void> Function(Table, bool) onUpdate;

  const _TableDialog({required this.table, required this.onUpdate});

  @override
  State<_TableDialog> createState() => _TableDialogState();
}

class _TableDialogState extends State<_TableDialog> {
  late TextEditingController _personsController;
  late TextEditingController _tableNumberController;
  late TextEditingController _adultController;
  late TextEditingController _childrenController;
  late TextEditingController _commentController;
  late Table _currentTable;
  bool _showCommentError = false;
  String? _selectedLocation; // "indoor" or "outdoor" or null

  @override
  void initState() {
    super.initState();
    _currentTable = Table(
      id: widget.table.id,
      status: widget.table.status,
      guests: widget.table.guests,
      items: widget.table.items,
      elapsedTime: widget.table.elapsedTime,
      billAmount: widget.table.billAmount,
      reservationTime: widget.table.reservationTime,
      occupiedTime: widget.table.occupiedTime,
      tableNumber: widget.table.tableNumber,
      waitingStartTime: widget.table.waitingStartTime,
      waitingTime: widget.table.waitingTime,
      adult: widget.table.adult,
      children: widget.table.children,
      locationType: widget.table.locationType,
      comments: widget.table.comments,
      isDynamic: widget.table.isDynamic,
    );
    _selectedLocation = widget.table.locationType;
    _personsController = TextEditingController(
      text: widget.table.guests?.toString() ?? '',
    );
    _tableNumberController = TextEditingController(
      text: widget.table.tableNumber ?? '',
    );
    _adultController = TextEditingController(
      text: widget.table.adult?.toString() ?? '',
    );
    _childrenController = TextEditingController(
      text: widget.table.children?.toString() ?? '',
    );
    _commentController = TextEditingController(
      text: widget.table.comments ?? '',
    );
    // Add listener to clear error when user starts typing
    _commentController.addListener(() {
      if (_showCommentError && _commentController.text.trim().isNotEmpty) {
        setState(() {
          _showCommentError = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _personsController.dispose();
    _tableNumberController.dispose();
    _adultController.dispose();
    _childrenController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  // Responsive helper functions for dialog
  double _getDialogFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = (screenWidth / 428).clamp(0.8, 1.5);
    return baseSize * scaleFactor;
  }

  double _getDialogPadding(BuildContext context, double basePadding) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = (screenWidth / 428).clamp(0.8, 1.5);
    return basePadding * scaleFactor;
  }

  @override
  Widget build(BuildContext context) {
    final bool isEmpty = _currentTable.status == TableStatus.available;
    final bool isReserved = _currentTable.status == TableStatus.reserved;
    final bool isOccupied = _currentTable.status == TableStatus.occupied;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogPadding = _getDialogPadding(context, 24);
    final dialogSpacing = _getDialogPadding(context, 20);
    final fieldSpacing = _getDialogPadding(context, 16);
    final buttonSpacing = _getDialogPadding(context, 12);
    final titleFontSize = _getDialogFontSize(context, 20);
    final maxDialogWidth = screenWidth * 0.9;

    return Dialog(
      backgroundColor: Colors.grey[100], // Changed background color
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxDialogWidth),
        child: Padding(
          padding: EdgeInsets.all(dialogPadding),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Room name and close icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Room ${_currentTable.id}',
                      style: TextStyle(
                        fontSize: titleFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                      iconSize: _getDialogFontSize(context, 24),
                    ),
                  ],
                ),
                SizedBox(height: dialogSpacing * 0.5),
                // Dotted line divider
                DottedLine(
                  dashColor: Colors.grey[400]!,
                  dashLength: 5,
                  dashGapLength: 3,
                  lineThickness: 1,
                ),
                SizedBox(height: dialogSpacing),
                TextField(
                  controller: _tableNumberController,
                  style: TextStyle(fontSize: _getDialogFontSize(context, 16)),
                  decoration: InputDecoration(
                    labelText: 'Table Number',
                    labelStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    hintText: 'Enter table number',
                    hintStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(height: fieldSpacing),
                // TextField(
                //   controller: _personsController,
                //   style: TextStyle(fontSize: _getDialogFontSize(context, 16)),
                //   decoration: InputDecoration(
                //     labelText: 'Number of Guests',
                //     labelStyle: TextStyle(
                //       fontSize: _getDialogFontSize(context, 14),
                //       color: Colors.black,
                //     ),
                //     border: OutlineInputBorder(
                //       borderSide: BorderSide(color: Colors.black, width: 1),
                //     ),
                //     enabledBorder: OutlineInputBorder(
                //       borderSide: BorderSide(color: Colors.black, width: 1),
                //     ),
                //     focusedBorder: OutlineInputBorder(
                //       borderSide: BorderSide(color: Colors.black, width: 2),
                //     ),
                //     errorBorder: OutlineInputBorder(
                //       borderSide: BorderSide(color: Colors.black, width: 1),
                //     ),
                //     focusedErrorBorder: OutlineInputBorder(
                //       borderSide: BorderSide(color: Colors.black, width: 2),
                //     ),
                //     hintText: 'Enter number of guests',
                //     hintStyle: TextStyle(
                //       fontSize: _getDialogFontSize(context, 14),
                //       color: Colors.black,
                //     ),
                //   ),
                //   keyboardType: TextInputType.number,
                //   enabled: isEmpty || isReserved,
                // ),
                // SizedBox(height: fieldSpacing),
                TextField(
                  controller: _adultController,
                  style: TextStyle(fontSize: _getDialogFontSize(context, 16)),
                  decoration: InputDecoration(
                    labelText: 'Adult',
                    labelStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    hintText: 'Enter number of adults',
                    hintStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  enabled: isEmpty || isReserved,
                ),
                SizedBox(height: fieldSpacing),
                TextField(
                  controller: _childrenController,
                  style: TextStyle(fontSize: _getDialogFontSize(context, 16)),
                  decoration: InputDecoration(
                    labelText: 'Children',
                    labelStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 1),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.black, width: 2),
                    ),
                    hintText: 'Enter number of children',
                    hintStyle: TextStyle(
                      fontSize: _getDialogFontSize(context, 14),
                      color: Colors.black,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  enabled: isEmpty || isReserved,
                ),
                // Comments field (only for waiting and occupied tables)
                if (isOccupied || isReserved) ...[
                  SizedBox(height: fieldSpacing),
                  TextField(
                    controller: _commentController,
                    style: TextStyle(fontSize: _getDialogFontSize(context, 16)),
                    decoration: InputDecoration(
                      labelText: 'Comment',
                      errorText: _showCommentError
                          ? 'Please enter a comment before closing'
                          : null,
                      errorStyle: TextStyle(color: Colors.red, fontSize: 12),
                      labelStyle: TextStyle(
                        fontSize: _getDialogFontSize(context, 14),
                        color: Colors.black,
                      ),
                      border: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.black, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.black, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.black, width: 2),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red, width: 1),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.black, width: 2),
                      ),
                      hintText: 'e.g., No response after 3 calls',
                      hintStyle: TextStyle(
                        fontSize: _getDialogFontSize(context, 14),
                        color: Colors.grey,
                      ),
                      filled: isOccupied,
                      fillColor: isOccupied
                          ? Colors.grey[200]
                          : Colors.transparent,
                    ),
                    maxLines: 1,
                    enabled: isReserved, // Only editable for waiting tables
                  ),
                ],
                SizedBox(height: fieldSpacing),
                // Radio buttons for Indoor/Outdoor
                Row(
                  children: [
                    Text(
                      'Location:',
                      style: TextStyle(
                        fontSize: _getDialogFontSize(context, 14),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: fieldSpacing),
                    Radio<String>(
                      value: 'indoor',
                      groupValue: _selectedLocation,
                      onChanged: (String? value) {
                        setState(() {
                          _selectedLocation = value;
                        });
                      },
                    ),
                    Text(
                      'Indoor',
                      style: TextStyle(
                        fontSize: _getDialogFontSize(context, 14),
                      ),
                    ),
                    SizedBox(width: fieldSpacing),
                    Radio<String>(
                      value: 'outdoor',
                      groupValue: _selectedLocation,
                      onChanged: (String? value) {
                        setState(() {
                          _selectedLocation = value;
                        });
                      },
                    ),
                    Text(
                      'Outdoor',
                      style: TextStyle(
                        fontSize: _getDialogFontSize(context, 14),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: dialogSpacing * 1.2),
                if (isEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleReserve(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.yellow[700], // Changed to yellow
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Reserve',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: buttonSpacing),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleAssign(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green, // Already green
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Assign',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (isReserved) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleAssign(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green, // Already green
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Assign',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: buttonSpacing),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleClose(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Close',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (isOccupied) ...[
                  // Row(
                  //   children: [
                  //     Expanded(
                  //       child: ElevatedButton(
                  //         onPressed: () => _handleClose(),
                  //         style: ElevatedButton.styleFrom(
                  //           backgroundColor: Colors.red,
                  //           foregroundColor: Colors.white,
                  //           padding: EdgeInsets.symmetric(
                  //             vertical: _getDialogPadding(context, 12),
                  //           ),
                  //         ),
                  //         child: Text(
                  //           'Close',
                  //           style: TextStyle(
                  //             fontSize: _getDialogFontSize(context, 16),
                  //           ),
                  //         ),
                  //       ),
                  //     ),
                  //     SizedBox(width: buttonSpacing),
                  //     Expanded(
                  //       child: ElevatedButton(
                  //         onPressed: () => _handleClear(),
                  //         style: ElevatedButton.styleFrom(
                  //           backgroundColor: Colors.grey,
                  //           foregroundColor: Colors.white,
                  //           padding: EdgeInsets.symmetric(
                  //             vertical: _getDialogPadding(context, 12),
                  //           ),
                  //         ),
                  //         child: Text(
                  //           'Clear',
                  //           style: TextStyle(
                  //             fontSize: _getDialogFontSize(context, 16),
                  //           ),
                  //         ),
                  //       ),
                  //     ),
                  //   ],
                  // ),

                  // In TableDialogState class, replace the isOccupied section:
                  Row(
                    children: [
                      // Reserve Button - Move back to reserved state
                      Expanded(
                        child: ElevatedButton(
                          onPressed: handleReserveFromOccupied,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.yellow[700], // Yellow for reserve
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Reserve',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: buttonSpacing),

                      // Reassign Button - Keep occupied but reset
                      Expanded(
                        child: ElevatedButton(
                          onPressed: handleReassign,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green, // Green for reassign
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Reassign',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: buttonSpacing),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleClear(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              vertical: _getDialogPadding(context, 12),
                            ),
                          ),
                          child: Text(
                            'Clear',
                            style: TextStyle(
                              fontSize: _getDialogFontSize(context, 16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleReserve() async {
    final persons = int.tryParse(_personsController.text);
    final adult = int.tryParse(_adultController.text);
    final children = int.tryParse(_childrenController.text);
    setState(() {
      _currentTable.guests = persons;
      _currentTable.tableNumber = _tableNumberController.text.trim().isEmpty
          ? null
          : _tableNumberController.text.trim();
      _currentTable.adult = adult;
      _currentTable.children = children;
      _currentTable.locationType = _selectedLocation;
      _currentTable.status = TableStatus.reserved;
      _currentTable.reservationTime = _getCurrentTime();
      _currentTable.waitingStartTime = DateTime.now();
      _currentTable.waitingTime = '0s';
      _currentTable.comments = null; // Clear comments when reserving
    });
    await widget.onUpdate(_currentTable, false);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleAssign() async {
    final persons = int.tryParse(_personsController.text);
    final adult = int.tryParse(_adultController.text);
    final children = int.tryParse(_childrenController.text);
    final wasReserved = _currentTable.status == TableStatus.reserved;
    setState(() {
      _currentTable.guests = persons ?? _currentTable.guests;
      _currentTable.tableNumber = _tableNumberController.text.trim().isEmpty
          ? null
          : _tableNumberController.text.trim();
      _currentTable.adult = adult ?? _currentTable.adult;
      _currentTable.children = children ?? _currentTable.children;
      _currentTable.locationType =
          _selectedLocation ?? _currentTable.locationType;
      _currentTable.status = TableStatus.occupied;
      _currentTable.occupiedTime = DateTime.now();
      _currentTable.items = 0;
      _currentTable.elapsedTime = '0 Min';
      _currentTable.billAmount = '₹0';
      _currentTable.waitingStartTime = null;
      _currentTable.waitingTime = null;
      _currentTable.comments = _commentController.text.trim().isEmpty
          ? null
          : _commentController.text.trim();
    });
    await widget.onUpdate(_currentTable, wasReserved);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleClose() async {
    // Mandatory check only for Waiting (Reserved) tables
    if (_currentTable.status == TableStatus.reserved &&
        _commentController.text.trim().isEmpty) {
      setState(() {
        _showCommentError = true;
      });
      return; // Stop the closing process
    }
    setState(() {
      _currentTable.status = TableStatus.available;
      _currentTable.guests = null;
      _currentTable.items = null;
      _currentTable.elapsedTime = null;
      _currentTable.billAmount = null;
      _currentTable.reservationTime = null;
      _currentTable.occupiedTime = null;
      _currentTable.tableNumber = null;
      _currentTable.waitingStartTime = null;
      _currentTable.waitingTime = null;
      _currentTable.adult = null;
      _currentTable.children = null;
      _currentTable.locationType = null;
      _currentTable.comments = null;
    });
    await widget.onUpdate(_currentTable, false);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleClear() async {
    setState(() {
      _currentTable.status = TableStatus.available;
      _currentTable.guests = null;
      _currentTable.items = null;
      _currentTable.elapsedTime = null;
      _currentTable.billAmount = null;
      _currentTable.reservationTime = null;
      _currentTable.occupiedTime = null;
      _currentTable.tableNumber = null;
      _currentTable.waitingStartTime = null;
      _currentTable.waitingTime = null;
      _currentTable.adult = null;
      _currentTable.children = null;
      _currentTable.locationType = null;
      _currentTable.comments = null;
    });
    await widget.onUpdate(_currentTable, false);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // ✅ NEW: Reserve from Occupied - Move table back to reserved state
  void handleReserveFromOccupied() async {
    // Save the occupied waiting time before changing status
    if (_currentTable.occupiedTime != null) {
      final occupiedDuration = DateTime.now().difference(
        _currentTable.occupiedTime!,
      );
      final occupiedSeconds = occupiedDuration.inSeconds;

      // Save occupied session to waiting time history
      await saveWaitingTime(_currentTable.id, occupiedSeconds);
    }

    final persons = int.tryParse(_personsController.text);
    final adult = int.tryParse(_adultController.text);
    final children = int.tryParse(_childrenController.text);

    setState(() {
      _currentTable.guests = persons ?? _currentTable.guests;
      _currentTable.tableNumber = _tableNumberController.text.trim().isEmpty
          ? null
          : _tableNumberController.text.trim();
      _currentTable.adult = adult ?? _currentTable.adult;
      _currentTable.children = children ?? _currentTable.children;
      _currentTable.locationType =
          _selectedLocation ?? _currentTable.locationType;

      // Change status to reserved
      _currentTable.status = TableStatus.reserved;

      // Start new waiting time tracking
      _currentTable.waitingStartTime = DateTime.now();
      _currentTable.waitingTime = '0s';
      _currentTable.reservationTime = _getCurrentTime();

      // Clear occupied-specific fields
      _currentTable.occupiedTime = null;
      _currentTable.elapsedTime = null;
    });

    await widget.onUpdate(_currentTable, false);
    if (mounted) Navigator.of(context).pop();
  }

  // ✅ NEW: Reassign - Keep occupied but reset timing and allow guest update
  void handleReassign() async {
    // Save the previous occupied session to waiting time history
    if (_currentTable.occupiedTime != null) {
      final previousDuration = DateTime.now().difference(
        _currentTable.occupiedTime!,
      );
      final previousSeconds = previousDuration.inSeconds;

      // Save previous session
      await saveWaitingTime(_currentTable.id, previousSeconds);
    }

    final persons = int.tryParse(_personsController.text);
    final adult = int.tryParse(_adultController.text);
    final children = int.tryParse(_childrenController.text);

    setState(() {
      // Update guest information
      _currentTable.guests = persons ?? _currentTable.guests;
      _currentTable.tableNumber = _tableNumberController.text.trim().isEmpty
          ? null
          : _tableNumberController.text.trim();
      _currentTable.adult = adult ?? _currentTable.adult;
      _currentTable.children = children ?? _currentTable.children;
      _currentTable.locationType =
          _selectedLocation ?? _currentTable.locationType;

      // Reset occupied time to current time (new session)
      _currentTable.occupiedTime = DateTime.now();
      _currentTable.elapsedTime = '0 Min';

      // Keep status as occupied
      _currentTable.status = TableStatus.occupied;
    });

    await widget.onUpdate(_currentTable, false);
    if (mounted) Navigator.of(context).pop();
  }

  // ✅ ADD: Helper function to save waiting time
  Future<void> saveWaitingTime(String tableId, int waitingSeconds) async {
    try {
      print('Saving waiting time for $tableId: $waitingSeconds seconds');
      final prefs = await SharedPreferences.getInstance();
      final key = 'waitingtime_$tableId';
      final now = DateTime.now();
      final timestamp = now
          .toIso8601String(); // Format: 2024-01-15T10:30:00.000Z

      // Read existing data
      final existingTimes = prefs.getStringList(key) ?? [];
      print('Existing sessions for $tableId: $existingTimes');

      // Add new session with timestamp (format: "seconds:timestamp")
      existingTimes.add('$waitingSeconds:$timestamp');

      // Save back to SharedPreferences
      final success = await prefs.setStringList(key, existingTimes);
      print(
        'Save result for $tableId: $success, Total entries: ${existingTimes.length}',
      );

      // Verify the save
      final verify = prefs.getStringList(key) ?? [];
      print('Verified sessions for $tableId after save: $verify');
    } catch (e) {
      print('Error saving waiting time for $tableId: $e');
    }
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    int hour = now.hour;
    final period = hour >= 12 ? 'PM' : 'AM';
    if (hour == 0) {
      hour = 12;
    } else if (hour > 12) {
      hour = hour - 12;
    }
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }
}
