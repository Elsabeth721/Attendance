import 'package:ethiopian_date_picker/ethiopian_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:attendance_management_system/core/constants.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:ethiopian_datetime/ethiopian_datetime.dart';

String formatEthiopianDate(DateTime gregorianDate) {
  final etDate = gregorianDate.convertToEthiopian();
  return ETDateFormat("MMMM d").format(etDate);
}
class AllAttendancePage extends StatefulWidget {
  final String adminEmail;
  const AllAttendancePage({super.key, required this.adminEmail});
  @override
  State<AllAttendancePage> createState() => _AllAttendancePageState();
}


class _TableHeader extends StatelessWidget {
  final List<DateTime> dates;
  final DateFormat dateFormatter;
  final double containerWidth;
  final double scrollOffset;
  final Function(DateTime)? onDateEdit;

  const _TableHeader({
    required this.dates,
    required this.dateFormatter,
    required this.containerWidth,
    required this.scrollOffset,
    this.onDateEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80, // Increased to fit edit icon
      color: AppColors.primary.withOpacity(0.1),
      child: Stack(
        children: [
          // Fixed "No." column in header
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 60,
              color: AppColors.primary.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  "No.",
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          // Scrollable header columns
          Positioned(
            left: 60,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: containerWidth - 60,
              child: ClipRect(
                child: OverflowBox(
                  maxWidth: double.infinity,
                  alignment: Alignment.topLeft,
                  child: Transform.translate(
                    offset: Offset(-scrollOffset, 0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 180,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              "Student Name",
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Text(
                              "Phone Number",
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        ...dates.map((d) => SizedBox(
                              width: 120,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                 
                                  // Text(
                                  //   dateFormatter.format(d),
                                  //   style: GoogleFonts.dmSans(
                                  //     fontWeight: FontWeight.w600,
                                  //     color: AppColors.textPrimary,
                                  //   ),
                                  //   textAlign: TextAlign.center,
                                  // ),
                                  Text(
  formatEthiopianDate(d),  // ← new Ethiopian formatter
  style: GoogleFonts.dmSans(
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  ),
  textAlign: TextAlign.center,
),
                                   IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: () => onDateEdit?.call(d),
                                    tooltip: 'Edit Date Column',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            )),
                        SizedBox(
                          width: 100,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              "Present",
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryLight,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              "Absent",
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              "Patient",
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.warning,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableBody extends StatefulWidget {
  final Map<String, Map<DateTime, Map<String, dynamic>>> students;
  final List<Map<String, dynamic>> allRecords;
  final List<DateTime> filteredUniqueDates;
  final Function(Map<String, dynamic>) onEditTap;
  final ScrollController horizontalScrollController;
  
  final Map<String, Map<String, dynamic>> studentMap;
  const _TableBody({
    required this.students,
    required this.allRecords,
    required this.filteredUniqueDates,
    required this.onEditTap,
    required this.horizontalScrollController,
    required this.studentMap,
  });

  @override
  State<_TableBody> createState() => _TableBodyState();
}

class _TableBodyState extends State<_TableBody> {
  final ScrollController _verticalController = ScrollController();

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final studentEntries = widget.students.entries.toList();
    final studentEntries = widget.students.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Scrollbar(
      controller: _verticalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _verticalController,
        scrollDirection: Axis.vertical,
        child: SizedBox(
          height: studentEntries.length * 60.0,
          child: Row(
            children: [
              // Fixed "No." column
              Container(
                width: 60,
                child: Column(
                  children: [
                    ...studentEntries.asMap().entries.map((entryWithIndex) {
                      final index = entryWithIndex.key;
                      return Container(
                        height: 60,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.border.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              // Scrollable body
              Expanded(
                child: SingleChildScrollView(
                  controller: widget.horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    children: [
                      ...studentEntries.map((entry) {
                        final name = entry.key;
                        final dateRecords = entry.value;
                        final studentRecord = widget.allRecords.firstWhere(
                          (record) => record["name"] == name,
                          orElse: () => {"phone": "N/A"},
                        );
                        final phone = studentRecord["phone"] ?? "N/A";
                        int totalPresent = 0;
                        int totalAbsent = 0;
                        int totalPatient = 0;

                        return Container(
                          height: 60,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.border.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 180,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    name,
                                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 150,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    phone,
                                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              ...widget.filteredUniqueDates.map((d) {
                                final record = dateRecords[d];
                                // final status = record?["status"] ?? "-";
                                final status = record?["status"] ?? "Absent";
                                if (status == "Present") totalPresent++;
                                if (status == "Absent") totalAbsent++;
                                if (status == "Patient") totalPatient++;
                                final hasRecord = record != null;
                                Color statusColor = AppColors.textSecondary;
                                if (status == "Present") statusColor = AppColors.success;
                                if (status == "Absent") statusColor = AppColors.error;
                                if (status == "Patient") statusColor = AppColors.warning;

                                final originalRecord = widget.allRecords.firstWhere(
                                  (r) => r["name"] == name && r["date"] == d,
                                  orElse: () => {},
                                );
                                
                                return SizedBox(
                                  width: 120,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: InkWell(
                                      onTap: () {
                                        String realStudentId = "";
  for (var entry in widget.studentMap.entries) {
    if (entry.value["name"] == name) {
      realStudentId = entry.key;  // key = student_id (uuid)
      break;
    }
  }
                                        widget.onEditTap({
                                          "name": name,
                                          "phone": phone,
                                          "date": d,
                                          "status": status,
                                          "attendance_id": record?["attendance_id"] ?? "",
                                          // "student_id": originalRecord["student_id"] ?? "",
                                          "student_id": realStudentId,
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: hasRecord ? statusColor.withOpacity(0.1) : Colors.transparent,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: hasRecord
                                                ? statusColor.withOpacity(0.3)
                                                : AppColors.border.withOpacity(0.3),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            _getStatusIcon(status),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                status,
                                                style: GoogleFonts.dmSans(
                                                  color: statusColor,
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 12,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              SizedBox(
                                width: 100,
                                child: Center(
                                  child: Text(
                                    "$totalPresent",
                                    style: GoogleFonts.dmSans(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 100,
                                child: Center(
                                  child: Text(
                                    "$totalAbsent",
                                    style: GoogleFonts.dmSans(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 100,
                                child: Center(
                                  child: Text(
                                    "$totalPatient",
                                    style: GoogleFonts.dmSans(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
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
          ),
        ),
      ),
    );
  }

  Widget _getStatusIcon(String status) {
    switch (status) {
      case "Present":
        return Icon(Icons.check_circle, color: AppColors.success, size: 18);
      case "Absent":
        return Icon(Icons.cancel, color: AppColors.error, size: 18);
      case "Patient":
        return Icon(Icons.medical_services, color: AppColors.warning, size: 18);
      default:
        return Icon(Icons.help, color: AppColors.textSecondary, size: 18);
    }
  }
}

class _AllAttendancePageState extends State<AllAttendancePage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> allRecords = [];
  bool isLoading = true;
  bool isExporting = false;
  DateTime? startDate;
  DateTime? endDate;
  String selectedStatus = "All";
  String searchQuery = "";
  String? classId;
  Map<String, Map<String, dynamic>> studentMap = {};
  List<DateTime> uniqueDates = [];
  double _horizontalScrollOffset = 0.0;
  late final ScrollController _horizontalScrollController;
  final GlobalKey _tableContainerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _horizontalScrollController.addListener(_onHorizontalScroll);
    fetchAttendanceRecords();
  }

  void _onHorizontalScroll() {
    final newOffset = _horizontalScrollController.offset;
    if (_horizontalScrollOffset != newOffset) {
      setState(() {
        _horizontalScrollOffset = newOffset;
      });
    }
  }

  @override
  void dispose() {
    _horizontalScrollController.removeListener(_onHorizontalScroll);
    _horizontalScrollController.dispose();
    super.dispose();
  }

 Future<void> fetchAttendanceRecords() async {
  try {
    final adminResponse = await supabase
        .from("users")
        .select("class_id")
        .eq("email", widget.adminEmail)
        .single();

    if (adminResponse == null || adminResponse["class_id"] == null) {
      throw Exception("Admin's class not found");
    }

    classId = adminResponse["class_id"] as String;

    final studentsResponse = await supabase
        .from("students")
        .select("id, first_name, last_name, phone_number1")
        .eq("grade_id", classId as Object);

    (studentsResponse as List).sort((a, b) {
      final nameA = (a["first_name"] as String? ?? "").trim();
      final nameB = (b["first_name"] as String? ?? "").trim();
      return nameA.compareTo(nameB);
    });

    final studentIds = (studentsResponse as List)
        .map((s) => s["id"] as String)
        .toList();

    if (studentIds.isEmpty) {
      setState(() {
        allRecords = [];
        isLoading = false;
      });
      return;
    }

    final response = await supabase
        .from("attendance")
        .select("attendance_date, status, student_id, id")
        .inFilter("student_id", studentIds)
        .order("attendance_date", ascending: true);

    // ── IMPORTANT: assign directly to class-level studentMap ──
    studentMap = {
      for (var s in studentsResponse)
        s["id"]: {
          "name": "${s["first_name"]} ${s["last_name"]}",
          "phone": s["phone_number1"] ?? "N/A",
          "student_id": s["id"],
        }
    };

    setState(() {
      allRecords = (response as List).map<Map<String, dynamic>>((row) {
        final studentInfo = studentMap[row["student_id"]] ?? {"name": "Unknown", "phone": "N/A"};
        return {
          "attendance_id": row["id"],
          "student_id": row["student_id"],
          "name": studentInfo["name"],
          "phone": studentInfo["phone"],
          "date": DateTime.parse(row["attendance_date"]),
          "status": row["status"] ?? "-",
        };
      }).toList();

      uniqueDates = allRecords
          .map((record) {
            DateTime d = record["date"];
            return DateTime(d.year, d.month, d.day);
          })
          .toSet()
          .toList()
        ..sort();

      isLoading = false;
    });
  } catch (e) {
    setState(() => isLoading = false);
    debugPrint("Error fetching attendance: $e");
  }
}
 
  Future<bool> _requestStoragePermission() async {
    try {
      if (await Permission.manageExternalStorage.isGranted) {
        return true;
      }
      final status = await Permission.manageExternalStorage.request();
      return status.isGranted;
    } catch (e) {
      final status = await Permission.storage.request();
      return status.isGranted;
    }
  }

  Future<void> _exportToCSV() async {
    setState(() => isExporting = true);
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Storage permission is required to save files. Please grant permission in app settings.',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => openAppSettings(),
            ),
          ),
        );
        setState(() => isExporting = false);
        return;
      }

      final csvContent = _generateCSVContent();

      Directory directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      final fileName =
          'attendance_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsString(csvContent);

      setState(() => isExporting = false);
      final result = await OpenFile.open(filePath);
      debugPrint("Open file result: ${result.type} - ${result.message}");

      _showExportSuccess('CSV', filePath);
    } catch (e) {
      debugPrint("Export error: $e");
      setState(() => isExporting = false);
      _showExportError(e.toString());
    }
  }

  Future<void> _exportToText() async {
    setState(() => isExporting = true);
    try {
      if (!await _requestStoragePermission()) {
        throw Exception('Storage permission is required to save files');
      }

      final textContent = _generateTextContent();

      Directory directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      final fileName =
          'attendance_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.txt';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsString(textContent);

      setState(() => isExporting = false);
      await OpenFile.open(filePath);
      _showExportSuccess('Text', filePath);
    } catch (e) {
      setState(() => isExporting = false);
      _showExportError(e.toString());
    }
  }

  void _showExportMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Export Attendance Data',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildExportOption(
                    icon: Icons.table_chart,
                    title: 'CSV File',
                    subtitle: 'Excel compatible',
                    color: AppColors.success,
                    onTap: _exportToCSV,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildExportOption(
                    icon: Icons.description,
                    title: 'Text Report',
                    subtitle: 'Detailed summary',
                    color: AppColors.primary,
                    onTap: _exportToText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Files will be saved to your Downloads folder',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.dmSans(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _generateCSVContent() {
    final students = <String, Map<DateTime, String>>{};
    for (var record in filteredRecords) {
      students.putIfAbsent(record["name"], () => {});
      students[record["name"]]![record["date"]] = record["status"];
    }
    final csv = StringBuffer();
    csv.write('Student Name,');
    csv.write(filteredUniqueDates
        .map((d) => '"${formatEthiopianDate(d)}"')
        .join(','));
    csv.write(',Total Present,Total Absent,Total Patient\n');
    students.forEach((name, dateStatuses) {
      int totalPresent = 0;
      int totalAbsent = 0;
      int totalPatient = 0;
      csv.write('"$name",');
      for (var date in filteredUniqueDates) {
        final status = dateStatuses[date] ?? '-';
        if (status == "Present") totalPresent++;
        if (status == "Absent") totalAbsent++;
        if (status == "Patient") totalPatient++;
        csv.write('"$status",');
      }
      csv.write('$totalPresent,$totalAbsent,$totalPatient\n');
    });
    return csv.toString();
  }

  String _generateTextContent() {
    final students = <String, Map<DateTime, String>>{};
    for (var record in filteredRecords) {
      students.putIfAbsent(record["name"], () => {});
      students[record["name"]]![record["date"]] = record["status"];
    }
    final text = StringBuffer();
    text.writeln('FRE-HAYMANOT ATTENDANCE RECORDS REPORT');
    text.writeln('=========================');
    text.writeln('Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}');
    text.writeln('Period: ${_getPageTitle()}');
    text.writeln('Total Records: ${filteredRecords.length}');
    text.writeln('Total Students: ${students.length}');
    text.writeln();
    text.writeln('SUMMARY STATISTICS:');
    text.writeln('-------------------');
    int totalPresent = 0;
    int totalAbsent = 0;
    int totalPatient = 0;
    students.forEach((name, dateStatuses) {
      for (var status in dateStatuses.values) {
        if (status == "Present") totalPresent++;
        if (status == "Absent") totalAbsent++;
        if (status == "Patient") totalPatient++;
      }
    });
    text.writeln('Total Present: $totalPresent');
    text.writeln('Total Absent: $totalAbsent');
    text.writeln('Total Patient: $totalPatient');
    text.writeln(
        'Attendance Rate: ${((totalPresent / filteredRecords.length) * 100).toStringAsFixed(1)}%');
    text.writeln();
    text.writeln('DETAILED STUDENT RECORDS:');
    text.writeln('-------------------------');
    students.forEach((name, dateStatuses) {
      text.writeln('STUDENT: $name');
      text.writeln('${'=' * (name.length + 9)}');
      int studentPresent = 0;
      int studentAbsent = 0;
      int studentPatient = 0;
      final sortedDates = dateStatuses.keys.toList()..sort();
      for (var date in sortedDates) {
        final status = dateStatuses[date]!;
        if (status == "Present") studentPresent++;
        if (status == "Absent") studentAbsent++;
        if (status == "Patient") studentPatient++;
        text.writeln(' 📅 ${DateFormat('MMM dd, yyyy').format(date)}: $status');
      }
      text.writeln();
      text.writeln(' 📊 SUMMARY:');
      text.writeln(' Present: $studentPresent');
      text.writeln(' Absent: $studentAbsent');
      text.writeln(' Patient: $studentPatient');
      text.writeln(
          ' Attendance Rate: ${studentPresent + studentAbsent + studentPatient > 0 ? ((studentPresent / (studentPresent + studentAbsent + studentPatient)) * 100).toStringAsFixed(1) : 0}%');
      text.writeln();
    });
    return text.toString();
  }

  void _showExportSuccess(String format, String filePath) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.success),
                const SizedBox(width: 8),
                Text(
                  '$format file exported!',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Saved to Downloads folder',
              style: GoogleFonts.dmSans(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Open',
          textColor: Colors.white,
          onPressed: () => OpenFile.open(filePath),
        ),
      ),
    );
  }

  void _showExportError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error, color: AppColors.error),
                const SizedBox(width: 8),
                Text(
                  'Export failed',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              error,
              style: GoogleFonts.dmSans(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Widget _buildExportOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      color: AppColors.background,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

Future<void> _updateAttendanceStatus(
  String attendanceId,
  String newStatus,
  String studentId,
  DateTime date,
) async {
  try {
    if (studentId.isEmpty) {
      throw Exception("Cannot update/create attendance: student ID is missing");
    }

    final dateStr = DateFormat('yyyy-MM-dd').format(date);

    if (attendanceId.isNotEmpty) {
      // Update – should be safe if id exists
      await supabase
          .from("attendance")
          .update({"status": newStatus})
          .eq("id", attendanceId);
    } else {
      // INSERT – must include class_id / grade_id + valid student_id
      if (classId == null || classId!.isEmpty) {
        throw Exception("Class ID is missing – cannot create attendance record");
      }

      await supabase.from("attendance").insert({
        "student_id": studentId,                    // must be valid uuid, not ""
        "attendance_date": dateStr,
        "status": newStatus,
        "class_id": classId,                        // ← must be valid uuid
        // "grade_id": classId,                     // use only if your table has grade_id instead
        "created_at": DateTime.now().toUtc().toIso8601String(),
      });
    }

    await fetchAttendanceRecords();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Attendance updated successfully', style: GoogleFonts.dmSans()),
        backgroundColor: AppColors.success,
      ),
    );
  } catch (e) {
    debugPrint("Update/Insert error: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Failed to update attendance:\n${e.toString()}',
          style: GoogleFonts.dmSans(),
        ),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 8),
      ),
    );
  }
}
  Future<void> _deleteAttendanceRecord(String attendanceId) async {
    try {
      await supabase.from("attendance").delete().eq("id", attendanceId);
      await fetchAttendanceRecords();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Attendance record deleted successfully', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete attendance: $e', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _editColumnDate(DateTime oldDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: oldDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked == null || picked == oldDate) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change Date Column',
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        content: Text(
          'Are you sure you want to change all records from\n'
          '${DateFormat('MMM dd, yyyy').format(oldDate)}\n'
          'to\n'
          '${DateFormat('MMM dd, yyyy').format(picked)}?\n\n'
          'This affects the entire column.',
          style: GoogleFonts.dmSans(),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('Confirm', style: GoogleFonts.dmSans(color: AppColors.textOnPrimary)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final oldDateStr = oldDate.toIso8601String().split('T')[0];
      final newDateStr = picked.toIso8601String().split('T')[0];

      await supabase
          .from("attendance")
          .update({"attendance_date": newDateStr})
          .eq("attendance_date", oldDateStr);

      await fetchAttendanceRecords();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Date column updated successfully', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      debugPrint("Date update error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update date column: $e', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showEditDialog(Map<String, dynamic> record) {
    String currentStatus = record["status"];
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              'Edit Attendance Status',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Student: ${record["name"]}',
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Date: ${DateFormat("MMM dd, yyyy").format(record["date"])}',
                        style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Current Status: ${record["status"]}',
                        style: GoogleFonts.dmSans(
                          color: _getStatusColor(record["status"]),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Select New Status:',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ["Present", "Absent", "Patient"].map((status) {
                    final isSelected = currentStatus == status;
                    return ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _getStatusIcon(status),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w500,
                              color: isSelected ? Colors.white : _getStatusColor(status),
                            ),
                          ),
                        ],
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        setDialogState(() {
                          currentStatus = status;
                        });
                      },
                      backgroundColor: AppColors.background,
                      selectedColor: _getStatusColor(status),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _updateAttendanceStatus(
                    record["attendance_id"] ?? "",
                    currentStatus,
                    record["student_id"] ?? "",
                    record["date"],
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: Text(
                  'Update Status',
                  style: GoogleFonts.dmSans(color: AppColors.textOnPrimary),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              'Delete Record',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete the attendance record for "${record["name"]}" on ${DateFormat("MMM dd, yyyy").format(record["date"])}? This action cannot be undone.',
          style: GoogleFonts.dmSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteAttendanceRecord(record["attendance_id"]);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(
              'Delete',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getStatusIcon(String status) {
    switch (status) {
      case "Present":
        return Icon(Icons.check_circle, color: AppColors.success, size: 18);
      case "Absent":
        return Icon(Icons.cancel, color: AppColors.error, size: 18);
      case "Patient":
        return Icon(Icons.medical_services, color: AppColors.warning, size: 18);
      default:
        return Icon(Icons.help, color: AppColors.textSecondary, size: 18);
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "Present":
        return AppColors.success;
      case "Absent":
        return AppColors.error;
      case "Patient":
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  List<Map<String, dynamic>> get filteredRecords {
    return allRecords.where((record) {
      final matchesStatus = selectedStatus == "All" || record["status"] == selectedStatus;
      final matchesDate = (startDate == null ||
              record["date"].isAfter(startDate!.subtract(const Duration(days: 1)))) &&
          (endDate == null ||
              record["date"].isBefore(endDate!.add(const Duration(days: 1))));
      final matchesSearch = record["name"].toLowerCase().contains(searchQuery.toLowerCase());
      return matchesStatus && matchesDate && matchesSearch;
    }).toList();
  }

List<DateTime> get filteredUniqueDates {
  return uniqueDates.where((date) {
    return (startDate == null || !date.isBefore(startDate!)) &&
           (endDate == null || !date.isAfter(endDate!));
  }).toList();
}

Future<void> _pickStartDate() async {
  final picked = await showEthiopianDatePicker(
    context: context,
    initialDate: startDate ?? DateTime.now(),
    firstDate: DateTime(2010),
    lastDate: DateTime(2030),
  );

  if (picked != null) {
    setState(() {
      startDate = picked;
    });
  }
}

Future<void> _pickEndDate() async {
  final picked = await showEthiopianDatePicker(
    context: context,
    initialDate: endDate ?? DateTime.now(),
    firstDate: DateTime(2010),
    lastDate: DateTime(2030),
  );

  if (picked != null) {
    setState(() {
      endDate = picked;
    });
  }
}

  String _getPageTitle() {
    if (startDate == null && endDate == null) {
      return "All Attendance Records";
    } else if (startDate != null && endDate != null) {
      final startFormat = DateFormat("MMM dd, yyyy").format(startDate!);
      final endFormat = DateFormat("MMM dd, yyyy").format(endDate!);
      return "Attendance Records ($startFormat - $endFormat)";
    } else if (startDate != null) {
      final startFormat = DateFormat("MMM dd, yyyy").format(startDate!);
      return "Attendance Records (From $startFormat)";
    } else {
      final endFormat = DateFormat("MMM dd, yyyy").format(endDate!);
      return "Attendance Records (Until $endFormat)";
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat("MMM dd");

    final students = <String, Map<DateTime, Map<String, dynamic>>>{};
    for (var record in filteredRecords) {
      students.putIfAbsent(record["name"], () => {});
      DateTime d = record["date"];
DateTime normalizedDate = DateTime(d.year, d.month, d.day);

students[record["name"]]![normalizedDate] = {
  "status": record["status"],
  "attendance_id": record["attendance_id"],
};
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _getPageTitle(),
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textOnPrimary,
          ),
        ),
        backgroundColor: AppColors.appBar,
        elevation: 0,
        actions: [
          if (isExporting)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                strokeWidth: 2,
              ),
            )
          else
            IconButton(
              onPressed: _showExportMenu,
              icon: const Icon(Icons.download),
              tooltip: 'Export Data',
              color: AppColors.textOnPrimary,
            ),
        ],
      ),
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading Attendance Records...',
                    style: GoogleFonts.dmSans(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(
                      color: AppColors.border.withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickStartDate,
                              icon: Icon(
                                Icons.calendar_today,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              label: Text(
                                startDate == null
                                    ? "Start Date"
                                    : formatEthiopianDate(startDate!),
                                style: GoogleFonts.dmSans(),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(color: AppColors.border),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickEndDate,
                              icon: Icon(
                                Icons.calendar_today,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              label: Text(
                                endDate == null
                                    ? "End Date"
                                    : formatEthiopianDate(endDate!),
                                style: GoogleFonts.dmSans(),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(color: AppColors.border),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              value: selectedStatus,
                              items: ["All", "Present", "Absent", "Patient"]
                                  .map((status) => DropdownMenuItem(
                                        value: status,
                                        child: Text(
                                          status,
                                          style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                setState(() => selectedStatus = value!);
                              },
                              decoration: InputDecoration(
                                labelText: "Status",
                                labelStyle: GoogleFonts.dmSans(),
                                border: const OutlineInputBorder(),
                              ),
                              style: GoogleFonts.dmSans(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: TextField(
                              decoration: InputDecoration(
                                labelText: "Search Student",
                                labelStyle: GoogleFonts.dmSans(),
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: AppColors.primary,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                              onChanged: (value) {
                                setState(() => searchQuery = value);
                              },
                              style: GoogleFonts.dmSans(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    key: _tableContainerKey,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadow.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return _TableHeader(
                              dates: filteredUniqueDates,
                              dateFormatter: dateFormatter,
                              containerWidth: constraints.maxWidth,
                              scrollOffset: _horizontalScrollOffset,
                              onDateEdit: _editColumnDate,
                            );
                          },
                        ),
                        Expanded(
                          child: _TableBody(
                            students: students,
                            allRecords: allRecords,
                            filteredUniqueDates: filteredUniqueDates,
                            onEditTap: _showEditDialog,
                            horizontalScrollController: _horizontalScrollController,
                            studentMap: studentMap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              
              ],
            ),
    );
  }



  void _showStudentRecords(String studentName, Map<DateTime, Map<String, dynamic>> records) {
    final sortedDates = records.keys.toList()..sort();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(20),
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Attendance Records',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: AppColors.textSecondary),
                  ),
                ],
              ),
              Text(
                studentName,
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: sortedDates.length,
                  itemBuilder: (context, index) {
                    final date = sortedDates[index];
                    final record = records[date]!;
                    final status = record["status"];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat("MMM dd, yyyy").format(date),
                                  style: GoogleFonts.dmSans(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    _getStatusIcon(status),
                                    const SizedBox(width: 6),
                                    Text(
                                      status,
                                      style: GoogleFonts.dmSans(
                                        color: _getStatusColor(status),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _showEditDialog({
                                    "name": studentName,
                                    "date": date,
                                    "status": status,
                                    "attendance_id": record["attendance_id"],
                                  });
                                },
                                icon: Icon(Icons.edit, color: AppColors.primary),
                                tooltip: 'Edit',
                              ),
                              IconButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _showDeleteConfirmation({
                                    "name": studentName,
                                    "date": date,
                                    "status": status,
                                    "attendance_id": record["attendance_id"],
                                  });
                                },
                                icon: Icon(Icons.delete, color: AppColors.error),
                                tooltip: 'Delete',
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _downloadStudentExcel(String studentName, Map<DateTime, Map<String, dynamic>> records) {
    final csvData = _generateStudentCSV(studentName, records);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.download, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'CSV data ready for $studentName (${records.length} records)',
                style: GoogleFonts.dmSans(),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.success.withOpacity(0.9),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _generateStudentCSV(String studentName, Map<DateTime, Map<String, dynamic>> records) {
    final csv = StringBuffer();
    final sortedDates = records.keys.toList()..sort();

    csv.write('Student Name,Date,Status\n');

    for (var date in sortedDates) {
      final record = records[date]!;
      final ethiopianDateStr = formatEthiopianDate(date);
    csv.write('"$studentName","$ethiopianDateStr","${record["status"]}"\n');}

    return csv.toString();
  }
}