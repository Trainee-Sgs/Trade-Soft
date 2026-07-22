import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  CUSTOMER SUMMARY REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

class _AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Color(0xFFF4F6F9);
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFAABBCC);
  static const border       = Color(0xFFE2E8F0);
  static const green        = Color(0xFF28A745);
  static const red          = Color(0xFFDC3545);
}

// ── Data Model ────────────────────────────────────────────────────────────────
class _CustomerSummaryRecord {
  final int    sno;
  final String name;
  final String mobile;
  final double amount;

  const _CustomerSummaryRecord({
    required this.sno,
    required this.name,
    required this.mobile,
    required this.amount,
  });

  factory _CustomerSummaryRecord.fromJson(Map<String, dynamic> json) =>
      _CustomerSummaryRecord(
        sno:    int.tryParse(json['sno']?.toString()    ?? '') ?? 0,
        name:   json['name']?.toString().trim()          ?? '',
        mobile: json['mobile']?.toString().trim()        ?? '',
        amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
      );
}

class _CustomerSummaryReport {
  final int                        totalRows;
  final double                     total;
  final String                     fromDate;
  final String                     toDate;
  final List<_CustomerSummaryRecord> data;

  const _CustomerSummaryReport({
    required this.totalRows,
    required this.total,
    required this.fromDate,
    required this.toDate,
    required this.data,
  });

  factory _CustomerSummaryReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerSummaryReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      total:     double.tryParse(json['total']?.toString()     ?? '') ?? 0.0,
      fromDate:  json['from_date']?.toString().trim()          ?? '',
      toDate:    json['to_date']?.toString().trim()            ?? '',
      data:      list.map((e) => _CustomerSummaryRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ─────────────────────────────────────────────────────────────────────
class CustomerSummaryPage extends StatefulWidget {
  const CustomerSummaryPage({super.key});

  @override
  State<CustomerSummaryPage> createState() => _CustomerSummaryPageState();
}

class _CustomerSummaryPageState extends State<CustomerSummaryPage> {
  bool _showList = false;

  // Form fields
  DateTime _fromDate   = DateTime.now();
  DateTime _toDate     = DateTime.now();
  bool     _isLoading  = false;
  String?  _errorMsg;

  // Sales Type (API loaded)
  String?                      _salesType;      // null = All
  List<Map<String, String>>    _salesTypes      = [];
  bool                         _loadingSalesTypes = false;

  // Category (API loaded)
  String?                      _category;       // null = All
  List<Map<String, String>>    _categories      = [];
  bool                         _loadingCategories = false;

  // SS filter & Destination
  String  _ssFilter    = 'include';
  String  _destination = 'SCREEN';

  static const _destinationOptions = ['SCREEN', 'EXCEL', 'PDF'];

  // Report result
  _CustomerSummaryReport? _report;

  // List view
  final _searchCtrl = TextEditingController();
  String _query       = '';
  int    _currentPage = 0;
  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _fetchSalesTypes();
    _fetchCategories();
  }

  // ── Fetch Sales Types (type:48) ────────────────────────────────────────────
  Future<void> _fetchSalesTypes() async {
    setState(() => _loadingSalesTypes = true);
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: {
          'type':      '48',
          'cid':       (cid == 0) ? '' : cid.toString(),
          'device_id': deviceId.isNotEmpty ? deviceId : '12345',
          'lt':        (lt  != 0.0) ? lt.toString()  : '10.1650',
          'ln':        (ln  != 0.0) ? ln.toString()  : '77.7600',
        },
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          if (mounted) {
            setState(() {
              _salesTypes = list
                  .map((e) => {
                        'id':   e['id']?.toString()   ?? '',
                        'name': e['name']?.toString() ?? '',
                      })
                  .toList();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('CustomerSummary fetchSalesTypes error: $e');
    } finally {
      if (mounted) setState(() => _loadingSalesTypes = false);
    }
  }

  // ── Fetch Categories (type:77) ─────────────────────────────────────────────
  Future<void> _fetchCategories() async {
    setState(() => _loadingCategories = true);
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: {
          'type':      '77',
          'cid':       (cid == 0) ? '' : cid.toString(),
          'device_id': deviceId.isNotEmpty ? deviceId : '145',
          'lt':        (lt  != 0.0) ? lt.toString()  : '145',
          'ln':        (ln  != 0.0) ? ln.toString()  : '145',
          'form':      'sm_main_form_26',
          'select':    'id,name',
        },
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          if (mounted) {
            setState(() {
              _categories = list
                  .map((e) => {
                        'id':   e['id']?.toString()   ?? '',
                        'name': e['name']?.toString() ?? '',
                      })
                  .toList();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('CustomerSummary fetchCategories error: $e');
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  // ── API ────────────────────────────────────────────────────────────────────
  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _errorMsg  = null;
    });

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = <String, String>{
        'type':        '84',
        'cid':         (cid == 0) ? '' : cid.toString(),
        'device_id':   deviceId.isNotEmpty ? deviceId : '145',
        'lt':          (lt  != 0.0) ? lt.toString()  : '145',
        'ln':          (ln  != 0.0) ? ln.toString()  : '145',
        'report_type': 'customer summary',
        'sdate':       _apiDate(_fromDate),
        'edate':       _apiDate(_toDate),
        'ss_filter':   _ssFilter,
        's_type'   : ?_salesType,
        'category' : ?_category,
      };

      debugPrint('[CustomerSummary] Request: $body');

      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('[CustomerSummary] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report     = _CustomerSummaryReport.fromJson(json);
            _showList   = true;
            _query      = '';
            _currentPage = 0;
            _searchCtrl.clear();
            _isLoading  = false;
          });
        } else {
          setState(() {
            _errorMsg  = json['message']?.toString() ?? 'Failed to load report';
            _isLoading = false;
          });
        }
      } else {
        String errMsg = 'Server error (${response.statusCode})';
        try {
          final errData = jsonDecode(response.body);
          errMsg = errData['message']?.toString() ?? errMsg;
        } catch (_) {
          if (response.body.isNotEmpty) errMsg = response.body;
        }
        setState(() {
          _errorMsg  = errMsg;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg  = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  String _fmtAmt(double amt) {
    final parts   = amt.toStringAsFixed(2);
    final dotIdx  = parts.indexOf('.');
    final intPart = dotIdx == -1 ? parts : parts.substring(0, dotIdx);
    final decPart = dotIdx == -1 ? '' : parts.substring(dotIdx);
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
      result = intPart[i] + result;
      count++;
    }
    return '$result$decPart';
  }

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

  // ── Reusable Widgets ──────────────────────────────────────────────────────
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
              const Icon(Icons.calendar_today_rounded, size: 14, color: _AppColors.textMid),
              const SizedBox(width: 8),
              Text(_fmt(dt),
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark)),
            ],
          ),
        ),
      );

  Widget _lbl(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _AppColors.textDark)),
      );

  InputDecoration _inputDec() => InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
                color: _AppColors.primaryLight, width: 1.5)),
      );

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Filter Form ───────────────────────────────────────────────────────────
  Widget _filterBody() => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date
            _lbl('Date'),
            Row(
              children: [
                Expanded(child: _dateTile(_fromDate, false)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('–',
                      style: TextStyle(fontSize: 16, color: _AppColors.textMid)),
                ),
                Expanded(child: _dateTile(_toDate, true)),
              ],
            ),

            // Sales Type
            _lbl('Sales type'),
            _loadingSalesTypes
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _AppColors.primaryLight),
                      ),
                    ),
                  )
                : DropdownButtonFormField<String?>(
                    initialValue: _salesType,
                    onChanged: (v) => setState(() => _salesType = v),
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 18, color: _AppColors.textMid),
                    style: const TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
                    decoration: _inputDec(),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Select One option',
                            style: TextStyle(color: _AppColors.textLight))),
                      ..._salesTypes.map((s) => DropdownMenuItem<String?>(
                            value: s['id'],
                            child: Text(s['name'] ?? '',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                  ),

            // Include / Exclude SS (radio)
            const SizedBox(height: 28),
            Row(
              children: [
                _radioOption('Include SS', 'include'),
                const SizedBox(width: 24),
                _radioOption('Exclude SS', 'exclude'),
              ],
            ),
            const SizedBox(height: 10),
            // Category
            _lbl('Category'),
            _loadingCategories
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _AppColors.primaryLight),
                      ),
                    ),
                  )
                : DropdownButtonFormField<String?>(
                    initialValue: _category,
                    onChanged: (v) => setState(() => _category = v),
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 18, color: _AppColors.textMid),
                    style: const TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
                    decoration: _inputDec(),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Select Option',
                            style: TextStyle(color: _AppColors.textLight))),
                      ..._categories.map((c) => DropdownMenuItem<String?>(
                            value: c['id'],
                            child: Text(c['name'] ?? '',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                  ),

            // Destination
            _lbl('Destination'),
            _dropField<String>(
              value: _destination,
              items: _destinationOptions
                  .map((e) => DropdownMenuItem<String>(
                        value: e,
                        child: Text(e,
                            style: const TextStyle(
                                fontSize: 13.5, color: _AppColors.textDark)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _destination = v ?? 'SCREEN'),
            ),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(_errorMsg!,
                    style: const TextStyle(
                        color: _AppColors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('DISPLAY',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      );

  // ── Dropdown helper ───────────────────────────────────────────────────────
  Widget _dropField<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) =>
      DropdownButtonFormField<T>(
        initialValue: value,
        onChanged: onChanged,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: _AppColors.textMid),
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _AppColors.border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _AppColors.border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                  color: _AppColors.primaryLight, width: 1.5)),
        ),
        items: items,
      );

  // ── Radio option helper ───────────────────────────────────────────────────
  Widget _radioOption(String label, String value) => GestureDetector(
        onTap: () => setState(() => _ssFilter = value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _ssFilter == value
                      ? _AppColors.primaryLight
                      : _AppColors.textMid,
                  width: 2,
                ),
              ),
              child: _ssFilter == value
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _AppColors.primaryLight,
                        ),
                      ),
                    )
                  : null,
            ),
            Text(label,
                style: const TextStyle(
                    fontSize: 13.5, color: _AppColors.textDark)),
          ],
        ),
      );

  // ── Back Bar ──────────────────────────────────────────────────────────────
  Future<void> _shareExcel() async {
    final list = _report?.data ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.sno,
        item.name,
        item.mobile,
        item.amount,
      ]);
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'Customer Summary',
      fileName: 'customer_summary_report',
      headers: ['S.No', 'Customer Name', 'Mobile', 'Amount (₹)'],
      rows: rows,
      totalRow: [
        '', '', 'TOTAL',
        _report?.total ?? 0.0,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.data ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.sno.toString(),
        item.name,
        item.mobile,
        'Rs. ${item.amount.toStringAsFixed(2)}',
      ]);
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'Customer Summary',
      fileName: 'customer_summary_report',
      headers: ['S.No', 'Customer Name', 'Mobile', 'Amount (₹)'],
      rows: rows,
      totalRow: [
        '', '', 'TOTAL',
        'Rs. ${(_report?.total ?? 0.0).toStringAsFixed(2)}',
      ],
    );
  }

  Widget _backBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 18, color: _AppColors.primary),
              onPressed: () => setState(() => _showList = false),
            ),
            const Expanded(
              child: Center(
                child: Text('Customer Summary',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _AppColors.textDark)),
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

  // ── Total Footer ──────────────────────────────────────────────────────────
  Widget _totalRow() {
    final total = _report?.total ?? 0.0;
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
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('TOTAL :  ',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _AppColors.textMid)),
                Text('\u20B9${_fmtAmt(total)}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _AppColors.green)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Pagination Row ────────────────────────────────────────────────────────
  Widget _paginationRow(int totalItems) {
    final totalPages  = (totalItems / _pageSize).ceil();
    final displayPage = totalPages == 0 ? 0 : _currentPage + 1;
    final start       = totalItems == 0 ? 0 : _currentPage * _pageSize + 1;
    final end         = (_currentPage * _pageSize + _pageSize) < totalItems
        ? (_currentPage * _pageSize + _pageSize)
        : totalItems;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Showing $start – $end of $totalItems',
              style: const TextStyle(
                  fontSize: 11.5,
                  color: _AppColors.textMid,
                  fontWeight: FontWeight.w500)),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
                onPressed: _currentPage > 0
                    ? () => setState(() => _currentPage--)
                    : null,
                style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6),
                ),
              ),
              Text('$displayPage / ${totalPages == 0 ? 1 : totalPages}',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: _AppColors.textDark)),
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

  // ── List View ─────────────────────────────────────────────────────────────
  Widget _listBody() {
    final sw = MediaQuery.of(context).size.width;

    final allData = _report?.data ?? [];
    final filtered = _query.isEmpty
        ? allData
        : allData
            .where((r) =>
                r.name.toLowerCase().contains(_query.toLowerCase()) ||
                r.mobile.contains(_query))
            .toList();

    final start     = _currentPage * _pageSize;
    final end       = (start + _pageSize).clamp(0, filtered.length);
    final pageData  = filtered;
    final totalRows = _report?.totalRows ?? 0;

    return Column(
      children: [
        // Search bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: TextField(
            controller: _searchCtrl,
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
            decoration: InputDecoration(
              hintText: 'Search by name or mobile...',
              hintStyle:
                  const TextStyle(color: _AppColors.textLight, fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 18, color: _AppColors.textMid),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              filled: true,
              fillColor: _AppColors.bg,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _AppColors.border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _AppColors.border)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                      color: _AppColors.primaryLight, width: 1.5)),
            ),
            onChanged: (v) => setState(() {
              _query       = v;
              _currentPage = 0;
            }),
          ),
        ),

        // Summary info bar
        Container(
          color: const Color(0xFFF0F6FF),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Text('Total Customers: $totalRows',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _AppColors.primaryLight)),
              const Spacer(),
              Text(
                  '${_report?.fromDate.trim() ?? ''} â†’ ${_report?.toDate.trim() ?? ''}',
                  style: const TextStyle(
                      fontSize: 11, color: _AppColors.textMid)),
            ],
          ),
        ),

        // Table header
        Container(
          color: _AppColors.primary,
          child: Row(
            children: [
              _hCell('#', flex: 1),
              _hCell('Customer Name', flex: 4),
              _hCell('Mobile', flex: 3),
              _hCell('Amount (\u20B9)', flex: 3, right: true),
            ],
          ),
        ),

        // Data rows
        Expanded(
          child: pageData.isEmpty
              ? const Center(
                  child: Text('No records found',
                      style: TextStyle(
                          color: _AppColors.textMid,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)))
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: pageData.length,
                  itemBuilder: (_, i) {
                    final r       = pageData[i];
                    final isEven  = i % 2 == 0;
                    return Container(
                      color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                      child: Row(
                        children: [
                          _dCell(r.sno.toString(), flex: 1),
                          _dCell(r.name, flex: 4),
                          _dCell(
                              r.mobile.isEmpty ? '—' : r.mobile,
                              flex: 3,
                              color: r.mobile.isEmpty
                                  ? _AppColors.textLight
                                  : null),
                          _dCell('\u20B9${_fmtAmt(r.amount)}',
                              flex: 3,
                              right: true,
                              bold: true,
                              color: _AppColors.green),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Total + pagination
        _totalRow(),
        _paginationRow(filtered.length),
        SizedBox(height: sw * 0.020),
      ],
    );
  }

  Widget _hCell(String text, {int flex = 1, bool right = false}) => Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(text,
              textAlign: right ? TextAlign.right : TextAlign.left,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
      );

  Widget _dCell(String text,
          {int flex = 1,
          bool right = false,
          bool bold = false,
          Color? color}) =>
      Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(text,
              textAlign: right ? TextAlign.right : TextAlign.left,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? _AppColors.textDark)),
        ),
      );

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _showList
              ? Column(
                  key: const ValueKey('list'),
                  children: [
                    _backBar(),
                    const Divider(height: 1, color: _AppColors.border),
                    Expanded(child: _listBody()),
                  ],
                )
              : SingleChildScrollView(
                  key: const ValueKey('form'),
                  child: _filterBody(),
                ),
        ),
      ),
    );
  }
}

