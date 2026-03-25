import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:attendance_management_system/core/constants.dart';

// Ethiopian months in Amharic
const List<Map<String, dynamic>> ETHIOPIAN_MONTHS = [
  {'name': 'መስከረም', 'key': 'meskerem'},
  {'name': 'ጥቅምት', 'key': 'tikimt'},
  {'name': 'ህዳር', 'key': 'hidar'},
  {'name': 'ታህሳስ', 'key': 'tahsas'},
  {'name': 'ጥር', 'key': 'tir'},
  {'name': 'የካቲት', 'key': 'yekatit'},
  {'name': 'መጋቢት', 'key': 'megabit'},
  {'name': 'ሚያዚያ', 'key': 'miazia'},
  {'name': 'ግንቦት', 'key': 'ginbot'},
  {'name': 'ሰኔ', 'key': 'sene'},
  {'name': 'ሐምሌ', 'key': 'hamle'},
  {'name': 'ነሐሴ', 'key': 'nehase'},
  {'name': 'መስከረም (ተጨማሪ)', 'key': 'extra_meskerem'},
  {'name': 'ጥቅምት (ተጨማሪ)', 'key': 'extra_tikimt'},
];

class PaymentTrackingPage extends StatefulWidget {
  final String adminEmail;
  
  const PaymentTrackingPage({super.key, required this.adminEmail});

  @override
  State<PaymentTrackingPage> createState() => _PaymentTrackingPageState();
}

class _PaymentTrackingPageState extends State<PaymentTrackingPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> paymentRecords = [];
  List<Map<String, dynamic>> students = [];
  bool isLoading = true;
  String? classId;
  String selectedAcademicYear = '';
  List<String> academicYears = [];
  Map<String, double> monthlyTotals = {};
  double grandTotal = 0;
  double totalPunishmentFees = 0;
  
  // Scroll controllers
  double _horizontalScrollOffset = 0.0;
  late final ScrollController _horizontalScrollController;
  final ScrollController _verticalController = ScrollController();

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _horizontalScrollController.addListener(_onHorizontalScroll);
    _initializeData();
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
    _verticalController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _getAdminClass();
    await _getAcademicYears();
    await _fetchPaymentRecords();
  }

  Future<void> _getAdminClass() async {
    try {
      final adminResponse = await supabase
          .from("users")
          .select("class_id")
          .eq("email", widget.adminEmail)
          .single();

      if (adminResponse != null && adminResponse["class_id"] != null) {
        setState(() {
          classId = adminResponse["class_id"] as String;
        });
      }
    } catch (e) {
      debugPrint("Error getting admin class: $e");
    }
  }

  Future<void> _getAcademicYears() async {
    if (classId == null) return;
    
    try {
      final response = await supabase
          .from("payment_tracking")
          .select('academic_year')
          .eq('class_id', classId as Object)
          .order('academic_year', ascending: false);

      final years = response.map((e) => e['academic_year'] as String).toSet().toList();
      setState(() {
        academicYears = years;
        if (years.isNotEmpty) {
          selectedAcademicYear = years.first;
        } else {
          // Set current Ethiopian year if no records
          selectedAcademicYear = '2015'; // Default to 2015 E.C.
        }
      });
    } catch (e) {
      debugPrint("Error getting academic years: $e");
      setState(() {
        selectedAcademicYear = '2015';
      });
    }
  }

  Future<void> _fetchPaymentRecords() async {
    if (classId == null) return;

    setState(() => isLoading = true);

    try {
      // First get all students
      final studentsResponse = await supabase
          .from("students")
          .select("id, first_name, last_name, phone_number1")
          .eq("grade_id", classId as Object)
          .order('first_name');

      students = List<Map<String, dynamic>>.from(studentsResponse);

      // Then get payment records for selected academic year
      final paymentsResponse = await supabase
          .from("payment_tracking")
          .select()
          .eq("class_id", classId as Object)
          .eq("academic_year", selectedAcademicYear);

      paymentRecords = List<Map<String, dynamic>>.from(paymentsResponse);

      // Calculate totals
      _calculateTotals();

      setState(() => isLoading = false);
    } catch (e) {
      debugPrint("Error fetching payment records: $e");
      setState(() => isLoading = false);
    }
  }

  void _calculateTotals() {
    monthlyTotals = {};
    grandTotal = 0;
    totalPunishmentFees = 0;

    for (var month in ETHIOPIAN_MONTHS) {
      monthlyTotals[month['key']] = 0;
    }

    for (var payment in paymentRecords) {
      for (var month in ETHIOPIAN_MONTHS) {
        final monthKey = month['key'];
        final isPaid = payment['${monthKey}_paid'] ?? false;
        if (isPaid) {
          monthlyTotals[monthKey] = (monthlyTotals[monthKey] ?? 0) + (payment['monthly_fee'] ?? 500);
        }
      }
      totalPunishmentFees += payment['total_punishment_fees'] ?? 0;
      grandTotal += payment['total_amount'] ?? 0;
    }
  }

  Future<void> _updatePaymentStatus(String studentId, String monthKey, bool value) async {
    try {
      // Check if record exists
      var existingRecord = paymentRecords.firstWhere(
        (r) => r['student_id'] == studentId && r['academic_year'] == selectedAcademicYear,
        orElse: () => {},
      );

      if (existingRecord.isEmpty) {
        // Create new record
        final newRecord = {
          'student_id': studentId,
          'class_id': classId,
          'academic_year': selectedAcademicYear,
          '${monthKey}_paid': value,
          'monthly_fee': 500,
        };
        
        final response = await supabase
            .from('payment_tracking')
            .insert(newRecord)
            .select()
            .single();
        
        setState(() {
          paymentRecords.add(response);
        });
      } else {
        // Update existing record
        final recordId = existingRecord['id'];
        await supabase
            .from('payment_tracking')
            .update({'${monthKey}_paid': value})
            .eq('id', recordId);
        
        setState(() {
          existingRecord['${monthKey}_paid'] = value;
        });
      }

      _calculateTotals();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment status updated successfully', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      debugPrint("Error updating payment: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update payment: $e', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _updatePunishmentFee(String studentId, String monthKey, double amount) async {
    try {
      var existingRecord = paymentRecords.firstWhere(
        (r) => r['student_id'] == studentId && r['academic_year'] == selectedAcademicYear,
        orElse: () => {},
      );

      if (existingRecord.isEmpty) {
        // Create new record with punishment fee
        final newRecord = {
          'student_id': studentId,
          'class_id': classId,
          'academic_year': selectedAcademicYear,
          '${monthKey}_punishment_fee': amount,
          'monthly_fee': 500,
        };
        
        final response = await supabase
            .from('payment_tracking')
            .insert(newRecord)
            .select()
            .single();
        
        setState(() {
          paymentRecords.add(response);
        });
      } else {
        // Update existing record
        final recordId = existingRecord['id'];
        await supabase
            .from('payment_tracking')
            .update({'${monthKey}_punishment_fee': amount})
            .eq('id', recordId);
        
        setState(() {
          existingRecord['${monthKey}_punishment_fee'] = amount;
        });
      }

      _calculateTotals();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Punishment fee updated', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      debugPrint("Error updating punishment fee: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update punishment fee', style: GoogleFonts.dmSans()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showPunishmentFeeDialog(String studentId, String studentName, String monthKey, String monthName) {
    final TextEditingController feeController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Add Punishment Fee',
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Student: $studentName',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Month: $monthName',
              style: GoogleFonts.dmSans(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: feeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Punishment Fee Amount',
                labelStyle: GoogleFonts.dmSans(),
                border: OutlineInputBorder(),
                prefixText: 'ETB ',
              ),
              style: GoogleFonts.dmSans(),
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
              final amount = double.tryParse(feeController.text) ?? 0;
              Navigator.pop(context);
              _updatePunishmentFee(studentId, monthKey, amount);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            child: Text('Add', style: GoogleFonts.dmSans(color: Colors.white)),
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
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'የክፍያ ክትትል',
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
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loading Payment Records...',
                    style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
          : Column(
              children: [
               
                // Payment Table with fixed columns and scrollable months
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadow.withOpacity(0.05),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Header with fixed columns
                        _PaymentTableHeader(
                          months: ETHIOPIAN_MONTHS,
                          scrollOffset: _horizontalScrollOffset,
                        ),
                        
                        // Body with vertical and horizontal scrolling
                        Expanded(
                          child: _PaymentTableBody(
                            students: students,
                            paymentRecords: paymentRecords,
                            months: ETHIOPIAN_MONTHS,
                            onPaymentStatusChanged: _updatePaymentStatus,
                            onPunishmentFeeTap: _showPunishmentFeeDialog,
                            horizontalScrollController: _horizontalScrollController,
                            verticalController: _verticalController,
                          ),
                        ),
                        
                        // Footer with monthly totals
                        _PaymentTableFooter(
                          months: ETHIOPIAN_MONTHS,
                          monthlyTotals: monthlyTotals,
                          totalPunishmentFees: totalPunishmentFees,
                          grandTotal: grandTotal,
                          scrollOffset: _horizontalScrollOffset,
                        ),
                      ],
                    ),
                  ),
                ),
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
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Total Regular',
                          'ETB ${(grandTotal - totalPunishmentFees).toStringAsFixed(2)}',
                          Icons.payment,
                          AppColors.success,
                        ),
                      ),
                      Expanded(
                        child: _buildSummaryCard(
                          'Punishment Fees',
                          'ETB ${totalPunishmentFees.toStringAsFixed(2)}',
                          Icons.warning,
                          AppColors.warning,
                        ),
                      ),
                      Expanded(
                        child: _buildSummaryCard(
                          'Grand Total',
                          'ETB ${grandTotal.toStringAsFixed(2)}',
                          Icons.account_balance_wallet,
                          AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                
              ],
            ),
    );
  }

  Widget _buildSummaryCard(String title, String amount, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          amount,
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: color,
          ),
        ),
        Text(
          title,
          style: GoogleFonts.dmSans(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// Separate widget for table header (fixed No. and Student Name columns)
class _PaymentTableHeader extends StatelessWidget {
  final List<Map<String, dynamic>> months;
  final double scrollOffset;

  const _PaymentTableHeader({
    required this.months,
    required this.scrollOffset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      color: AppColors.primary.withOpacity(0.1),
      child: Stack(
        children: [
          // Fixed "No." column
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 50,
              color: AppColors.primary.withOpacity(0.1),
              child: const Center(
                child: Text(
                  "No.",
                  style: TextStyle(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          
          // Fixed "Student Name" column
          Positioned(
            left: 50,
            top: 0,
            bottom: 0,
            child: Container(
              width: 180,
              color: AppColors.primary.withOpacity(0.1),
              child: const Center(
                child: Text(
                  "Student Name",
                  style: TextStyle(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          
          // Scrollable month headers
          Positioned(
            left: 230, // 50 (No.) + 180 (Name)
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: MediaQuery.of(context).size.width - 292, // Account for padding
              child: ClipRect(
                child: OverflowBox(
                  maxWidth: double.infinity,
                  alignment: Alignment.topLeft,
                  child: Transform.translate(
                    offset: Offset(-scrollOffset, 0),
                    child: Row(
                      children: [
                        ...months.map((month) => _buildMonthHeader(month['name'])),
                        
                        // Total columns (these will scroll too)
                        _buildTotalHeader('Regular\nTotal', width: 90),
                        _buildTotalHeader('Punishment\nTotal', width: 90),
                        _buildTotalHeader('Grand\nTotal', width: 90),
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

  Widget _buildMonthHeader(String monthName) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            monthName,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalHeader(String text, {required double width}) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            fontSize: 11,
            color: AppColors.primary,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ),
    );
  }
}

// Table body with fixed columns and scrollable content
class _PaymentTableBody extends StatefulWidget {
  final List<Map<String, dynamic>> students;
  final List<Map<String, dynamic>> paymentRecords;
  final List<Map<String, dynamic>> months;
  final Function(String, String, bool) onPaymentStatusChanged;
  final Function(String, String, String, String) onPunishmentFeeTap;
  final ScrollController horizontalScrollController;
  final ScrollController verticalController;

  const _PaymentTableBody({
    required this.students,
    required this.paymentRecords,
    required this.months,
    required this.onPaymentStatusChanged,
    required this.onPunishmentFeeTap,
    required this.horizontalScrollController,
    required this.verticalController,
  });

  @override
  State<_PaymentTableBody> createState() => _PaymentTableBodyState();
}

class _PaymentTableBodyState extends State<_PaymentTableBody> {
  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: widget.verticalController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: widget.verticalController,
        scrollDirection: Axis.vertical,
        child: SizedBox(
          height: widget.students.length * 80.0,
          child: Row(
            children: [
              // Fixed "No." column
              Container(
                width: 50,
                child: Column(
                  children: [
                    ...widget.students.asMap().entries.map((entry) {
                      final index = entry.key;
                      return Container(
                        height: 80,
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
              
              // Fixed "Student Name" column
              Container(
                width: 180,
                child: Column(
                  children: [
                    ...widget.students.map((student) {
                      final studentName = '${student['first_name']} ${student['last_name']}';
                      return Container(
                        height: 80,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.border.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Center(
                            child: Text(
                              studentName,
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              
              // Scrollable months and totals
              Expanded(
                child: SingleChildScrollView(
                  controller: widget.horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    children: [
                      ...widget.students.map((student) {
                        final studentId = student['id'];
                        final studentName = '${student['first_name']} ${student['last_name']}';
                        
                        final paymentRecord = widget.paymentRecords.firstWhere(
                          (r) => r['student_id'] == studentId,
                          orElse: () => {},
                        );
                        
                        return Container(
                          height: 80,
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
                              // Month columns
                              ...widget.months.map((month) {
                                final monthKey = month['key'];
                                final isPaid = paymentRecord['${monthKey}_paid'] ?? false;
                                final punishmentFee = paymentRecord['${monthKey}_punishment_fee'] ?? 0;
                                
                                return Container(
                                  width: 150,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Paid checkbox
                                      Checkbox(
                                        value: isPaid,
                                        onChanged: (value) {
                                          widget.onPaymentStatusChanged(
                                            studentId,
                                            monthKey,
                                            value ?? false,
                                          );
                                        },
                                        activeColor: AppColors.success,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      
                                      // Punishment fee and add button
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          if (punishmentFee > 0)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.warning.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '${punishmentFee.toStringAsFixed(0)}',
                                                style: GoogleFonts.dmSans(
                                                  fontSize: 9,
                                                  color: AppColors.warning,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.add_circle_outline,
                                              color: AppColors.warning,
                                              size: 16,
                                            ),
                                            onPressed: () {
                                              widget.onPunishmentFeeTap(
                                                studentId,
                                                studentName,
                                                monthKey,
                                                month['name'],
                                              );
                                            },
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            iconSize: 16,
                                          ),
                                        ],
                                      ),
                                    
                                    ],
                                  ),
                                );
                              }),
                              
                              // Total Regular column
                              Container(
                                width: 90,
                                padding: const EdgeInsets.all(8),
                                child: Center(
                                  child: Text(
                                    'ETB ${paymentRecord['total_regular_fees']?.toStringAsFixed(2) ?? '0.00'}',
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.success,
                                      fontSize: 11,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              
                              // Total Punishment column
                              Container(
                                width: 90,
                                padding: const EdgeInsets.all(8),
                                child: Center(
                                  child: Text(
                                    'ETB ${paymentRecord['total_punishment_fees']?.toStringAsFixed(2) ?? '0.00'}',
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.warning,
                                      fontSize: 11,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              
                              // Grand Total column
                              Container(
                                width: 90,
                                padding: const EdgeInsets.all(8),
                                child: Center(
                                  child: Text(
                                    'ETB ${paymentRecord['total_amount']?.toStringAsFixed(2) ?? '0.00'}',
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      fontSize: 11,
                                    ),
                                    textAlign: TextAlign.center,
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
}

// Footer with monthly totals (fixed columns + scrollable totals)
class _PaymentTableFooter extends StatelessWidget {
  final List<Map<String, dynamic>> months;
  final Map<String, double> monthlyTotals;
  final double totalPunishmentFees;
  final double grandTotal;
  final double scrollOffset;

  const _PaymentTableFooter({
    required this.months,
    required this.monthlyTotals,
    required this.totalPunishmentFees,
    required this.grandTotal,
    required this.scrollOffset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      color: AppColors.primary.withOpacity(0.1),
      child: Stack(
        children: [
          // Fixed "Total" label for No. column
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 50,
              color: AppColors.primary.withOpacity(0.1),
              child: const Center(
                child: Text(
                  "",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          
          // Fixed "Total" label for Student Name column
          Positioned(
            left: 50,
            top: 0,
            bottom: 0,
            child: Container(
              width: 180,
              color: AppColors.primary.withOpacity(0.1),
              child: const Center(
                child: Text(
                  "Monthly Totals",
                  style: TextStyle(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          
          // Scrollable totals
          Positioned(
            left: 230,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: MediaQuery.of(context).size.width - 262,
              child: ClipRect(
                child: OverflowBox(
                  maxWidth: double.infinity,
                  alignment: Alignment.topLeft,
                  child: Transform.translate(
                    offset: Offset(-scrollOffset, 0),
                    child: Row(
                      children: [
                        ...months.map((month) {
                          final monthTotal = monthlyTotals[month['key']] ?? 0;
                          return Container(
                            width: 100,
                            padding: const EdgeInsets.all(8),
                            child: Center(
                              child: Text(
                                'ETB ${monthTotal.toStringAsFixed(2)}',
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                  color: AppColors.primary,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          );
                        }),
                        
                        // Empty cells for total columns (they have their own totals)
                        Container(width: 90),
                        Container(
                          width: 90,
                          child: Center(
                            child: Text(
                              'ETB ${totalPunishmentFees.toStringAsFixed(2)}',
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.warning,
                                fontSize: 11,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        Container(
                          width: 90,
                          child: Center(
                            child: Text(
                              'ETB ${grandTotal.toStringAsFixed(2)}',
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                fontSize: 11,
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