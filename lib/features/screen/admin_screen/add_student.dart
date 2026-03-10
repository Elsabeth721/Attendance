import 'package:attendance_management_system/core/constants.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class AddStudentPage extends StatefulWidget {
  final String adminEmail;
  const AddStudentPage({super.key, required this.adminEmail});

  @override
  State<AddStudentPage> createState() => _AddStudentPageState();
}

class _AddStudentPageState extends State<AddStudentPage> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phone1Controller = TextEditingController();
  final _phone2Controller = TextEditingController();

  String? _selectedSex;
  String? _adminClassId;

  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  bool _isSaving = false; // Prevents double submission

  @override
  void initState() {
    super.initState();
    _loadAdminClass();
  }

  Future<void> _loadAdminClass() async {
    try {
      final response = await supabase
          .from('users')
          .select('class_id')
          .eq('email', widget.adminEmail)
          .maybeSingle();

      if (response == null || response['class_id'] == null) {
        throw Exception("Admin's class not found");
      }

      setState(() {
        _adminClassId = response['class_id'] as String;
        _isLoading = false;
      });
    } catch (e, stack) {
      debugPrint("   Error fetching admin class: $e");
      debugPrint("📌 Stack: $stack");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error loading admin class: $e")),
      );
      setState(() => _isLoading = false);
    }
  }

  String? _validatePhone(String? value, {bool required = true}) {
    if (value == null || value.trim().isEmpty) {
      return required ? "Enter phone number" : null;
    }

    // Remove any non-digit characters (spaces, +, -, etc.)
    final cleanedPhone = value.replaceAll(RegExp(r'[^\d]'), '');

    // Must be exactly 10 digits
    if (cleanedPhone.length != 10) {
      return "Phone number must be 10 digits";
    }

    // Must start with 09 or 07
    if (!cleanedPhone.startsWith('09') && !cleanedPhone.startsWith('07')) {
      return "Phone number must start with '09' or '07'";
    }

    return null;
  }

  Future<void> _saveStudent() async {
    if (_isSaving) return; // Prevent double tap
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final adminRecord = await supabase
          .from('users')
          .select('id ,class_id')
          .eq('email', widget.adminEmail)
          .maybeSingle();

      if (adminRecord == null || adminRecord['class_id'] == null) {
        throw Exception("Admin's class not found.");
      }

      final classId = adminRecord['class_id'];

      await supabase.from('students').insert({
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'phone_number1': _phone1Controller.text.trim(),
        'phone_number2':
            _phone2Controller.text.trim().isEmpty ? null : _phone2Controller.text.trim(),
        'sex': _selectedSex,
        'grade_id': classId,
        'created_by': adminRecord['id'],
        'created_at': DateTime.now().toIso8601String(),
      });

      // Show success message clearly
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Student added successfully!",
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 3),
        ),
      );

      // Small delay to ensure SnackBar is visible before popping
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success (caller can refresh if needed)
      }
    } catch (e, stack) {
      debugPrint("   Error adding student: $e");
      debugPrint("📌 Stack trace: $stack");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error adding student: $e"),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        iconTheme: const IconThemeData(color: AppColors.textOnPrimary),
        title: Text(
          "Add Student",
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextFormField(
                        style: GoogleFonts.dmSans(),
                        controller: _firstNameController,
                        decoration: _inputDecoration("First Name (ስም)"),
                        validator: (value) =>
                            value!.trim().isEmpty ? "Enter first name" : null,
                      ),
                      const SizedBox(height: 15),

                      TextFormField(
                        style: GoogleFonts.dmSans(),
                        controller: _lastNameController,
                        decoration: _inputDecoration("Last Name (የአባት ስም)"),
                        validator: (value) =>
                            value!.trim().isEmpty ? "Enter last name" : null,
                      ),
                      const SizedBox(height: 15),

                      TextFormField(
                        style: GoogleFonts.dmSans(),
                        controller: _phone1Controller,
                        decoration: _inputDecoration("Phone Number 1 (Required)"),
                        keyboardType: TextInputType.phone,
                        validator: _validatePhone, // Strict validation for primary phone
                      ),
                      const SizedBox(height: 15),

                      TextFormField(
                        style: GoogleFonts.dmSans(),
                        controller: _phone2Controller,
                        decoration: _inputDecoration("Phone Number 2 (Optional)"),
                        keyboardType: TextInputType.phone,
                        validator: (value) => _validatePhone(value, required: false),
                      ),
                      const SizedBox(height: 15),

                      DropdownButtonFormField<String>(
                        value: _selectedSex,
                        items: ["Male", "Female"]
                            .map((sex) =>
                                DropdownMenuItem(value: sex, child: Text(sex)))
                            .toList(),
                        onChanged: (value) => setState(() => _selectedSex = value),
                        decoration: _inputDecoration("Sex"),
                        validator: (value) => value == null ? "Select sex" : null,
                      ),
                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveStudent, // Disable while saving
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.buttonPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSaving
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text(
                                  "Save Student",
                                  style: GoogleFonts.dmSans(
                                      fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phone1Controller.dispose();
    _phone2Controller.dispose();
    super.dispose();
  }
}