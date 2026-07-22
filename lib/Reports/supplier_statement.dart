import 'dart:async';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  SUPPLIER STATEMENT REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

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

// ── Supplier Model ────────────────────────────────────────────────────────────
class _SupplierModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const _SupplierModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory _SupplierModel.fromJson(Map<String, dynamic> json) => _SupplierModel(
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
  final String transType;
  final String particulars;
  final double debit;
  final double credit;
  final double balance;

  const _StatementItem({
    required this.sno,
    required this.date,
    required this.transType,
    required this.particulars,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  factory _StatementItem.fromJson(Map<String, dynamic> json) {
    final rawDebit = json['debit'];
    final rawCredit = json['credit'];

    double debitVal = 0.0;
    if (rawDebit is num) {
      debitVal = rawDebit.toDouble();
    } else if (rawDebit is String && rawDebit.isNotEmpty) {
      debitVal = double.tryParse(rawDebit) ?? 0.0;
    }

    double creditVal = 0.0;
    if (rawCredit is num) {
      creditVal = rawCredit.toDouble();
    } else if (rawCredit is String && rawCredit.isNotEmpty) {
      creditVal = double.tryParse(rawCredit) ?? 0.0;
    }

    return _StatementItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      transType: json['trans_type']?.toString() ?? '',
      particulars: json['particulars']?.toString() ?? '',
      debit: debitVal,
      credit: creditVal,
      balance: double.tryParse(json['balance']?.toString() ?? '') ?? 0.0,
    );
  }
}

// ── Supplier Statement Report Model ───────────────────────────────────────────
class _SupplierStatementReport {
  final double openingBalance;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final List<_StatementItem> data;

  const _SupplierStatementReport({
    required this.openingBalance,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    required this.data,
  });

  factory _SupplierStatementReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _SupplierStatementReport(
      openingBalance: double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0.0,
      totalDebit: double.tryParse(json['total_debit']?.toString() ?? '') ?? 0.0,
      totalCredit: double.tryParse(json['total_credit']?.toString() ?? '') ?? 0.0,
      closingBalance: double.tryParse(json['closing_balance']?.toString() ?? '') ?? 0.0,
      data: list.map((e) => _StatementItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class SupplierStatementPage extends StatefulWidget {
  const SupplierStatementPage({super.key});

  @override
  State<SupplierStatementPage> createState() => _SupplierStatementPageState();
}

class _SupplierStatementPageState extends State<SupplierStatementPage> {
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _reportType = 'Detailed';
  String _destination = 'EXCEL';
  final _supplierCtrl = TextEditingController();

  // Supplier search state
  List<_SupplierModel> _suppliers = [];
  bool _searchingSuppliers = false;
  _SupplierModel? _selectedSupplier;

  // Report state
  _SupplierStatementReport? _report;
  String? _reportError;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _isLoading = false;
  int _currentPage = 0;
  static const int _pageSize = 10;

  Future<void> _searchSuppliers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _suppliers = [];
        _searchingSuppliers = false;
      });
      return;
    }
    setState(() {
      _searchingSuppliers = true;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'type': '73',
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'search': q,
      };

      debugPrint('[Supplier Statement] Search payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 15));
      debugPrint('[Supplier Statement] Search Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List list = json['data'] as List? ?? [];
          setState(() {
            _suppliers = list.map((e) => _SupplierModel.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching suppliers: $e');
    } finally {
      if (mounted) setState(() => _searchingSuppliers = false);
    }
  }

  Future<void> _fetchStatementReport() async {
    if (_selectedSupplier == null) return;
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'supplier statement',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'report_mode': _reportType.toLowerCase() == 'detailed' ? 'detail' : 'simple',
        'sup_id': _selectedSupplier!.id,
      };

      debugPrint('[Supplier Statement] Fetch payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Supplier Statement] Fetch Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _SupplierStatementReport.fromJson(json);
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _reportError = json['message']?.toString() ?? 'API returned error';
          });
        }
      } else {
        setState(() {
          _reportError = 'Server error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _reportError = 'Error loading report: $e';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDate(bool isTo) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isTo ? _toDate : _fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isTo ? _toDate = picked : _fromDate = picked);
    }
  }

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

  @override
  void dispose() {
    _supplierCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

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

  Widget _dd(String val, List<String> opts, void Function(String?) onChange) =>
      DropdownButtonFormField<String>(
        initialValue: val,
        onChanged: onChange,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: _AppColors.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
        decoration: _dec(''),
        items: opts.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))).toList(),
      );

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('Date'),
            Row(
              children: [
                Expanded(child: _dateTile(_fromDate, false)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('–', style: TextStyle(fontSize: 16, color: _AppColors.textMid)),
                ),
                Expanded(child: _dateTile(_toDate, true)),
              ],
            ),
            _lbl('Report Type'),
            _dd(_reportType, ['Simple', 'Detailed'], (v) => setState(() => _reportType = v!)),
            
            _lbl('Name'),
            TextField(
              controller: _supplierCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Search supplier name...'),
              onChanged: _searchSuppliers,
            ),

            if (_searchingSuppliers)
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

            if (_suppliers.isNotEmpty)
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
                  itemCount: _suppliers.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: _AppColors.border),
                  itemBuilder: (context, index) {
                    final s = _suppliers[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _AppColors.textDark,
                        ),
                      ),
                      subtitle: s.mobile.isNotEmpty
                          ? Text(
                              s.mobile,
                              style: const TextStyle(fontSize: 11.5, color: _AppColors.textMid),
                            )
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedSupplier = s;
                          _supplierCtrl.text = s.name;
                          _suppliers = [];
                        });
                      },
                    );
                  },
                ),
              ),

            _lbl('Destination'),
            _dd(_destination, ['EXCEL', 'PDF', 'SCREEN'], (v) => setState(() => _destination = v!)),

            if (_reportError != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _reportError!,
                  style: const TextStyle(color: _AppColors.red, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading || _selectedSupplier == null ? null : _fetchStatementReport,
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
  }) =>
      Padding(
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

  Widget _buildTotalStrip() {
    if (_report == null) return const SizedBox.shrink();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Opening Balance:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.openingBalance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Debit:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.totalDebit.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.primaryLight)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Credit:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.totalCredit.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.green)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Closing Balance:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.closingBalance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.red)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationRow(int totalItems) {
    final int totalPages = (totalItems / _pageSize).ceil();
    final int displayPage = totalPages == 0 ? 0 : _currentPage + 1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing ${totalItems == 0 ? 0 : _currentPage * _pageSize + 1}'
            ' - ${(_currentPage * _pageSize + _pageSize) < totalItems ? (_currentPage * _pageSize + _pageSize) : totalItems}'
            ' of $totalItems',
            style: const TextStyle(
              fontSize: 11.5,
              color: _AppColors.textMid,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
                onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
                style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$displayPage / ${totalPages == 0 ? 1 : totalPages}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.textDark,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                onPressed: (_currentPage + 1) * _pageSize < totalItems
                    ? () => setState(() => _currentPage++)
                    : null,
                style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _shareExcel() async {
    final list = _report?.data ?? [];
    
    final rows = <List<dynamic>>[
      ['', '', 'Opening Balance', '', '', _report?.openingBalance ?? 0.0],
    ];
    
    for (var item in list) {
      rows.add([
        item.date,
        item.transType,
        item.particulars,
        item.debit,
        item.credit,
        item.balance,
      ]);
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'Supplier Statement',
      fileName: 'supplier_statement_report',
      headers: ['Date', 'Type', 'Particulars', 'Debit', 'Credit', 'Balance'],
      rows: rows,
      totalRow: [
        '', '', 'TOTAL',
        _report?.totalDebit ?? 0.0,
        _report?.totalCredit ?? 0.0,
        _report?.closingBalance ?? 0.0,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.data ?? [];
    
    final rows = <List<String>>[
      ['', '', 'Opening Balance', '', '', 'Rs. ${(_report?.openingBalance ?? 0.0).toStringAsFixed(2)}'],
    ];
    
    for (var item in list) {
      rows.add([
        item.date,
        item.transType,
        item.particulars,
        item.debit == 0 ? '' : 'Rs. ${item.debit.toStringAsFixed(2)}',
        item.credit == 0 ? '' : 'Rs. ${item.credit.toStringAsFixed(2)}',
        'Rs. ${item.balance.toStringAsFixed(2)}',
      ]);
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'Supplier Statement',
      fileName: 'supplier_statement_report',
      headers: ['Date', 'Type', 'Particulars', 'Debit', 'Credit', 'Balance'],
      rows: rows,
      totalRow: [
        '', '', 'TOTAL',
        'Rs. ${(_report?.totalDebit ?? 0.0).toStringAsFixed(2)}',
        'Rs. ${(_report?.totalCredit ?? 0.0).toStringAsFixed(2)}',
        'Rs. ${(_report?.closingBalance ?? 0.0).toStringAsFixed(2)}',
      ],
    );
  }

  Widget _backBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: _AppColors.primary,
              ),
              onPressed: () => setState(() {
                _showList = false;
              }),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Supplier Statement',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _AppColors.textDark,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share, color: _AppColors.primary, size: 20),
              onPressed: _shareExcel,
              tooltip: 'Share Excel',
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: _AppColors.primary, size: 20),
              onPressed: _sharePdf,
              tooltip: 'Share PDF',
            ),
          ],
        ),
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();
    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
            .where(
              (r) => r.particulars.toLowerCase().contains(q) || r.transType.toLowerCase().contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length ? (startIndex + _pageSize) : list.length;
    final pageList = list.isEmpty ? <_StatementItem>[] : list;

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _backBar(),
          _buildTotalStrip(),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),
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
                  hintText: 'Search particulars/type...',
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: sw * 0.030, color: _AppColors.textLight),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),
          list.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No supplier statement records found',
                      style: TextStyle(
                        fontSize: 13,
                        color: _AppColors.textLight,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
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
                            child: Table(
                              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                              columnWidths: const {
                                0: FixedColumnWidth(50),  // S.No
                                1: FixedColumnWidth(100), // Date
                                2: FixedColumnWidth(140), // Trans Type
                                3: FixedColumnWidth(160), // Particulars
                                4: FixedColumnWidth(85),  // Debit
                                5: FixedColumnWidth(85),  // Credit
                                6: FixedColumnWidth(95),  // Balance
                              },
                              border: const TableBorder(
                                horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                verticalInside: BorderSide(color: _AppColors.border, width: 1),
                              ),
                              children: [
                                TableRow(
                                  decoration: const BoxDecoration(color: _AppColors.primary),
                                  children: [
                                    _buildHeaderCell('S.No'),
                                    _buildHeaderCell('Date'),
                                    _buildHeaderCell('Trans Type'),
                                    _buildHeaderCell('Particulars'),
                                    _buildHeaderCell('Debit', alignRight: true),
                                    _buildHeaderCell('Credit', alignRight: true),
                                    _buildHeaderCell('Balance', alignRight: true),
                                  ],
                                ),
                                for (int i = 0; i < pageList.length; i++)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      _buildDataCell(pageList[i].sno.toString()),
                                      _buildDataCell(pageList[i].date.isEmpty ? '-' : pageList[i].date),
                                      _buildDataCell(pageList[i].transType.isEmpty ? '-' : pageList[i].transType),
                                      _buildDataCell(
                                        pageList[i].particulars.isEmpty ? '-' : pageList[i].particulars,
                                        isBold: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].debit.toStringAsFixed(2),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].credit.toStringAsFixed(2),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].balance.toStringAsFixed(2),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].balance < 0
                                            ? _AppColors.red
                                            : (pageList[i].balance > 0 ? _AppColors.green : _AppColors.textDark),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildPaginationRow(list.length),
                  ],
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}

