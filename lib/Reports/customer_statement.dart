import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trade_soft/shared_preference.dart';

// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═  
//  CUSTOMER STATEMENT PAGE
// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═  

class _AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
}

// ── Customer Model ────────────────────────────────────────────────────────────
class _CustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const _CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory _CustomerModel.fromJson(Map<String, dynamic> json) => _CustomerModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString().trim() ?? '',
    mobile: json['mobile']?.toString() ?? '',
    address: json['address']?.toString().trim() ?? '',
  );
}

// ── Statement Item Model ──────────────────────────────────────────────────────
class _StatementItem {
  final int sno;
  final String date;
  final String ref;
  final String transType;
  final String particulars;
  final double debit;
  final double credit;
  final double balance;

  const _StatementItem({
    required this.sno,
    required this.date,
    required this.ref,
    required this.transType,
    required this.particulars,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  factory _StatementItem.fromJson(Map<String, dynamic> json) {
    final rawDebit = json['debit'];
    final rawCredit = json['credit'];

    double debitVal = 0;
    if (rawDebit is num) {
      debitVal = rawDebit.toDouble();
    } else if (rawDebit is String && rawDebit.isNotEmpty) {
      debitVal = double.tryParse(rawDebit) ?? 0;
    }

    double creditVal = 0;
    if (rawCredit is num) {
      creditVal = rawCredit.toDouble();
    } else if (rawCredit is String && rawCredit.isNotEmpty) {
      creditVal = double.tryParse(rawCredit) ?? 0;
    }

    return _StatementItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      ref: json['ref']?.toString() ?? '',
      transType: json['trans_type']?.toString() ?? '',
      particulars: json['particulars']?.toString() ?? '',
      debit: debitVal,
      credit: creditVal,
      balance: double.tryParse(json['balance']?.toString() ?? '') ?? 0,
    );
  }
}

// ── Customer Statement Report Model ───────────────────────────────────────────
class _CustomerStatementReport {
  final double openingBalance;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final List<_StatementItem> data;

  const _CustomerStatementReport({
    required this.openingBalance,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    required this.data,
  });

  factory _CustomerStatementReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerStatementReport(
      openingBalance:
          double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0,
      totalDebit: double.tryParse(json['total_debit']?.toString() ?? '') ?? 0,
      totalCredit: double.tryParse(json['total_credit']?.toString() ?? '') ?? 0,
      closingBalance:
          double.tryParse(json['closing_balance']?.toString() ?? '') ?? 0,
      data: list
          .map((e) => _StatementItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class CustomerStatementPage extends StatefulWidget {
  final VoidCallback? onBack;
  const CustomerStatementPage({super.key, this.onBack});
  @override
  State<CustomerStatementPage> createState() => _CustomerStatementPageState();
}

class _CustomerStatementPageState extends State<CustomerStatementPage> {
  // false = ADD NEW (filter form), true = VIEW LIST
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _reportType = 'Simple';
  String _ssOption = 'Include SS';
  String _destination = 'EXCEL';
  final _customerCtrl = TextEditingController();

  // Customer Autocomplete search state
  List<_CustomerModel> _customers = [];
  bool _searchingCustomers = false;
  _CustomerModel? _selectedCustomer;

  // Statement Report state
  _CustomerStatementReport? _report;
  String? _reportError;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _isLoading = false;
  int _currentPage = 0;
  static const int _pageSize = 10;

  Future<void> _searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _customers = [];
        _searchingCustomers = false;
      });
      return;
    }
    setState(() {
      _searchingCustomers = true;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': (cid == 0 || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'type': '56',
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'search': q,
      };

      debugPrint('[Customer Statement] Search Request payload: $body');
      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint('[Customer Statement] Search Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          setState(() {
            _customers = list.map((e) => _CustomerModel.fromJson(e)).toList();
            _searchingCustomers = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('[Customer Statement] Search error: $e');
    }
    setState(() {
      _searchingCustomers = false;
    });
  }

  Future<void> _fetchStatementReport() async {
    if (_selectedCustomer == null) return;
    setState(() {
      _isLoading = true;
      _reportError = null;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '84',
        'cid': (cid == 0 || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'customer statement',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'report_mode': _reportType == 'Simple' ? 'simple' : 'detail',
        'ss_filter': _ssOption == 'Include SS' ? 'include' : 'exclude',
        'cus_id': _selectedCustomer!.id,
      };

      debugPrint('[Customer Statement] Fetching report with: $body');
      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('[Customer Statement] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _CustomerStatementReport.fromJson(json);
            debugPrint(
              '[Customer Statement] Parsed openingBalance: ${_report?.openingBalance}',
            );
            debugPrint(
              '[Customer Statement] Parsed totalDebit: ${_report?.totalDebit}',
            );
            debugPrint(
              '[Customer Statement] Parsed totalCredit: ${_report?.totalCredit}',
            );
            debugPrint(
              '[Customer Statement] Parsed closingBalance: ${_report?.closingBalance}',
            );
            _isLoading = false;
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
          return;
        } else {
          setState(() {
            _reportError =
                json['message']?.toString() ?? 'Failed to load report';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _reportError = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _reportError = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _customerCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.year}';

  Future<void> _pickDate(bool isTo) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isTo ? _toDate : _fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _AppColors.primaryLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isTo ? _toDate = picked : _fromDate = picked);
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Widget _lbl(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 14),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: _AppColors.textDark,
      ),
    ),
  );

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: _AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: _AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5),
    ),
  );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val,
        onChanged: fn,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: _AppColors.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
        decoration: _dec(''),
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _dateTile(DateTime dt, bool isTo) => GestureDetector(
    onTap: () => _pickDate(isTo),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 14,
            color: _AppColors.textMid,
          ),
          const SizedBox(width: 8),
          Text(
            _fmt(dt),
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
          ),
        ],
      ),
    ),
  );

  // ── ADD NEW Body ───────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date Range
        _lbl('Date Range'),
        Row(
          children: [
            Expanded(child: _dateTile(_fromDate, false)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '–',
                style: TextStyle(fontSize: 16, color: _AppColors.textMid),
              ),
            ),
            Expanded(child: _dateTile(_toDate, true)),
          ],
        ),

        // Report Type
        _lbl('Report Type'),
        _dd(_reportType, [
          'Simple',
          'Detailed',
        ], (v) => setState(() => _reportType = v!)),

        // SS Option
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _AppColors.border),
          ),
          child: Row(
            children: [
              Radio<String>(
                value: 'Include SS',
                groupValue: _ssOption,
                onChanged: (v) => setState(() => _ssOption = v!),
                activeColor: _AppColors.primaryLight,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Text(
                'Include SS',
                style: TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              ),
              const SizedBox(width: 16),
              Radio<String>(
                value: 'Exclude SS',
                groupValue: _ssOption,
                onChanged: (v) => setState(() => _ssOption = v!),
                activeColor: _AppColors.primaryLight,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Text(
                'Exclude SS',
                style: TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              ),
            ],
          ),
        ),

        // Customer Name
        _lbl('Customer Name'),
        TextField(
          controller: _customerCtrl,
          style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
          decoration: _dec('Search customer name...'),
          onChanged: _searchCustomers,
        ),

        if (_searchingCustomers)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _AppColors.primaryLight,
                ),
              ),
            ),
          ),

        if (_customers.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: _customers.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: _AppColors.border),
              itemBuilder: (context, index) {
                final c = _customers[index];
                return ListTile(
                  dense: true,
                  title: Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: _AppColors.textDark,
                    ),
                  ),
                  subtitle: c.mobile.isNotEmpty
                      ? Text(
                          c.mobile,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _AppColors.textMid,
                          ),
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedCustomer = c;
                      _customerCtrl.text = c.name;
                      _customers = [];
                    });
                  },
                );
              },
            ),
          ),

        if (_reportError != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              _reportError!,
              style: const TextStyle(
                color: _AppColors.red,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        // Destination
        _lbl('Destination'),
        _dd(_destination, [
          'EXCEL',
          'PDF',
          'SCREEN',
        ], (v) => setState(() => _destination = v!)),

        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading || _selectedCustomer == null
                ? null
                : _fetchStatementReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: _AppColors.primaryLight,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _AppColors.border,
              disabledForegroundColor: _AppColors.textLight,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'DISPLAY',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
      ],
    ),
  );

  // ── VIEW LIST Helpers ──────────────────────────────────────────────────────
  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(0);
    String result = '';
    int count = 0;
    for (int i = parts.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) {
        result = ',$result';
      }
      result = parts[i] + result;
      count++;
    }
    return 'Rs. $result';
  }

  Widget _buildHeaderCell(String text, {bool alignRight = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    child: Text(
      text,
      textAlign: alignRight ? TextAlign.right : TextAlign.left,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
  );

  Widget _buildDataCell(
    String text, {
    bool alignRight = false,
    bool isBold = false,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    child: Text(
      text,
      textAlign: alignRight ? TextAlign.right : TextAlign.left,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
        color: color ?? _AppColors.textDark,
      ),
    ),
  );

  Widget _buildTotalRow() {
    final double closing = _report?.closingBalance ?? 0.0;
    return Padding(
      padding: const EdgeInsets.only(right: 14, bottom: 14, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'TOTAL CLOSING :  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.textMid,
                  ),
                ),
                Text(
                  _fmtAmt(closing),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationRow(int totalItems) {
    return const SizedBox.shrink();
  }

  Widget _backBar() => const SizedBox.shrink();

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double amt, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: sw * 0.026,
              fontWeight: FontWeight.bold,
              color: _AppColors.textMid,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _fmtAmt(amt),
            style: TextStyle(
              fontSize: sw * 0.030,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      );
    }

    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
            .where(
              (r) =>
                  r.particulars.toLowerCase().contains(q) ||
                  r.transType.toLowerCase().contains(q) ||
                  r.ref.toLowerCase().contains(q),
            )
            .toList();

    final pageList = list;

    return Column(
      key: const ValueKey('viewList'),
      children: [
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // ── Search bar ──
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
            sw * 0.035,
            sh * 0.012,
            sw * 0.035,
            sh * 0.012,
          ),
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _currentPage = 0;
              }),
              style: TextStyle(
                fontSize: sw * 0.033,
                color: _AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'Search particulars, type, ref...',
                hintStyle: TextStyle(
                  color: _AppColors.textLight,
                  fontSize: sw * 0.030,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: sw * 0.042,
                  color: _AppColors.textLight,
                ),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                        onTap: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                          _currentPage = 0;
                        }),
                        child: Icon(
                          Icons.close_rounded,
                          size: sw * 0.038,
                          color: _AppColors.textLight,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            children: [
              Text(
                '${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: sw * 0.030,
                  color: _AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
        _buildCustomerHeaderCard(sw, sh),
        if (_report != null)
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summaryItem(
                  'OPENING',
                  _report!.openingBalance,
                  _AppColors.primaryLight,
                ),
                summaryItem('DEBIT', _report!.totalDebit, _AppColors.red),
                summaryItem('CREDIT', _report!.totalCredit, _AppColors.green),
                summaryItem(
                  'CLOSING',
                  _report!.closingBalance,
                  _AppColors.primary,
                ),
              ],
            ),
          ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No customer statement records found',
                      style: TextStyle(
                        fontSize: 13,
                        color: _AppColors.textLight,
                      ),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: sw > 770 ? sw - 28 : 770,
                          child: Column(
                            children: [
                              Table(
                                defaultColumnWidth: const FixedColumnWidth(110),
                                columnWidths: const {
                                  0: FixedColumnWidth(90), // DATE
                                  1: FixedColumnWidth(90), // REF
                                  2: FixedColumnWidth(90), // TYPE
                                  3: FixedColumnWidth(140), // PARTICULARS
                                  4: FixedColumnWidth(90), // DEBIT
                                  5: FixedColumnWidth(90), // CREDIT
                                  6: FixedColumnWidth(100), // BALANCE
                                },
                                children: [
                                  TableRow(
                                    decoration: const BoxDecoration(
                                      color: _AppColors.primary,
                                    ),
                                    children: [
                                      _buildHeaderCell('DATE'),
                                      _buildHeaderCell('REF'),
                                      _buildHeaderCell('TYPE'),
                                      _buildHeaderCell('PARTICULARS'),
                                      _buildHeaderCell(
                                        'DEBIT',
                                        alignRight: true,
                                      ),
                                      _buildHeaderCell(
                                        'CREDIT',
                                        alignRight: true,
                                      ),
                                      _buildHeaderCell(
                                        'BALANCE',
                                        alignRight: true,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Table(
                                    defaultColumnWidth: const FixedColumnWidth(110),
                                    columnWidths: const {
                                      0: FixedColumnWidth(90), // DATE
                                      1: FixedColumnWidth(90), // REF
                                      2: FixedColumnWidth(90), // TYPE
                                      3: FixedColumnWidth(140), // PARTICULARS
                                      4: FixedColumnWidth(90), // DEBIT
                                      5: FixedColumnWidth(90), // CREDIT
                                      6: FixedColumnWidth(100), // BALANCE
                                    },
                                    border: TableBorder(
                                      horizontalInside: BorderSide(
                                        color: _AppColors.border,
                                        width: 1,
                                      ),
                                      verticalInside: BorderSide(
                                        color: _AppColors.border,
                                        width: 1,
                                      ),
                                    ),
                                    children: [
                                      TableRow(
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF8FAFC),
                                        ),
                                        children: [
                                          _buildDataCell(''),
                                          _buildDataCell(''),
                                          _buildDataCell(''),
                                          _buildDataCell(
                                            'Opening Balance',
                                            isBold: true,
                                          ),
                                          _buildDataCell(''),
                                          _buildDataCell(''),
                                          _buildDataCell(
                                            _fmtAmt(_report!.openingBalance),
                                            alignRight: true,
                                            color: _AppColors.primary,
                                          ),
                                        ],
                                      ),
                                      for (int i = 0; i < pageList.length; i++)
                                        TableRow(
                                          decoration: BoxDecoration(
                                            color: i % 2 == 0
                                                ? Colors.white
                                                : const Color(0xFFF8FAFC),
                                          ),
                                          children: [
                                            _buildDataCell(pageList[i].date),
                                            _buildDataCell(pageList[i].ref),
                                            _buildDataCell(pageList[i].transType),
                                            _buildDataCell(
                                              pageList[i].particulars,
                                              isBold: true,
                                            ),
                                            _buildDataCell(
                                              pageList[i].debit == 0
                                                  ? ''
                                                  : _fmtAmt(pageList[i].debit),
                                              alignRight: true,
                                            ),
                                            _buildDataCell(
                                              pageList[i].credit == 0
                                                  ? ''
                                                  : _fmtAmt(pageList[i].credit),
                                              alignRight: true,
                                            ),
                                            _buildDataCell(
                                              _fmtAmt(pageList[i].balance),
                                              alignRight: true,
                                              color: _AppColors.primary,
                                            ),
                                          ],
                                        ),
                                    ],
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
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),
        _buildTotalRow(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: _AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () {
            if (_showList) {
              setState(() {
                _showList = false;
              });
            } else {
              widget.onBack?.call();
            }
          },
        ),
        title: Text(
          _showList ? 'Statement' : 'Customer Statement',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: _showList ? [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 20),
            onPressed: _shareExcel,
            tooltip: 'Share Excel',
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white, size: 20),
            onPressed: _sharePdf,
            tooltip: 'Share PDF',
          ),
        ] : null,
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }

  Widget _buildCustomerHeaderCard(double sw, double sh) {
    if (_selectedCustomer == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: sw * 0.040, vertical: sh * 0.010),
      padding: EdgeInsets.all(sw * 0.035),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _selectedCustomer!.name,
            style: TextStyle(
              fontSize: sw * 0.038,
              fontWeight: FontWeight.bold,
              color: _AppColors.textDark,
            ),
          ),
          if (_selectedCustomer!.mobile.isNotEmpty) ...[
            SizedBox(height: sh * 0.005),
            Row(
              children: [
                Icon(Icons.phone, size: sw * 0.035, color: _AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Text(
                  _selectedCustomer!.mobile,
                  style: TextStyle(
                    fontSize: sw * 0.032,
                    color: _AppColors.textMid,
                  ),
                ),
              ],
            ),
          ],
          if (_selectedCustomer!.address.isNotEmpty) ...[
            SizedBox(height: sh * 0.005),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on, size: sw * 0.035, color: _AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Expanded(
                  child: Text(
                    _selectedCustomer!.address,
                    style: TextStyle(
                      fontSize: sw * 0.032,
                      color: _AppColors.textMid,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _shareExcel() async {
    try {
      final dir = await getTemporaryDirectory();
      final list = _report?.data ?? [];

      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      sheetObject.appendRow([
        TextCellValue('Date'),
        TextCellValue('Ref'),
        TextCellValue('Type'),
        TextCellValue('Particulars'),
        TextCellValue('Debit'),
        TextCellValue('Credit'),
        TextCellValue('Balance'),
      ]);

      sheetObject.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue('Opening Balance'),
        TextCellValue(''),
        TextCellValue(''),
        DoubleCellValue(_report?.openingBalance ?? 0.0),
      ]);

      for (int i = 0; i < list.length; i++) {
        final item = list[i];
        sheetObject.appendRow([
          TextCellValue(item.date),
          TextCellValue(item.ref),
          TextCellValue(item.transType),
          TextCellValue(item.particulars),
          DoubleCellValue(item.debit),
          DoubleCellValue(item.credit),
          DoubleCellValue(item.balance),
        ]);
      }

      sheetObject.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue('TOTAL'),
        DoubleCellValue(_report?.totalDebit ?? 0.0),
        DoubleCellValue(_report?.totalCredit ?? 0.0),
        DoubleCellValue(_report?.closingBalance ?? 0.0),
      ]);

      var fileBytes = excel.save();
      final file = File('${dir.path}/customer_statement_report.xlsx');
      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles([XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')], subject: 'Customer Statement Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing Excel: $e')));
      }
    }
  }

  Future<void> _sharePdf() async {
    try {
      final dir = await getTemporaryDirectory();
      final list = _report?.data ?? [];

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text('Customer Statement Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            ),
            pw.TableHelper.fromTextArray(
              context: context,
              headers: ['Date', 'Ref', 'Type', 'Particulars', 'Debit', 'Credit', 'Balance'],
              data: [
                [
                  '',
                  '',
                  '',
                  'Opening Balance',
                  '',
                  '',
                  'Rs. ${(_report?.openingBalance ?? 0.0).toStringAsFixed(2)}',
                ],
                ...List<List<dynamic>>.generate(
                  list.length,
                  (index) => [
                    list[index].date,
                    list[index].ref,
                    list[index].transType,
                    list[index].particulars,
                    list[index].debit == 0 ? '' : 'Rs. ${list[index].debit.toStringAsFixed(2)}',
                    list[index].credit == 0 ? '' : 'Rs. ${list[index].credit.toStringAsFixed(2)}',
                    'Rs. ${list[index].balance.toStringAsFixed(2)}',
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Total Debit: Rs. ${(_report?.totalDebit ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Total Credit: Rs. ${(_report?.totalCredit ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Closing Balance: Rs. ${(_report?.closingBalance ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      );

      final file = File('${dir.path}/customer_statement_report.pdf');
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles([XFile(file.path, mimeType: 'application/pdf')], subject: 'Customer Statement Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing PDF: $e')));
      }
    }
  }
}
