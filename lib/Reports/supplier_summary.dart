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
class _SupplierSummaryRecord {
  final int    sno;
  final String name;
  final String mobile;
  final double amount;

  const _SupplierSummaryRecord({
    required this.sno,
    required this.name,
    required this.mobile,
    required this.amount,
  });

  factory _SupplierSummaryRecord.fromJson(Map<String, dynamic> json) =>
      _SupplierSummaryRecord(
        sno:    int.tryParse(json['sno']?.toString()    ?? '') ?? 0,
        name:   json['name']?.toString().trim()          ?? '',
        mobile: json['mobile']?.toString().trim()        ?? '',
        amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
      );
}

class _SupplierSummaryReport {
  final int                        totalRows;
  final double                     total;
  final String                     fromDate;
  final String                     toDate;
  final List<_SupplierSummaryRecord> data;

  const _SupplierSummaryReport({
    required this.totalRows,
    required this.total,
    required this.fromDate,
    required this.toDate,
    required this.data,
  });

  factory _SupplierSummaryReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _SupplierSummaryReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      total:     double.tryParse(json['total']?.toString()     ?? '') ?? 0.0,
      fromDate:  json['from_date']?.toString().trim()          ?? '',
      toDate:    json['to_date']?.toString().trim()            ?? '',
      data:      list.map((e) => _SupplierSummaryRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class SupplierSummaryPage extends StatefulWidget {
  const SupplierSummaryPage({super.key});

  @override
  State<SupplierSummaryPage> createState() => _SupplierSummaryPageState();
}

class _SupplierSummaryPageState extends State<SupplierSummaryPage> {
  bool _showList = false;

  DateTime _fromDate    = DateTime.now();
  DateTime _toDate      = DateTime.now();
  String   _destination = 'EXCEL';
  bool     _isLoading   = false;
  String?  _errorMsg;


  _SupplierSummaryReport? _report;
  
  final _searchCtrl = TextEditingController();
  String _query       = '';
  int    _currentPage = 0;
  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── API Calls ──────────────────────────────────────────────────────────────



  Future<void> _fetchReport() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = <String, String>{
        'type'        : '84',
        'cid'         : (cid == 0) ? '' : cid.toString(),
        'device_id'   : deviceId.isEmpty ? '145' : deviceId,
        'lt'          : (lt == 0.0)      ? '145' : lt.toString(),
        'ln'          : (ln == 0.0)      ? '145' : ln.toString(),
        'report_type' : 'supplier summary',
        'sdate'       : _apiDate(_fromDate),
        'edate'       : _apiDate(_toDate),
      };

      final res = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false) {
          setState(() {
            _report      = _SupplierSummaryReport.fromJson(j);
            _isLoading   = false;
            _showList    = true;
            _query       = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
          return;
        }
        setState(() {
          _errorMsg  = j['message']?.toString() ?? 'Failed to load report';
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMsg  = 'Server error: ${res.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Error: $e'; _isLoading = false; });
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  String _fmtAmt(double amt) {
    final parts   = amt.toStringAsFixed(2);
    final dotIdx  = parts.indexOf('.');
    final intPart = dotIdx == -1 ? parts : parts.substring(0, dotIdx);
    final decPart = dotIdx == -1 ? ''    : parts.substring(dotIdx);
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

  // ── Common Widgets ─────────────────────────────────────────────────────────

  Widget _lbl(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _AppColors.textDark)),
      );

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _AppColors.textLight, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
            borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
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
          child: Row(children: [
            const Icon(Icons.calendar_today_outlined, size: 16, color: _AppColors.textMid),
            const SizedBox(width: 8),
            Text(_fmt(dt),
                style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark)),
          ]),
        ),
      );



  Widget _hCell(String t, {int flex = 1, bool right = false}) => Expanded(
        flex: flex,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
      );

  Widget _dCell(String t,
          {int flex = 1, bool right = false, bool bold = false, Color? color}) =>
      Expanded(
        flex: flex,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? _AppColors.textDark)),
        ),
      );

  // ── Form View ──────────────────────────────────────────────────────────────

  Widget _filterFormBody() => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6, top: 0),
              child: Text('From Date',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _AppColors.textDark)),
            ),
            _dateTile(_fromDate, false),
            _lbl('To Date'),
            _dateTile(_toDate, true),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(e,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          softWrap: false)))
                  .toList(),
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
                        width: 20,
                        height: 20,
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

  // ── List View ──────────────────────────────────────────────────────────────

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
      title: 'Supplier Summary',
      fileName: 'supplier_summary_report',
      headers: ['S.No', 'Supplier Name', 'Mobile', 'Amount (₹)'],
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
      title: 'Supplier Summary',
      fileName: 'supplier_summary_report',
      headers: ['S.No', 'Supplier Name', 'Mobile', 'Amount (₹)'],
      rows: rows,
      totalRow: [
        '', '', 'TOTAL',
        'Rs. ${(_report?.total ?? 0.0).toStringAsFixed(2)}',
      ],
    );
  }

  Widget _backBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
              onPressed: () => setState(() => _showList = false),
            ),
            const Expanded(
              child: Center(
                child: Text('Summary',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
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

  Widget _viewListBody() {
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
        _backBar(),

        // Search bar & Records count (No borders, light fill)
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F9), // Light grey fill
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  textAlignVertical: TextAlignVertical.center,
                  controller: _searchCtrl,
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                  decoration: const InputDecoration(
                    hintText: 'Search supplier...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, size: 18, color: _AppColors.textLight),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() {
                    _query       = v;
                    _currentPage = 0;
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Text('$totalRows records',
                  style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
            ],
          ),
        ),

        // Table header
        Container(
          color: _AppColors.primary,
          child: Row(
            children: [
              _hCell('S.No', flex: 1),
              _hCell('Supplier Name', flex: 4),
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

        // Pagination
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Showing ${start + 1} – $end of ${filtered.length}',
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
                    Text('${_currentPage + 1} / ${(filtered.length / _pageSize).ceil()}',
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: _AppColors.textDark)),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                      onPressed: (_currentPage + 1) * _pageSize < filtered.length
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
          ),
          
        // Total row
        Padding(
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
                    Text('\u20B9${_fmtAmt(_report?.total ?? 0)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _AppColors.green)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                ),
                child: _showList ? _viewListBody() : _filterFormBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
