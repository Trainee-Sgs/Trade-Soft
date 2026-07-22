import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

class AppColors {
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF0F4F8);
  static const white = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const iconBg = Color(0xFFEEF2FF);
  static const iconColor = Color(0xFF5C6BC0);
  static const green = Color(0xFF22C55E);
  static const red = Color(0xFFEF4444);
}

class ChequeIssueRecord {
  final int receiptNo;
  final String date;
  final String name;
  final String remarks;
  final String depositDate;
  final double paidAmount;
  final String status;

  const ChequeIssueRecord({
    required this.receiptNo,
    required this.date,
    required this.name,
    required this.remarks,
    required this.depositDate,
    required this.paidAmount,
    required this.status,
  });

  factory ChequeIssueRecord.fromJson(Map<String, dynamic> j) => ChequeIssueRecord(
        receiptNo:   int.tryParse(j['id']?.toString() ?? '') ?? 0,
        date:        j['date']?.toString() ?? '',
        name:        j['name']?.toString() ?? '',
        remarks:     j['remark']?.toString() ?? '',
        depositDate: j['d_date']?.toString() ?? '',
        paidAmount:  double.tryParse(j['amount']?.toString() ?? j['total']?.toString() ?? '') ?? 0.0,
        status:      j['status']?.toString() ?? '',
      );
}

class ChequeIssuePage extends StatefulWidget {
  const ChequeIssuePage({super.key});

  @override
  State<ChequeIssuePage> createState() => _ChequeIssuePageState();
}

class _ChequeIssuePageState extends State<ChequeIssuePage> {
  List<ChequeIssueRecord> _records = [];
  bool _isLoading = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchChequeIssues();
  }

  Future<void> _fetchChequeIssues() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '102',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          final list = parsed['data'] as List? ?? [];
          setState(() {
            _records = list.map((e) => ChequeIssueRecord.fromJson(e)).toList();
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'No data found';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error: $e';
        _isLoading = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryLight),
        ),
      );
    }

    if (_errorMsg != null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _errorMsg!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.red, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _fetchChequeIssues,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryLight),
                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
                )
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: RefreshIndicator(
        onRefresh: _fetchChequeIssues,
        color: AppColors.primaryLight,
        child: _records.isEmpty
            ? const Center(
                child: Text('No cheque issue records found', style: TextStyle(color: AppColors.textMid, fontSize: 14)),
              )
            : ListView.separated(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.040,
                  vertical: sh * 0.018,
                ),
                itemCount: _records.length,
                separatorBuilder: (_, _) => SizedBox(height: sh * 0.016),
                itemBuilder: (_, i) => _ChequeCard(
                  record: _records[i],
                  onAction: () => _showIssueChequeDialog(_records[i]),
                ),
              ),
      ),
    );
  }

  // ─── Issue Cheque Dialog (type: 103) ──────────────────────────────────────
  Future<void> _showIssueChequeDialog(ChequeIssueRecord record) async {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    // Pre-fill date with today's date
    final now = DateTime.now();
    String selectedDate =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';

    List<Map<String, dynamic>> accounts = [];
    bool isLoadingAccounts = true;
    Map<String, dynamic>? selectedAccount;

    // Fetch accounts (type: 59)
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '59',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          final list = parsed['data'] as List? ?? [];
          accounts = list.map((e) => e as Map<String, dynamic>).toList();
        }
      }
    } catch (e) {
      debugPrint('Error fetching accounts: $e');
    } finally {
      isLoadingAccounts = false;
    }

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(sw * 0.040),
            ),
            elevation: 12,
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.048,
                    vertical: sw * 0.042,
                  ),
                  decoration: const BoxDecoration(color: AppColors.primaryLight),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(sw * 0.020),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(sw * 0.020),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white,
                          size: sw * 0.048,
                        ),
                      ),
                      SizedBox(width: sw * 0.026),
                      Text(
                        'Issue Cheque',
                        style: TextStyle(
                          fontSize: sw * 0.045,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: EdgeInsets.all(sw * 0.016),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(sw * 0.018),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: sw * 0.040,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Body
                Container(
                  color: Colors.white,
                  padding: EdgeInsets.fromLTRB(
                    sw * 0.050,
                    sh * 0.026,
                    sw * 0.050,
                    sw * 0.050,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Date Row
                      Row(
                        children: [
                          SizedBox(
                            width: sw * 0.240,
                            child: Text(
                              'Cheque Date',
                              style: TextStyle(
                                fontSize: sw * 0.034,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2035),
                                );
                                if (picked != null) {
                                  setDlgState(() {
                                    selectedDate =
                                        '${picked.day.toString().padLeft(2, '0')}-'
                                        '${picked.month.toString().padLeft(2, '0')}-'
                                        '${picked.year}';
                                  });
                                }
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: sw * 0.030, vertical: sw * 0.024),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(sw * 0.018),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        selectedDate,
                                        style: TextStyle(
                                          fontSize: sw * 0.036,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      color: AppColors.primaryLight,
                                      size: sw * 0.040,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: sh * 0.018),

                      // Pay Account Row
                      Row(
                        children: [
                          SizedBox(
                            width: sw * 0.240,
                            child: Text(
                              'Pay account',
                              style: TextStyle(
                                fontSize: sw * 0.034,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: sw * 0.030),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(sw * 0.018),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<Map<String, dynamic>>(
                                  value: selectedAccount,
                                  isExpanded: true,
                                  hint: Text(
                                    isLoadingAccounts ? 'Loading...' : 'Select Option',
                                    style: TextStyle(
                                      fontSize: sw * 0.036,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.primaryLight,
                                  ),
                                  items: accounts
                                      .map(
                                        (a) => DropdownMenuItem(
                                          value: a,
                                          child: Text(
                                            a['name']?.toString() ?? '',
                                            style: TextStyle(
                                              fontSize: sw * 0.036,
                                              color: AppColors.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: isLoadingAccounts
                                      ? null
                                      : (v) => setDlgState(() => selectedAccount = v),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: sh * 0.030),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: selectedAccount == null
                              ? null
                              : () async {
                                  Navigator.of(ctx).pop();
                                  await _submitChequeIssue(record.receiptNo, selectedAccount!['id'], selectedDate);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            disabledBackgroundColor: AppColors.border,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: sh * 0.018),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(sw * 0.026),
                            ),
                          ),
                          child: Text(
                            'SAVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: sw * 0.038,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitChequeIssue(int receiptNo, String payAcc, String chqDate) async {
    setState(() => _isLoading = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '103',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'rno': receiptNo.toString(),
        'action': '1',
        'pay_acc': payAcc,
        'chq_date': chqDate,
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cheque issued successfully!'), backgroundColor: AppColors.green),
            );
          }
          _fetchChequeIssues();
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to issue cheque';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error: $e';
        _isLoading = false;
      });
    }
  }
}

class _ChequeCard extends StatelessWidget {
  final ChequeIssueRecord record;
  final VoidCallback onAction;
  const _ChequeCard({required this.record, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(sw * 0.034),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(sw * 0.032),
            child: Row(
              children: [
                Container(
                  width: sw * 0.110,
                  height: sw * 0.110,
                  decoration: BoxDecoration(
                    color: AppColors.iconBg,
                    borderRadius: BorderRadius.circular(sw * 0.026),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.iconColor,
                    size: sw * 0.058,
                  ),
                ),
                SizedBox(width: sw * 0.030),
                Expanded(
                  child: Text(
                    'Receipt No. ${record.receiptNo}',
                    style: TextStyle(
                      fontSize: sw * 0.042,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                _StatusBadge(status: record.status, sw: sw),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: AppColors.border),

          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.032,
              vertical: sh * 0.016,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Name',
                        value: record.name,
                        sw: sw,
                        sh: sh,
                        softWrap: true,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.calendar_month_rounded,
                        label: 'Date',
                        value: record.date,
                        sw: sw,
                        sh: sh,
                        alignRight: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: sh * 0.012),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.account_balance_rounded,
                        label: 'Deposit Date',
                        value: record.depositDate,
                        sw: sw,
                        sh: sh,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.savings_rounded,
                        label: 'Paid Amount',
                        value: '₹${record.paidAmount.toStringAsFixed(0)}',
                        valueColor: const Color(0xFF17A2B8),
                        sw: sw,
                        sh: sh,
                        alignRight: true,
                      ),
                    ),
                  ],
                ),

                if (record.remarks.isNotEmpty) ...[
                  SizedBox(height: sh * 0.014),
                  const Divider(height: 1, color: AppColors.border),
                  SizedBox(height: sh * 0.012),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notes_rounded,
                        size: sw * 0.038,
                        color: AppColors.iconColor,
                      ),
                      SizedBox(width: sw * 0.020),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Remarks',
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                color: AppColors.textMid,
                              ),
                            ),
                            SizedBox(height: sh * 0.003),
                            Text(
                              record.remarks,
                              style: TextStyle(
                                fontSize: sw * 0.032,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                // Action button at bottom of card
                SizedBox(height: sh * 0.014),
                const Divider(height: 1, color: AppColors.border),
                SizedBox(height: sh * 0.012),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    child: const Text('ISSUE CHEQUE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                  ),
                ),

                SizedBox(height: sh * 0.004),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final double sw, sh;
  final bool alignRight;
  final bool softWrap;

  const _FieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sw,
    required this.sh,
    this.valueColor,
    this.alignRight = false,
    this.softWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: sw * 0.082,
          height: sw * 0.082,
          decoration: BoxDecoration(
            color: AppColors.iconBg,
            borderRadius: BorderRadius.circular(sw * 0.020),
          ),
          child: Icon(icon, color: AppColors.iconColor, size: sw * 0.042),
        ),
        SizedBox(width: sw * 0.022),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: sw * 0.026,
                  color: AppColors.textMid,
                ),
              ),
              SizedBox(height: sh * 0.003),
              Text(
                value,
                softWrap: softWrap,
                overflow: softWrap
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: sw * 0.034,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return alignRight
        ? Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [Flexible(child: content)],
          )
        : content;
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final double sw;
  const _StatusBadge({required this.status, required this.sw});

  Color get _bg {
    switch (status) {
      case 'Received':
        return const Color(0xFFD1FAE5);
      case 'Cancelled':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFFEF3C7);
    }
  }

  Color get _text {
    switch (status) {
      case 'Received':
        return const Color(0xFF065F46);
      case 'Cancelled':
        return const Color(0xFF991B1B);
      default:
        return const Color(0xFF92400E);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.030,
        vertical: sw * 0.014,
      ),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(sw * 0.040),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: sw * 0.028,
          fontWeight: FontWeight.w700,
          color: _text,
        ),
      ),
    );
  }
}
