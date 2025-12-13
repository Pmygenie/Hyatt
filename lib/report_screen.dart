import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'excel_report.dart';

class WaitingTimeSession {
  final int seconds;
  final DateTime timestamp;

  WaitingTimeSession({required this.seconds, required this.timestamp});
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with SingleTickerProviderStateMixin {
  Map<String, List<WaitingTimeSession>> allWaitingTimes = {};
  Map<String, List<WaitingTimeSession>> filteredWaitingTimes = {};
  bool isLoading = true;
  DateTime fromDate = DateTime.now();
  DateTime toDate = DateTime.now();
  late TabController _tabController;

  // Day wise report variables
  DateTime dayWiseFromDate = DateTime.now();
  DateTime dayWiseToDate = DateTime.now();

  // Responsive helper functions
  double _getResponsiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final scaleFactor = isLandscape
        ? (screenWidth / 1920)
        : (screenWidth / 428);
    return (baseSize * scaleFactor).clamp(10.0, baseSize * 2.0);
  }

  double _getResponsiveIconSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final scaleFactor = isLandscape
        ? (screenWidth / 1920)
        : (screenWidth / 428);
    return (baseSize * scaleFactor).clamp(16.0, baseSize * 2.0);
  }

  double _getResponsivePadding(BuildContext context, double basePadding) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final scaleFactor = isLandscape
        ? (screenWidth / 1920)
        : (screenWidth / 428);
    return (basePadding * scaleFactor).clamp(4.0, basePadding * 2.0);
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _loadWaitingTimes();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWaitingTimes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys();
      final Map<String, List<WaitingTimeSession>> times = {};

      // Debug: Print all keys to see what's stored
      print('All SharedPreferences keys: $allKeys');

      for (var key in allKeys) {
        if (key.startsWith('waiting_time_')) {
          final tableId = key.replaceFirst('waiting_time_', '');
          final timeStrings = prefs.getStringList(key) ?? [];
          final List<WaitingTimeSession> sessions = [];

          for (var timeString in timeStrings) {
            // Handle both old format (just seconds) and new format (seconds|timestamp)
            if (timeString.contains('|')) {
              final parts = timeString.split('|');
              if (parts.length == 2) {
                final seconds = int.tryParse(parts[0]) ?? 0;
                final timestamp = DateTime.tryParse(parts[1]) ?? DateTime.now();
                if (seconds > 0) {
                  sessions.add(
                    WaitingTimeSession(seconds: seconds, timestamp: timestamp),
                  );
                }
              }
            } else {
              // Backward compatibility: old format without timestamp
              final seconds = int.tryParse(timeString) ?? 0;
              if (seconds > 0) {
                // Use current date for old data
                sessions.add(
                  WaitingTimeSession(
                    seconds: seconds,
                    timestamp: DateTime.now(),
                  ),
                );
              }
            }
          }

          print('Found waiting time for $tableId: ${sessions.length} sessions');

          // Ensure we merge sessions if somehow the same room has multiple keys
          if (sessions.isNotEmpty) {
            if (times.containsKey(tableId)) {
              // Merge with existing sessions (shouldn't happen, but safeguard)
              times[tableId] = [...times[tableId]!, ...sessions];
              print('Merged sessions for $tableId: ${times[tableId]!.length}');
            } else {
              times[tableId] = sessions;
            }
          }
        }
      }

      // Sort rooms by ID for consistent display
      final sortedTimes = Map.fromEntries(
        times.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      );

      print('Total waiting times loaded: ${sortedTimes.length}');
      for (var entry in sortedTimes.entries) {
        print('Room ${entry.key}: ${entry.value.length} sessions');
      }

      setState(() {
        allWaitingTimes = sortedTimes;
        _filterByDate();
        isLoading = false;
      });
    } catch (e) {
      print('Error loading waiting times: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterByDate() {
    final Map<String, List<WaitingTimeSession>> filtered = {};

    // Normalize dates to start of day for comparison
    final fromDateOnly = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final toDateOnly = DateTime(toDate.year, toDate.month, toDate.day);

    for (var entry in allWaitingTimes.entries) {
      final roomId = entry.key;
      final sessions = entry.value;

      // Filter sessions between fromDate and toDate (inclusive)
      final filteredSessions = sessions.where((session) {
        final sessionDate = DateTime(
          session.timestamp.year,
          session.timestamp.month,
          session.timestamp.day,
        );
        // Check if session date is between fromDate and toDate (inclusive)
        return !sessionDate.isBefore(fromDateOnly) &&
            !sessionDate.isAfter(toDateOnly);
      }).toList();

      if (filteredSessions.isNotEmpty) {
        filtered[roomId] = filteredSessions;
      }
    }

    setState(() {
      filteredWaitingTimes = filtered;
    });
  }

  Future<void> _selectFromDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: fromDate,
      firstDate: DateTime(2020),
      lastDate: toDate,
    );
    if (picked != null && picked != fromDate) {
      setState(() {
        fromDate = picked;
        // Ensure fromDate is not after toDate
        if (fromDate.isAfter(toDate)) {
          toDate = fromDate;
        }
      });
      _filterByDate();
    }
  }

  Future<void> _selectToDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: toDate,
      firstDate: fromDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != toDate) {
      setState(() {
        toDate = picked;
        // Ensure toDate is not before fromDate
        if (toDate.isBefore(fromDate)) {
          fromDate = toDate;
        }
      });
      _filterByDate();
    }
  }

  String _formatTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m ${secs}s';
    } else if (minutes > 0) {
      return '${minutes}m ${secs}s';
    } else {
      return '${secs}s';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  String _calculateDayAverage() {
    if (filteredWaitingTimes.isEmpty) {
      return '0s';
    }

    // Get all sessions for the selected day
    final allSessions = <WaitingTimeSession>[];
    for (var sessions in filteredWaitingTimes.values) {
      allSessions.addAll(sessions);
    }

    if (allSessions.isEmpty) {
      return '0s';
    }

    // Calculate total seconds
    final totalSeconds = allSessions.fold<int>(
      0,
      (sum, session) => sum + session.seconds,
    );

    // Calculate average
    final averageSeconds = totalSeconds ~/ allSessions.length;

    return _formatTime(averageSeconds);
  }

  String _calculateDayMax() {
    if (filteredWaitingTimes.isEmpty) {
      return '0s';
    }

    // Get all sessions for the selected day
    final allSessions = <WaitingTimeSession>[];
    for (var sessions in filteredWaitingTimes.values) {
      allSessions.addAll(sessions);
    }

    if (allSessions.isEmpty) {
      return '0s';
    }

    // Find maximum waiting time
    final maxSeconds = allSessions
        .map((session) => session.seconds)
        .reduce((a, b) => a > b ? a : b);

    return _formatTime(maxSeconds);
  }

  String _calculateDayMin() {
    if (filteredWaitingTimes.isEmpty) {
      return '0s';
    }

    // Get all sessions for the selected day
    final allSessions = <WaitingTimeSession>[];
    for (var sessions in filteredWaitingTimes.values) {
      allSessions.addAll(sessions);
    }

    if (allSessions.isEmpty) {
      return '0s';
    }

    // Find minimum waiting time
    final minSeconds = allSessions
        .map((session) => session.seconds)
        .reduce((a, b) => a < b ? a : b);

    return _formatTime(minSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final titleFontSize = _getResponsiveFontSize(context, 18);
    final tabFontSize = _getResponsiveFontSize(context, 14);
    final tabPadding = _getResponsivePadding(context, 16);
    final tabVerticalPadding = _getResponsivePadding(context, 8);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Waiting Time Report',
          style: TextStyle(fontSize: titleFontSize),
        ),
        titleSpacing: 0,

        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(56),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Get screen width for responsive behavior
              final screenWidth = MediaQuery.of(context).size.width;
              final isTablet = screenWidth >= 600;
              final isLargeTablet = screenWidth >= 900;

              // Responsive sizing based on screen width
              final horizontalPadding = isLargeTablet
                  ? 32.0
                  : (isTablet ? 20.0 : 12.0);
              final verticalPadding = isLargeTablet
                  ? 12.0
                  : (isTablet ? 10.0 : 8.0);
              final fontSize = isLargeTablet ? 16.0 : (isTablet ? 15.0 : 13.0);

              return TabBar(
                controller: _tabController,
                isScrollable: false,
                indicatorColor: Colors.transparent,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                labelPadding: EdgeInsets.symmetric(horizontal: 8),
                tabs: [
                  Tab(
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: verticalPadding,
                      ),
                      decoration: BoxDecoration(
                        color: _tabController.index == 0
                            ? Colors.orange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Current Date Report',
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Tab(
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: verticalPadding,
                      ),
                      decoration: BoxDecoration(
                        color: _tabController.index == 1
                            ? Colors.orange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Day Wise Report',
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildCurrentDateReport(), _buildDayWiseReport()],
      ),
    );
  }

  Widget _buildCurrentDateReport() {
    final padding = _getResponsivePadding(context, 16);
    final spacing = _getResponsivePadding(context, 12);
    final iconSize = _getResponsiveIconSize(context, 24);
    final fontSize = _getResponsiveFontSize(context, 13);
    final buttonFontSize = _getResponsiveFontSize(context, 14);

    return Column(
      children: [
        // Date range filter at the top
        Container(
          padding: EdgeInsets.only(
            right: padding,
            left: padding,
            top: padding,
            bottom: padding * 0.3,
          ),
          color: Colors.white,
          child: Column(
            children: [
              // Date pickers - always in same row
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: Colors.green,
                    size: iconSize,
                  ),
                  SizedBox(width: spacing),
                  Text(
                    'From:',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: spacing * 0.5),
                  Expanded(
                    child: InkWell(
                      onTap: _selectFromDate,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: padding * 0.75,
                          vertical: spacing * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '${fromDate.day}/${fromDate.month}/${fromDate.year}',
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey,
                              size: iconSize,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: padding * 0.5),
                  Text(
                    'To:',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: spacing * 0.5),
                  Expanded(
                    child: InkWell(
                      onTap: _selectToDate,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: padding * 0.75,
                          vertical: spacing * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '${toDate.day}/${toDate.month}/${toDate.year}',
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey,
                              size: iconSize,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing),
              // Quick action buttons
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Colors.grey[300]!, width: 1),
                    bottom: BorderSide(color: Colors.grey[300]!, width: 1),
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: padding,
                  // vertical: padding * 0.5,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          final now = DateTime.now();
                          fromDate = now;
                          toDate = now;
                        });
                        _filterByDate();
                      },
                      child: Text(
                        'Today',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: Colors.grey[400],
                      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          final now = DateTime.now();
                          toDate = now;
                          fromDate = now.subtract(const Duration(days: 6));
                        });
                        _filterByDate();
                      },
                      child: Text(
                        'Week',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: Colors.grey[400],
                      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
                    ),
                    TextButton.icon(
                      onPressed: _exportCurrentDateReportToExcel,
                      icon: Icon(
                        Icons.file_download_outlined,
                        color: Colors.blueAccent,
                        size: iconSize,
                      ),
                      label: Text(
                        'Download',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        // backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(
                          horizontal: padding,
                          vertical: padding * 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Report content
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredWaitingTimes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bar_chart, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No waiting time data available for selected date range',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          'Waiting time data is saved when a reserved table is assigned to occupied status.\n\nTo see data:\n1. Reserve an empty table\n2. Assign the reserved table\n3. The waiting time will be saved automatically',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadWaitingTimes,
                  child: ListView(
                    padding: EdgeInsets.all(padding),
                    children: [
                      // Summary Card
                      Card(
                        elevation: 2,
                        color: Colors.white,
                        child: Padding(
                          padding: EdgeInsets.all(padding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Summary',
                                style: TextStyle(
                                  fontSize: _getResponsiveFontSize(context, 20),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: spacing),
                              // Center the wrap widget
                              Center(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final screenWidth = constraints.maxWidth;
                                    final isSmall = screenWidth < 600;
                                    final isMedium =
                                        screenWidth >= 600 && screenWidth < 900;
                                    final isLarge = screenWidth >= 900;

                                    // Calculate responsive spacing
                                    double horizontalSpacing = isSmall
                                        ? 8
                                        : (isMedium ? 12 : 16);
                                    double verticalSpacing = isSmall
                                        ? 8
                                        : (isMedium ? 12 : 16);

                                    return Wrap(
                                      alignment: WrapAlignment.center,
                                      runAlignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: horizontalSpacing,
                                      runSpacing: verticalSpacing,
                                      children: [
                                        _buildSummaryItem(
                                          'Total Rooms',
                                          filteredWaitingTimes.length
                                              .toString(),
                                          Colors.blue,
                                        ),
                                        _buildSummaryItem(
                                          'Total Sessions',
                                          filteredWaitingTimes.values
                                              .fold<int>(
                                                0,
                                                (sum, list) =>
                                                    sum + list.length,
                                              )
                                              .toString(),
                                          Colors.orange,
                                        ),
                                        _buildSummaryItem(
                                          'Avg. Time',
                                          _calculateDayAverage(),
                                          Colors.green,
                                        ),
                                        _buildSummaryItem(
                                          'Max Time',
                                          _calculateDayMax(),
                                          Colors.red,
                                        ),
                                        _buildSummaryItem(
                                          'Min Time',
                                          _calculateDayMin(),
                                          Colors.purple,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: padding),
                      // Room Details
                      ...filteredWaitingTimes.entries.map((entry) {
                        final tableId = entry.key;
                        final sessions = entry.value;
                        // final totalSeconds = sessions.fold<int>(
                        //   0,
                        //   (sum, session) => sum + session.seconds,
                        // );
                        // final averageSeconds = totalSeconds ~/ sessions.length;

                        final cardPadding = _getResponsivePadding(context, 16);
                        final cardMargin = _getResponsivePadding(context, 12);
                        final iconSize = _getResponsiveIconSize(context, 50);
                        final titleFontSize = _getResponsiveFontSize(
                          context,
                          16,
                        );
                        final subtitleFontSize = _getResponsiveFontSize(
                          context,
                          14,
                        );
                        final badgeFontSize = _getResponsiveFontSize(
                          context,
                          14,
                        );

                        return Card(
                          elevation: 2,
                          color: Colors.white,
                          margin: EdgeInsets.only(bottom: cardMargin),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.symmetric(
                              horizontal: cardPadding,
                              vertical: cardPadding,
                            ),
                            childrenPadding: EdgeInsets.zero,
                            shape: const Border(),
                            collapsedShape: const Border(),
                            leading: Container(
                              width: iconSize,
                              height: iconSize,
                              decoration: BoxDecoration(
                                color: Color(0xFFFF7E27),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  tableId,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: badgeFontSize,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              'Room $tableId',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: titleFontSize,
                              ),
                            ),
                            subtitle: Text(
                              '${sessions.length} waiting session${sessions.length != 1 ? 's' : ''}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: subtitleFontSize,
                              ),
                            ),
                            children: [
                              Padding(
                                padding: EdgeInsets.all(cardPadding),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Individual Sessions:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: _getResponsiveFontSize(
                                          context,
                                          14,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: cardPadding * 0.5),
                                    ...sessions.asMap().entries.map((
                                      sessionEntry,
                                    ) {
                                      final index = sessionEntry.key;
                                      final session = sessionEntry.value;
                                      final timeStr = _formatTime(
                                        session.seconds,
                                      );
                                      final dateStr = _formatDateTime(
                                        session.timestamp,
                                      );
                                      final sessionFontSize =
                                          _getResponsiveFontSize(context, 14);
                                      final dateFontSize =
                                          _getResponsiveFontSize(context, 12);
                                      final sessionSpacing =
                                          _getResponsivePadding(context, 4);

                                      return Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: sessionSpacing,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Session ${index + 1}',
                                                    style: TextStyle(
                                                      color: Colors.grey[700],
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontSize: sessionFontSize,
                                                    ),
                                                  ),
                                                  Text(
                                                    dateStr,
                                                    style: TextStyle(
                                                      color: Colors.grey[500],
                                                      fontSize: dateFontSize,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              timeStr,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w500,
                                                fontSize: sessionFontSize,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildDayWiseReport() {
    // Group sessions by date
    final Map<DateTime, List<WaitingTimeSession>> dayWiseData = {};

    // Normalize dates to start of day for comparison
    final fromDateOnly = DateTime(
      dayWiseFromDate.year,
      dayWiseFromDate.month,
      dayWiseFromDate.day,
    );
    final toDateOnly = DateTime(
      dayWiseToDate.year,
      dayWiseToDate.month,
      dayWiseToDate.day,
    );

    for (var sessions in allWaitingTimes.values) {
      for (var session in sessions) {
        final sessionDate = DateTime(
          session.timestamp.year,
          session.timestamp.month,
          session.timestamp.day,
        );

        // Check if session date is within range
        if (!sessionDate.isBefore(fromDateOnly) &&
            !sessionDate.isAfter(toDateOnly)) {
          if (!dayWiseData.containsKey(sessionDate)) {
            dayWiseData[sessionDate] = [];
          }
          dayWiseData[sessionDate]!.add(session);
        }
      }
    }

    // Sort dates
    final sortedDates = dayWiseData.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    final padding = _getResponsivePadding(context, 16);
    final spacing = _getResponsivePadding(context, 12);
    final iconSize = _getResponsiveIconSize(context, 24);
    final fontSize = _getResponsiveFontSize(context, 13);
    final buttonFontSize = _getResponsiveFontSize(context, 14);

    return Column(
      children: [
        // Date range filter at the top
        Container(
          padding: EdgeInsets.all(padding),
          color: Colors.white,
          child: Column(
            children: [
              // Date pickers - always in same row
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: Colors.green,
                    size: iconSize,
                  ),
                  SizedBox(width: spacing),
                  Text(
                    'From:',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: spacing * 0.5),
                  Expanded(
                    child: InkWell(
                      onTap: _selectDayWiseFromDate,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: padding * 0.75,
                          vertical: spacing * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '${dayWiseFromDate.day}/${dayWiseFromDate.month}/${dayWiseFromDate.year}',
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey,
                              size: iconSize,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: padding * 0.5),
                  Text(
                    'To:',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: spacing * 0.5),
                  Expanded(
                    child: InkWell(
                      onTap: _selectDayWiseToDate,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: padding * 0.75,
                          vertical: spacing * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '${dayWiseToDate.day}/${dayWiseToDate.month}/${dayWiseToDate.year}',
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey,
                              size: iconSize,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing),
              // Quick action buttons
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Colors.grey[300]!, width: 1),
                    bottom: BorderSide(color: Colors.grey[300]!, width: 1),
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: padding,
                  // vertical: padding * 0.5,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          final now = DateTime.now();
                          dayWiseFromDate = now;
                          dayWiseToDate = now;
                        });
                      },
                      child: Text(
                        'Today',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: Colors.grey[400],
                      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          final now = DateTime.now();
                          dayWiseToDate = now;
                          dayWiseFromDate = now.subtract(
                            const Duration(days: 6),
                          );
                        });
                      },
                      child: Text(
                        'Week',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                    Container(
                      height: 24,
                      width: 1,
                      color: Colors.grey[400],
                      margin: EdgeInsets.symmetric(horizontal: padding * 0.5),
                    ),
                    TextButton.icon(
                      onPressed: _exportDayWiseReportToExcel,
                      icon: Icon(
                        Icons.file_download_outlined,
                        color: Colors.blueAccent,
                        size: iconSize,
                      ),
                      label: Text(
                        'Download',
                        style: TextStyle(
                          fontSize: buttonFontSize,
                          color: Colors.blueAccent,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        // backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(
                          horizontal: padding,
                          vertical: padding * 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Table content
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : sortedDates.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(padding),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.table_chart,
                          size: _getResponsiveIconSize(context, 64),
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: _getResponsivePadding(context, 16)),
                        Text(
                          'No waiting time data available for selected date range',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: _getResponsiveFontSize(context, 18),
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Container(
                  color: Colors.white,
                  padding: EdgeInsets.all(padding),
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: DataTable(
                        headingRowHeight: _getResponsivePadding(context, 56),
                        dataRowMinHeight: _getResponsivePadding(context, 48),
                        dataRowMaxHeight: _getResponsivePadding(context, 48),
                        headingRowColor: WidgetStateProperty.all(
                          Colors.grey[200]!,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        dividerThickness: 1,
                        columnSpacing: 8,
                        horizontalMargin: 12,
                        border: TableBorder(
                          horizontalInside: BorderSide(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                          verticalInside: BorderSide(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                        ),
                        columns: [
                          DataColumn(
                            label: Expanded(
                              child: Text(
                                'Rooms',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _getResponsiveFontSize(context, 14),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Expanded(
                              child: Text(
                                'Sessions',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _getResponsiveFontSize(context, 14),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Expanded(
                              child: Text(
                                'Avg Time',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _getResponsiveFontSize(context, 14),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Expanded(
                              child: Text(
                                'Max Time',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _getResponsiveFontSize(context, 14),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Expanded(
                              child: Text(
                                'Min Time',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _getResponsiveFontSize(context, 14),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                        rows: sortedDates.asMap().entries.map((entry) {
                          final index = entry.key;
                          final date = entry.value;
                          final sessions = dayWiseData[date]!;

                          // Get unique rooms for this day
                          final uniqueRooms = <String>{};
                          for (var roomEntry in allWaitingTimes.entries) {
                            for (var session in sessions) {
                              // Check if this room has this session by comparing timestamp and seconds
                              final roomSessions = roomEntry.value;
                              final hasSession = roomSessions.any(
                                (rs) =>
                                    rs.timestamp.year ==
                                        session.timestamp.year &&
                                    rs.timestamp.month ==
                                        session.timestamp.month &&
                                    rs.timestamp.day == session.timestamp.day &&
                                    rs.timestamp.hour ==
                                        session.timestamp.hour &&
                                    rs.timestamp.minute ==
                                        session.timestamp.minute &&
                                    rs.timestamp.second ==
                                        session.timestamp.second &&
                                    rs.seconds == session.seconds,
                              );
                              if (hasSession) {
                                uniqueRooms.add(roomEntry.key);
                                break;
                              }
                            }
                          }

                          final totalSeconds = sessions.fold<int>(
                            0,
                            (sum, session) => sum + session.seconds,
                          );
                          final averageSeconds =
                              totalSeconds ~/ sessions.length;
                          final maxSeconds = sessions
                              .map((s) => s.seconds)
                              .reduce((a, b) => a > b ? a : b);
                          final minSeconds = sessions
                              .map((s) => s.seconds)
                              .reduce((a, b) => a < b ? a : b);

                          final cellFontSize = _getResponsiveFontSize(
                            context,
                            14,
                          );

                          return DataRow(
                            color: WidgetStateProperty.all(
                              index % 2 == 0 ? Colors.white : Colors.grey[50],
                            ),
                            cells: [
                              DataCell(
                                Center(
                                  child: Text(
                                    uniqueRooms.length.toString(),
                                    style: TextStyle(
                                      fontSize: cellFontSize,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Center(
                                  child: Text(
                                    sessions.length.toString(),
                                    style: TextStyle(
                                      fontSize: cellFontSize,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Center(
                                  child: Text(
                                    _formatTime(averageSeconds),
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600,
                                      fontSize: cellFontSize,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Center(
                                  child: Text(
                                    _formatTime(maxSeconds),
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600,
                                      fontSize: cellFontSize,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Center(
                                  child: Text(
                                    _formatTime(minSeconds),
                                    style: TextStyle(
                                      color: Colors.purple,
                                      fontWeight: FontWeight.w600,
                                      fontSize: cellFontSize,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _selectDayWiseFromDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dayWiseFromDate,
      firstDate: DateTime(2020),
      lastDate: dayWiseToDate,
    );
    if (picked != null && picked != dayWiseFromDate) {
      setState(() {
        dayWiseFromDate = picked;
        if (dayWiseFromDate.isAfter(dayWiseToDate)) {
          dayWiseToDate = dayWiseFromDate;
        }
      });
    }
  }

  Future<void> _selectDayWiseToDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dayWiseToDate,
      firstDate: dayWiseFromDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != dayWiseToDate) {
      setState(() {
        dayWiseToDate = picked;
        if (dayWiseToDate.isBefore(dayWiseFromDate)) {
          dayWiseFromDate = dayWiseToDate;
        }
      });
    }
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmall = screenWidth < 600;
        final isMedium = screenWidth >= 600 && screenWidth < 900;

        // Responsive card width
        double cardWidth = isSmall ? 80 : (isMedium ? 100 : 120);
        double cardHeight = isSmall ? 80 : (isMedium ? 100 : 120);

        return Container(
          width: cardWidth,
          height: cardHeight,
          padding: EdgeInsets.all(isSmall ? 8 : 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: isSmall ? 24 : (isMedium ? 28 : 32),
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isSmall ? 10 : (isMedium ? 11 : 12),
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _exportCurrentDateReportToExcel() async {
    await exportCurrentDateReportToExcel(
      context: context,
      filteredWaitingTimes: filteredWaitingTimes,
      fromDate: fromDate,
    );
  }

  Future<void> _exportDayWiseReportToExcel() async {
    await exportDayWiseReportToExcel(
      context: context,
      allWaitingTimes: allWaitingTimes,
      dayWiseFromDate: dayWiseFromDate,
      dayWiseToDate: dayWiseToDate,
    );
  }

  // Widget _buildStatRow(String label, String value) {
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //     children: [
  //       Text(
  //         label,
  //         style: TextStyle(
  //           fontSize: 14,
  //           color: Colors.grey[700],
  //         ),
  //       ),
  //       Text(
  //         value,
  //         style: const TextStyle(
  //           fontSize: 16,
  //           fontWeight: FontWeight.bold,
  //           color: Colors.green,
  //         ),
  //       ),
  //     ],
  //   );
  // }
}
