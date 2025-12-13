import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'report_screen.dart';

// Helper function to format time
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

// Helper function to format date time
String _formatDateTime(DateTime dateTime) {
  final hour = dateTime.hour;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  final period = hour >= 12 ? 'PM' : 'AM';
  final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
  return '$displayHour:$minute $period';
}

// Generate Excel for Current Date Report
Future<void> exportCurrentDateReportToExcel({
  required BuildContext context,
  required Map<String, List<WaitingTimeSession>> filteredWaitingTimes,
  required DateTime fromDate,
}) async {
  try {
    var excel = Excel.createExcel();

    // Create Current Date Report (will be active sheet)
    Sheet sheetObject = excel['Current Date Report'];

    // Delete Sheet1 if it exists
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    // ✅ Row 1: Headers
    sheetObject.appendRow([
      TextCellValue('Room'),
      TextCellValue('Sessions'),
      TextCellValue('Average Time'),
      TextCellValue('Max Time'),
      TextCellValue('Min Time'),
    ]);

    // Sort rooms for consistent order
    final sortedRooms = filteredWaitingTimes.keys.toList()..sort();

    int currentRow = 1; // Start from row 1 (0-indexed)

    // ✅ Process each room
    for (var tableId in sortedRooms) {
      final sessions = filteredWaitingTimes[tableId]!;

      if (sessions.isEmpty) continue;

      // ✅ Add empty row BEFORE each room (gap)
      sheetObject.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
      ]);
      currentRow++; // Move to next row

      final totalSeconds = sessions.fold<int>(
        0,
        (sum, session) => sum + session.seconds,
      );
      final averageSeconds = totalSeconds ~/ sessions.length;
      final maxSeconds = sessions
          .map((s) => s.seconds)
          .reduce((a, b) => a > b ? a : b);
      final minSeconds = sessions
          .map((s) => s.seconds)
          .reduce((a, b) => a < b ? a : b);

      // ✅ Add room summary row
      sheetObject.appendRow([
        TextCellValue(tableId),
        TextCellValue(sessions.length.toString()),
        TextCellValue(_formatTime(averageSeconds)),
        TextCellValue(_formatTime(maxSeconds)),
        TextCellValue(_formatTime(minSeconds)),
      ]);

      // ✅ Style the room name cell with ORANGE color
      var roomCell = sheetObject.cell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
      );
      roomCell.cellStyle = CellStyle(
        fontColorHex: ExcelColor.fromHexString('#FF6600'), // Orange color
      );

      currentRow++; // Move to next row

      // ✅ Add individual sessions for this room
      for (int i = 0; i < sessions.length; i++) {
        sheetObject.appendRow([
          TextCellValue('  Session ${i + 1}'),
          TextCellValue(_formatDateTime(sessions[i].timestamp)),
          TextCellValue(_formatTime(sessions[i].seconds)),
          TextCellValue(''),
          TextCellValue(''),
        ]);
        currentRow++; // Move to next row
      }
    }

    // ✅ Format columns - make them wider
    sheetObject.setColumnWidth(0, 20);
    sheetObject.setColumnWidth(1, 15);
    sheetObject.setColumnWidth(2, 18);
    sheetObject.setColumnWidth(3, 18);
    sheetObject.setColumnWidth(4, 18);

    // Save file
    final fileName =
        'Report_CurrentDate_${DateTime.now().toString().split(' ')[0]}.xlsx';
    await _saveAndOpenFile(context, excel, fileName);
  } catch (e) {
    print('Error exporting current date report: $e');
    _showErrorSnackBar(context, 'Failed to export report: $e');
  }
}

// Generate Excel for Day Wise Report
Future<void> exportDayWiseReportToExcel({
  required BuildContext context,
  required Map<String, List<WaitingTimeSession>> allWaitingTimes,
  required DateTime dayWiseFromDate,
  required DateTime dayWiseToDate,
}) async {
  try {
    var excel = Excel.createExcel();

    // Create Day Wise Report (will be active sheet)
    Sheet sheetObject = excel['Day Wise Report'];

    // Delete Sheet1 if it exists
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    // Group sessions by date
    final Map<DateTime, List<WaitingTimeSession>> dayWiseData = {};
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

        if (!sessionDate.isBefore(fromDateOnly) &&
            !sessionDate.isAfter(toDateOnly)) {
          if (!dayWiseData.containsKey(sessionDate)) {
            dayWiseData[sessionDate] = [];
          }
          dayWiseData[sessionDate]!.add(session);
        }
      }
    }

    final sortedDates = dayWiseData.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    // ✅ Row 1: Headers
    sheetObject.appendRow([
      TextCellValue('Date'),
      TextCellValue('Total Rooms'),
      TextCellValue('Total Sessions'),
      TextCellValue('Average Time'),
      TextCellValue('Max Time'),
      TextCellValue('Min Time'),
    ]);

    // ✅ Add data for each day
    for (var date in sortedDates) {
      final sessions = dayWiseData[date]!;

      // Get unique rooms for this day
      final uniqueRooms = <String>{};
      for (var roomEntry in allWaitingTimes.entries) {
        for (var session in sessions) {
          final roomSessions = roomEntry.value;
          final hasSession = roomSessions.any(
            (rs) =>
                rs.timestamp.year == session.timestamp.year &&
                rs.timestamp.month == session.timestamp.month &&
                rs.timestamp.day == session.timestamp.day &&
                rs.timestamp.hour == session.timestamp.hour &&
                rs.timestamp.minute == session.timestamp.minute &&
                rs.timestamp.second == session.timestamp.second &&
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
      final averageSeconds = totalSeconds ~/ sessions.length;
      final maxSeconds = sessions
          .map((s) => s.seconds)
          .reduce((a, b) => a > b ? a : b);
      final minSeconds = sessions
          .map((s) => s.seconds)
          .reduce((a, b) => a < b ? a : b);

      sheetObject.appendRow([
        TextCellValue('${date.day}/${date.month}/${date.year}'),
        TextCellValue(uniqueRooms.length.toString()),
        TextCellValue(sessions.length.toString()),
        TextCellValue(_formatTime(averageSeconds)),
        TextCellValue(_formatTime(maxSeconds)),
        TextCellValue(_formatTime(minSeconds)),
      ]);
    }

    // ✅ Format columns
    sheetObject.setColumnWidth(0, 18);
    sheetObject.setColumnWidth(1, 15);
    sheetObject.setColumnWidth(2, 18);
    sheetObject.setColumnWidth(3, 18);
    sheetObject.setColumnWidth(4, 18);
    sheetObject.setColumnWidth(5, 18);

    // Save file
    final fileName =
        'Report_DayWise_${DateTime.now().toString().split(' ')[0]}.xlsx';
    await _saveAndOpenFile(context, excel, fileName);
  } catch (e) {
    print('Error exporting day wise report: $e');
    _showErrorSnackBar(context, 'Failed to export report: $e');
  }
}

// Helper to save and open file
Future<void> _saveAndOpenFile(
  BuildContext context,
  Excel excel,
  String fileName,
) async {
  try {
    final output = await getDownloadsDirectory();
    if (output == null) {
      throw Exception('Downloads directory not found');
    }

    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(excel.encode()!);

    print('File saved to: ${file.path}');

    _showSuccessSnackBar(context, 'Report downloaded: $fileName');

    // Open file automatically
    final result = await OpenFile.open(file.path);
    if (result.type != ResultType.done) {
      print('Could not open file: ${result.message}');
    }
  } catch (e) {
    print('Error saving file: $e');
    rethrow;
  }
}

// Show success message
void _showSuccessSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: Colors.green,
      duration: const Duration(seconds: 3),
    ),
  );
}

// Show error message
void _showErrorSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 3),
    ),
  );
}
