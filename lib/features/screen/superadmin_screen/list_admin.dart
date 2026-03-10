import 'package:attendance_management_system/core/constants.dart';
import 'package:attendance_management_system/features/screen/superadmin_screen/create_admin.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class ListAdminsPage extends StatefulWidget {
  const ListAdminsPage({Key? key}) : super(key: key);

  @override
  State<ListAdminsPage> createState() => _ListAdminsPageState();
}

class _ListAdminsPageState extends State<ListAdminsPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _admins = [];
  bool _isLoading = true;
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  /// Fetch admins with their class names
  Future<void> _fetchAdmins() async {
    setState(() => _isLoading = true);

    try {
      final response = await supabase
          .from('users')
          .select('id, username, email, role, phone_number, class_id, classes(name)')
          .eq('role', 'admin'); // only admins

      setState(() {
        _admins = List<Map<String, dynamic>>.from(response);
      });
      debugPrint("  Fetched admins: $_admins");
    } catch (e, stack) {
      debugPrint("   Error fetching admins: $e");
      debugPrint("📌 Stack: $stack");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Error fetching admins: $e",
            style: GoogleFonts.dmSans(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Phone number validation function
  String? _validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return "Phone number is required";
    }
    
    // Remove any non-digit characters
    final cleanedPhone = value.replaceAll(RegExp(r'[^\d]'), '');
    
    // Check if phone starts with 09 OR 07 (fixed the condition)
    if (!cleanedPhone.startsWith('09') && !cleanedPhone.startsWith('07')) {
      return "Phone number must start with '09' or '07'";
    }
    
    // Check total length is 10 digits
    if (cleanedPhone.length != 10) {
      return "Phone number must be exactly 10 digits";
    }
    
    return null;
  }

  Future<void> _deleteAdmin(String adminId, String adminName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              'Delete Admin',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete admin "$adminName"? This action cannot be undone.',
          style: GoogleFonts.dmSans(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.dmSans(
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase
            .from('users')
            .delete()
            .eq('id', adminId);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '  Admin "$adminName" deleted successfully',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: AppColors.success,
          ),
        );

        _fetchAdmins(); // Refresh the list
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '   Error deleting admin: $e',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showAdminOptions(BuildContext context, Map<String, dynamic> admin) {
    final className = admin['classes'] != null ? admin['classes']['name'] : "No class";
    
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
              admin['username'] ?? "Unnamed Admin",
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              admin['email'] ?? '-',
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Class: $className",
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            
            // Edit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showEditAdminDialog(admin);
                },
                icon: Icon(Icons.edit, size: 20),
                label: Text(
                  'Edit Admin',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            
            // Delete Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _deleteAdmin(admin['id'], admin['username'] ?? 'Admin');
                },
                icon: Icon(Icons.delete, size: 20, color: AppColors.error),
                label: Text(
                  'Delete Admin',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Cancel Button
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
    InputDecoration _inputDecoration(String label, IconData icon, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.dmSans(
        color: AppColors.textSecondary,
      ),
      prefixIcon: Icon(icon, color: AppColors.primary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );
  }

  Future<void> _showEditAdminDialog(Map<String, dynamic> admin) async {
    final nameController = TextEditingController(text: admin['username'] ?? '');
    final emailController = TextEditingController(text: admin['email'] ?? '');
    final passwordController = TextEditingController(); // Empty for password
    final phoneController = TextEditingController(text: admin['phone_number'] ?? '');
    final _formKey = GlobalKey<FormState>();
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Admin',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: _inputDecoration(
                    'Name *',
                    Icons.person_outline,
                  ),
                  style: GoogleFonts.dmSans(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  decoration: _inputDecoration(
                    'Email *',
                    Icons.email_outlined,
                  ),
                  style: GoogleFonts.dmSans(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Email is required';
                    }
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: _inputDecoration("Password", Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                      color: AppColors.primary,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                  ),
                ),
                  style: GoogleFonts.dmSans(),
                  // Optional validator - only validate if something is entered
                  validator: (value) {
                    if (value != null && value.isNotEmpty && value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  decoration: _inputDecoration(
                  'Phone Number *',
                  Icons.phone_outlined,
                  ),
                  style: GoogleFonts.dmSans(),
                  keyboardType: TextInputType.phone,
                  validator: _validatePhoneNumber,
                ),

              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!_formKey.currentState!.validate()) {
                return;
              }

              final newName = nameController.text.trim();
              final newEmail = emailController.text.trim();
              final newPassword = passwordController.text.trim();
              final newPhone = phoneController.text.trim();

              // Prepare update data
              final Map<String, dynamic> updateData = {
                'username': newName,
                'email': newEmail,
                'phone_number': newPhone,
              };

              // Only include password if it's not empty
              if (newPassword.isNotEmpty) {
                updateData['password'] = newPassword;
                // Note: You should hash the password before storing it
                // If using Supabase Auth, you might need to use a different method
              }

              try {
                await supabase
                    .from('users')
                    .update(updateData)
                    .eq('id', admin['id']);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      newPassword.isNotEmpty 
                        ? '  Admin updated successfully with new password'
                        : '  Admin updated successfully',
                      style: GoogleFonts.dmSans(),
                    ),
                    backgroundColor: AppColors.success,
                  ),
                );
                
                Navigator.pop(context);
                _fetchAdmins(); // Refresh the list
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '   Error updating admin: $e',
                      style: GoogleFonts.dmSans(),
                    ),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: Text(
              'Update',
              style: GoogleFonts.dmSans(
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textOnPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Admins List",
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textOnPrimary,
            fontSize: 20,
          ),
        ),
        backgroundColor: AppColors.appBar,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    "Loading Admins...",
                    style: GoogleFonts.dmSans(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : _admins.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.admin_panel_settings,
                        size: 64,
                        color: AppColors.textSecondary.withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No admins available",
                        style: GoogleFonts.dmSans(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Create your first admin to get started",
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: AppColors.textSecondary.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _admins.length,
                  itemBuilder: (context, index) {
                    final admin = _admins[index];
                    final className =
                        admin['classes'] != null ? admin['classes']['name'] : "No class";

                    return Card(
                      color: AppColors.surface,
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary,
                          child: Icon(Icons.person, color: AppColors.textOnPrimary),
                        ),
                        title: Text(
                          admin['username'] ?? "Unnamed Admin",
                          style: GoogleFonts.dmSans(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Email: ${admin['email'] ?? '-'}",
                              style: GoogleFonts.dmSans(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              "Phone: ${admin['phone_number'] ?? '-'}",
                              style: GoogleFonts.dmSans(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              "Class: $className",
                              style: GoogleFonts.dmSans(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.more_vert, color: AppColors.primary),
                          onPressed: () => _showAdminOptions(context, admin),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateAdminScreen()),
          ).then((_) => _fetchAdmins());
        },
        backgroundColor: AppColors.buttonPrimary,
        child: Icon(Icons.add, color: AppColors.textOnPrimary),
      ),
    );
  }
}