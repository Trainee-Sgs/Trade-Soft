import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryMid = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const white = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFD0DCF0);
  static const iconBg = Color(0xFFE8EEF8);
  static const iconColor = Color(0xFF2B6CB0);
  static const cyan = Color(0xFF1A4A7A);
  static const green = Color(0xFF22C55E);
  static const red = Color(0xFFEF4444);
}

class ChequeReceivedRecord {
  final int id;
  final String date;
  final String name;
  final String depositDate;
  final double paidAmount;
  final String status;
  final String remarks;

  const ChequeReceivedRecord({
    required this.id,
    required this.date,
    required this.name,
    required this.depositDate,
    required this.paidAmount,
    required this.status,
    this.remarks = '',
  });

  factory ChequeReceivedRecord.fromJson(Map<String, dynamic> j) => ChequeReceivedRecord(
        id:          int.tryParse(j['id']?.toString() ?? '') ?? 0,
        date:        j['date']?.toString() ?? '',
        name:        j['name']?.toString() ?? '',
        depositDate: j['d_date']?.toString() ?? '',
        paidAmount:  double.tryParse(j['amount']?.toString() ?? j['total']?.toString() ?? '') ?? 0.0,
        status:      j['status']?.toString() ?? '',
        remarks:     j['remark']?.toString() ?? '',
      );
}

// ─── Small helpers for dialog layout ─────────────────────────────────────────
class _DialogRow extends StatelessWidget {
  final String label;
  final Widget child;
  final double sw;
  const _DialogRow({
    required this.label,
    required this.child,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: sw * 0.280,
          child: Text(
            label,
            style: TextStyle(
              fontSize: sw * 0.036,
              color: AppColors.textMid,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _DialogField extends StatelessWidget {
  final Widget child;
  final double sw;
  const _DialogField({required this.child, required this.sw});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.030,
        vertical: sw * 0.022,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FC),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(sw * 0.022),
      ),
      child: child,
    );
  }
}

// ─── Main Page ───────────────────────────────────────────────────────────────
class ChequeReceivedPage extends StatefulWidget {
  const ChequeReceivedPage({super.key});

  @override
  State<ChequeReceivedPage> createState() => _ChequeReceivedPageState();
}

class _ChequeReceivedPageState extends State<ChequeReceivedPage> {
  List<ChequeReceivedRecord> _records = [];
  bool _isLoading = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchChequeReceived();
  }

  Future<void> _fetchChequeReceived() async {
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
        'type': '104',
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
            _records = list.map((e) => ChequeReceivedRecord.fromJson(e)).toList();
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

  Future<void> _submitChequeReceive(int receiptNo, String payAcc, String chqDate) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '105',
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
              const SnackBar(content: Text('Cheque received successfully!'), backgroundColor: AppColors.green),
            );
          }
          _fetchChequeReceived();
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to receive cheque';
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

  Future<void> _showReceiveChequeDialog(ChequeReceivedRecord record, String remarks) async {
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
                // ── Blue Header ─────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.048,
                    vertical: sw * 0.042,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1A4A7A), AppColors.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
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
                        'Cheque',
                        style: TextStyle(
                          fontSize: sw * 0.050,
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

                // ── Body ────────────────────────────────────────────────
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
                      // ── Date Row ──────────────────────────────────────
                      _DialogRow(
                        label: 'Date',
                        sw: sw,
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
                          child: _DialogField(
                            sw: sw,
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
                      SizedBox(height: sh * 0.018),

                      // ── Pay Account Row ───────────────────────────────
                      _DialogRow(
                        label: 'Pay account',
                        sw: sw,
                        child: _DialogField(
                          sw: sw,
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
                                        maxLines: 1,
                                        softWrap: false,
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
                      SizedBox(height: sh * 0.030),

                      // ── Save Button ───────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: selectedAccount == null
                              ? null
                              : () async {
                                  Navigator.of(ctx).pop();
                                  await _submitChequeReceive(
                                    record.id,
                                    selectedAccount!['id']?.toString() ?? '',
                                    selectedDate,
                                  );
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
                  onPressed: _fetchChequeReceived,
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
        onRefresh: _fetchChequeReceived,
        color: AppColors.primaryLight,
        child: _records.isEmpty
            ? const Center(
                child: Text('No cheque received records found', style: TextStyle(color: AppColors.textMid, fontSize: 14)),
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
                  onApprove: (remarks) async {
                    await _showReceiveChequeDialog(_records[i], remarks);
                  },
                  onReject: (remarks) {
                    // TODO: handle reject
                  },
                ),
              ),
      ),
    );
  }
}

// ─── Card ────────────────────────────────────────────────────────────────────
class _ChequeCard extends StatefulWidget {
  final ChequeReceivedRecord record;
  final void Function(String remarks) onApprove;
  final void Function(String remarks) onReject;

  const _ChequeCard({
    required this.record,
    required this.onApprove,
    required this.onReject,
  });

  @override
  State<_ChequeCard> createState() => _ChequeCardState();
}

class _ChequeCardState extends State<_ChequeCard> {
  late final TextEditingController _remarksCtrl;

  @override
  void initState() {
    super.initState();
    _remarksCtrl = TextEditingController(text: widget.record.remarks);
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FC),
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
          // ── Header (status badge removed) ────────────────────────────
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
                    'Receipt No. ${widget.record.id}',
                    style: TextStyle(
                      fontSize: sw * 0.042,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                // ← Status badge intentionally removed
              ],
            ),
          ),

          Divider(height: 1, thickness: 1, color: AppColors.border),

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
                        value: widget.record.name,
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
                        value: widget.record.date,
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
                        value: widget.record.depositDate,
                        sw: sw,
                        sh: sh,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.savings_rounded,
                        label: 'Paid Amount',
                        value:
                            '₹${widget.record.paidAmount.toStringAsFixed(0)}',
                        valueColor: AppColors.cyan,
                        sw: sw,
                        sh: sh,
                        alignRight: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: sh * 0.014),

                Text(
                  'Remarks',
                  style: TextStyle(
                    fontSize: sw * 0.032,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                SizedBox(height: sh * 0.008),

                TextField(
                  controller: _remarksCtrl,
                  maxLines: 3,
                  style: TextStyle(
                    fontSize: sw * 0.030,
                    color: AppColors.textMid,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter remarks...',
                    hintStyle: TextStyle(
                      fontSize: sw * 0.030,
                      color: AppColors.textLight,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F7FC),
                    contentPadding: EdgeInsets.all(sw * 0.030),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(sw * 0.022),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(sw * 0.022),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(sw * 0.022),
                      borderSide: const BorderSide(
                        color: AppColors.primaryLight,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Approve / Reject buttons ─────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(sw * 0.038, 0, sw * 0.038, sw * 0.038),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => widget.onApprove(_remarksCtrl.text),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Approve',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(sw * 0.026),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: sw * 0.030),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => widget.onReject(_remarksCtrl.text),
                    icon: const Icon(
                      Icons.cancel_outlined,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Reject',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(sw * 0.026),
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
  }
}

// ─── Field Tile ──────────────────────────────────────────────────────────────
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
