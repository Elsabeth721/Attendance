import 'package:attendance_management_system/core/constants.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class SearchAttendance extends StatefulWidget {
  final String adminEmail;
  const SearchAttendance({super.key, required this.adminEmail});

  @override
  State<SearchAttendance> createState() => _SearchAttendanceState();
}

class _SearchAttendanceState extends State<SearchAttendance> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> filteredStudents = [];
  Map<String, String> studentAttendance = {}; // studentId -> status (default "Absent")

  int presentCount = 0;
  int absentCount = 0;
  int patientCount = 0;

  String? classId;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _fetchAdminClassAndStudents();
  }

  Future<String?> _getAdminId() async {
    final response = await supabase
        .from('users')
        .select('id')
        .eq('email', widget.adminEmail)
        .maybeSingle();

    return response?['id'];
  }

  Future<void> _fetchAdminClassAndStudents() async {
    try {
      final admin = await supabase
          .from('users')
          .select('class_id')
          .eq('email', widget.adminEmail)
          .maybeSingle();

      if (admin == null || admin['class_id'] == null) {
        throw Exception("Admin's class not found");
      }

      classId = admin['class_id'];

      final studentResponse = await supabase
          .from('students')
          .select()
          .eq('grade_id', classId as Object);

      setState(() {
        students = List<Map<String, dynamic>>.from(studentResponse);

        // Sort by first_name in correct Amharic/Ge'ez order
        students.sort((a, b) {
          final nameA = (a['first_name'] as String? ?? '').trim();
          final nameB = (b['first_name'] as String? ?? '').trim();
          return nameA.compareTo(nameB);
        });

        filteredStudents = students;

        // Default all to "Absent"
        for (var student in students) {
          studentAttendance[student['id']] = "Absent";
        }
        _updateSummary();
      });
    } catch (e) {
      debugPrint("   Error fetching students: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _updateSummary() {
    presentCount = 0;
    absentCount = 0;
    patientCount = 0;
    studentAttendance.forEach((key, value) {
      if (value == "Present") presentCount++;
      if (value == "Absent") absentCount++;
      if (value == "Patient") patientCount++;
    });
    setState(() {});
  }

  void _filterStudents(String query) {
    setState(() {
      searchQuery = query.trim();
      if (query.isEmpty) {
        filteredStudents = students;
        return;
      }

      // First, try to interpret as a number (roll number search)
      final number = int.tryParse(searchQuery);
      if (number != null && number > 0 && number <= students.length) {
        // Show only the student at that position (1-based)
        filteredStudents = [students[number - 1]];
        return;
      }

      // Otherwise, search by name
      final lowerQuery = searchQuery.toLowerCase();
      filteredStudents = students.where((student) {
        final firstName = (student['first_name'] as String? ?? '').toLowerCase();
        final lastName = (student['last_name'] as String? ?? '').toLowerCase();
        final fullName = '$firstName $lastName';
        return firstName.startsWith(lowerQuery) ||
               lastName.startsWith(lowerQuery) ||
               fullName.contains(lowerQuery);
      }).toList();
    });
  }

  Future<void> _submitAttendance() async {
    if (classId == null) return;

    final today = DateTime.now();
    final todayStr = today.toIso8601String().split("T").first;

    try {
      final existingAttendance = await supabase
          .from('attendance')
          .select('''
          id, student_id, status, 
          students (first_name, last_name)
        ''')
          .eq('attendance_date', todayStr)
          .eq('class_id', classId as Object);

      final existingRecords = List<Map<String, dynamic>>.from(existingAttendance);

      if (existingRecords.isNotEmpty) {
        await _showOverrideConfirmationDialog(existingRecords);
      } else {
        await _saveAttendance();
      }
    } catch (e) {
      debugPrint("   Error checking existing attendance: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _showOverrideConfirmationDialog(List<Map<String, dynamic>> existingRecords) async {
    final todayFormatted = DateFormat('MMM dd, yyyy').format(DateTime.now());

    final changes = <Map<String, dynamic>>[];
    for (var existingRecord in existingRecords) {
      final studentId = existingRecord['student_id'];
      final existingStatus = existingRecord['status'];
      final newStatus = studentAttendance[studentId] ?? "Absent";
      final student = existingRecord['students'] as Map<String, dynamic>;
      final studentName = '${student['first_name']} ${student['last_name']}';

      if (existingStatus != newStatus) {
        changes.add({
          'studentName': studentName,
          'from': existingStatus,
          'to': newStatus,
        });
      }
    }

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.secondaryDark),
            const SizedBox(width: 8),
            Column(
              children: [
                Text(
                  'Attendance',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryDark,
                  ),
                ),
                Text(
                  'Exists',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Attendance for $todayFormatted already exists for ${existingRecords.length} students.',
              style: GoogleFonts.dmSans(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 16),
            if (changes.isNotEmpty) ...[
              Text(
                'Changes that will be made:',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: changes.length,
                  itemBuilder: (context, index) {
                    final change = changes[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              change['studentName'],
                              style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                          _buildStatusChip(change['from'], false),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          _buildStatusChip(change['to'], true),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ] else ...[
              Text("No changes detected.", style: GoogleFonts.dmSans(color: AppColors.info)),
            ],
            const SizedBox(height: 16),
            Text(
              'Do you want to override?',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveAttendance(override: true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondaryDark),
            child: Text('Override', style: GoogleFonts.dmSans(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status, bool isNew) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(isNew ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Future<void> _saveAttendance({bool override = false}) async {
    final today = DateTime.now();
    final adminId = await _getAdminId();
    final todayStr = today.toIso8601String().split("T").first;

    try {
      if (override) {
        await supabase
            .from('attendance')
            .delete()
            .eq('attendance_date', todayStr)
            .eq('class_id', classId as Object);
      }

      final List<Map<String, dynamic>> attendanceData = [];

      for (var student in students) {
        final status = studentAttendance[student['id']] ?? "Absent";
        attendanceData.add({
          'student_id': student['id'],
          'status': status,
          'attendance_date': todayStr,
          'created_by': adminId,
          'class_id': classId,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      await supabase.from('attendance').insert(attendanceData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            override ? "Attendance overridden successfully!" : "Attendance submitted successfully!",
          ),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint("   Error saving attendance: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving attendance: $e"), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: AppColors.primary,
        title: Text(
          "Today's Attendance",
          style: GoogleFonts.dmSans(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: students.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Prominent Search Bar (supports number and name)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border.withOpacity(0.5)),
                      boxShadow: [BoxShadow(color: AppColors.shadow.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: TextField(
                      keyboardType: TextInputType.text, // Allows both text and numbers
                      decoration: InputDecoration(
                        hintText: "Search by name or number (ስም ወይም ቁጥር ፈልግ)",
                        hintStyle: GoogleFonts.dmSans(color: AppColors.textSecondary),
                        prefixIcon: Icon(Icons.search, color: AppColors.primary),
                        border: InputBorder.none,
                      ),
                      style: GoogleFonts.dmSans(),
                      onChanged: _filterStudents,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Marked Counter
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "Marked Present: $presentCount / ${students.length} | Patient: $patientCount | Absent: $absentCount",
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: AppColors.primary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Filtered Student List with Number Prefix
                  Expanded(
                    child: filteredStudents.isEmpty && searchQuery.isNotEmpty
                        ? Center(
                            child: Text(
                              "No student found for \"$searchQuery\"",
                              style: GoogleFonts.dmSans(color: AppColors.textSecondary, fontSize: 16),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredStudents.length,
                            itemBuilder: (context, index) {
                              final student = filteredStudents[index];
                              final studentId = student['id'];
                              final currentStatus = studentAttendance[studentId] ?? "Absent";

                              // Find the original position in full sorted list for correct number
                              final originalIndex = students.indexOf(student);
                              final displayNumber = originalIndex >= 0 ? originalIndex + 1 : index + 1;

                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                elevation: 2,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  // Number + Name (number is from full sorted list)
                                  title: Text(
                                    "$displayNumber. ${student['first_name']} ${student['last_name']}",
                                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 15),
                                  ),
                                  trailing: Container(
                                    width: 160,
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(currentStatus).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: _getStatusColor(currentStatus).withOpacity(0.3)),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isExpanded: true,
                                        value: currentStatus,
                                        icon: Icon(Icons.arrow_drop_down, color: _getStatusColor(currentStatus)),
                                        items: ["Absent", "Present", "Patient"].map((status) {
                                          return DropdownMenuItem(
                                            value: status,
                                            child: Row(
                                              children: [
                                                _getStatusIcon(status),
                                                const SizedBox(width: 8),
                                                Text(
                                                  status,
                                                  style: GoogleFonts.dmSans(
                                                    fontWeight: FontWeight.w500,
                                                    color: _getStatusColor(status),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          if (value != null) {
                                            setState(() {
                                              studentAttendance[studentId] = value;
                                              _updateSummary();
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 20),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitAttendance,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.buttonPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        "Submit Attendance",
                        style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                ],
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
}