import 'package:attendance_management_system/core/constants.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class ManageStudentsPage extends StatefulWidget {
  final String adminEmail;
  const ManageStudentsPage({super.key, required this.adminEmail});

  @override
  State<ManageStudentsPage> createState() => _ManageStudentsPageState();
}

class _ManageStudentsPageState extends State<ManageStudentsPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> students = [];
  bool isLoading = true;
  String searchQuery = "";

  final ScrollController _horizontalController = ScrollController();

  @override
  void initState() {
    super.initState();
    fetchStudents();
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  Future<void> fetchStudents() async {
    try {
      final adminResponse = await supabase
          .from("users")
          .select("class_id")
          .eq("email", widget.adminEmail)
          .single();

      if (adminResponse["class_id"] == null) {
        throw Exception("Class not found for admin");
      }

      final classId = adminResponse["class_id"];

      final response = await supabase
          .from("students")
          .select("id, first_name, last_name, phone_number1")
          .eq("grade_id", classId)
          .order("first_name");

      setState(() {
        students = (response as List).map<Map<String, dynamic>>((s) {
          return {
            "id": s["id"],
            "first_name": s["first_name"] ?? "",
            "last_name": s["last_name"] ?? "",
            "phone_number1": s["phone_number1"] ?? "N/A",
            "full_name": "${s["first_name"] ?? ""} ${s["last_name"] ?? ""}".trim(),
          };
        }).toList();
        students.sort((a, b) => (a["first_name"] as String).compareTo(b["first_name"] as String));
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint("Error fetching students: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load students', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get filteredStudents {
    if (searchQuery.isEmpty) return students;
    return students.where((student) {
      final fullName = student["full_name"].toLowerCase();
      return fullName.contains(searchQuery.toLowerCase());
    }).toList();
  }

  Future<void> _editStudent(Map<String, dynamic> student) async {
    final firstNameController =
        TextEditingController(text: student["first_name"]);
    final lastNameController = TextEditingController(text: student["last_name"]);
    final phoneController =
        TextEditingController(text: student["phone_number1"] == "N/A" ? "" : student["phone_number1"]);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              'Edit Student',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: firstNameController,
                    decoration: InputDecoration(
                      labelText: "First Name",
                      labelStyle: GoogleFonts.dmSans(),
                      border: const OutlineInputBorder(),
                    ),
                    style: GoogleFonts.dmSans(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lastNameController,
                    decoration: InputDecoration(
                      labelText: "Last Name",
                      labelStyle: GoogleFonts.dmSans(),
                      border: const OutlineInputBorder(),
                    ),
                    style: GoogleFonts.dmSans(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    decoration: InputDecoration(
                      labelText: "Phone Number",
                      labelStyle: GoogleFonts.dmSans(),
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.dmSans(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  if (firstNameController.text.trim().isEmpty ||
                      lastNameController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('First and Last name are required', style: GoogleFonts.dmSans()),
                        backgroundColor: AppColors.warning,
                      ),
                    );
                    return;
                  }
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: Text(
                  'Save',
                  style: GoogleFonts.dmSans(color: AppColors.textOnPrimary),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (result != true) return;

    try {
      await supabase.from("students").update({
        "first_name": firstNameController.text.trim(),
        "last_name": lastNameController.text.trim(),
        "phone_number1": phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
      }).eq("id", student["id"]);

      await fetchStudents();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Student updated successfully', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update student: $e', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _deleteStudent(String studentId, String studentName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              'Delete Student',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: AppColors.error),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "$studentName"?\n\n'
          'This will also delete all attendance records for this student.\n'
          'This action cannot be undone.',
          style: GoogleFonts.dmSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text('Delete', style: GoogleFonts.dmSans(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase.from("attendance").delete().eq("student_id", studentId);

      await supabase.from("students").delete().eq("id", studentId);

      await fetchStudents();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Student deleted successfully', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete student: $e', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = filteredStudents;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Update Students Data',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textOnPrimary,
          ),
        ),
        backgroundColor: AppColors.appBar,
        elevation: 0,
      ),
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(AppColors.primary)),
                  const SizedBox(height: 16),
                  Text(
                    'Loading Students...',
                    style: GoogleFonts.dmSans(color: AppColors.textSecondary, fontSize: 16),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Search bar
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border.withOpacity(0.2)),
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: "Search Student",
                      labelStyle: GoogleFonts.dmSans(),
                      prefixIcon: Icon(Icons.search, color: AppColors.primary),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) => setState(() => searchQuery = value),
                    style: GoogleFonts.dmSans(),
                  ),
                ),
                // Students table - now horizontally scrollable
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    controller: _horizontalController,
                    child: Container(
                      width: 650, // Minimum width to fit all columns comfortably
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
                          // Header
                          Container(
                            height: 60,
                            color: AppColors.primary.withOpacity(0.1),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 60,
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
                                SizedBox(
                                  width: 250,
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
                                  width: 180,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      "Phone Number",
                                      style: GoogleFonts.dmSans(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 120,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      "Actions",
                                      style: GoogleFonts.dmSans(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Body
                          Expanded(
                            child: ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final student = filtered[index];
                                return Container(
                                  height: 60,
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: AppColors.border.withOpacity(0.1)),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 60,
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: GoogleFonts.dmSans(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 250,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Text(
                                            student["full_name"],
                                            style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 180,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Text(
                                            student["phone_number1"],
                                            style: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 120,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            IconButton(
                                              icon: Icon(Icons.edit, color: AppColors.primary),
                                              tooltip: 'Edit',
                                              onPressed: () => _editStudent(student),
                                            ),
                                            IconButton(
                                              icon: Icon(Icons.delete, color: AppColors.error),
                                              tooltip: 'Delete',
                                              onPressed: () => _deleteStudent(student["id"], student["full_name"]),
                                            ),
                                          ],
                                        ),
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
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}