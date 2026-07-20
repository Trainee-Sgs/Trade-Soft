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
//  DATEWISE SALES PAGE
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

// ── Data Model ────────────────────────────────────────────────────────────────
class _DatewiseSalesRecord {
  final int sno;
  final String date;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double total;

  const _DatewiseSalesRecord({
    required this.sno,
    required this.date,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
  });

  factory _DatewiseSalesRecord.fromJson(Map<String, dynamic> json) =>
      _DatewiseSalesRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        date: json['date']?.toString() ?? '',
        taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0,
        cgst: double.tryParse(json['cgst']?.toString() ?? '') ?? 0,
        sgst: double.tryParse(json['sgst']?.toString() ?? '') ?? 0,
        igst: double.tryParse(json['igst']?.toString() ?? '') ?? 0,
        total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      );
}

class _DatewiseSalesReport {
  final int totalRows;
  final double totalTaxable;
  final double totalCgst;
  final double totalSgst;
  final double totalIgst;
  final double total;
  final List<_DatewiseSalesRecord> data;

  const _DatewiseSalesReport({
    required this.totalRows,
    required this.totalTaxable,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalIgst,
    required this.total,
    required this.data,
  });

  factory _DatewiseSalesReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _DatewiseSalesReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalTaxable: double.tryParse(json['total_taxable']?.toString() ?? '') ?? 0,
      totalCgst: double.tryParse(json['total_cgst']?.toString() ?? '') ?? 0,
      totalSgst: double.tryParse(json['total_sgst']?.toString() ?? '') ?? 0,
      totalIgst: double.tryParse(json['total_igst']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      data: list.map((e) => _DatewiseSalesRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class DatewiseSalesPage extends StatefulWidget {
  const DatewiseSalesPage({super.key});

  @override
  State<DatewiseSalesPage> createState() => _DatewiseSalesPageState();
}

class _DatewiseSalesPageState extends State<DatewiseSalesPage> {
  // false = FILTER FORM, true = VIEW LIST
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _salesType = '';
  String _ssOption = 'Include SS';
  String _category = '';
  String _destination = 'EXCEL';
  bool _isLoading = false;

  List<Map<String, String>> _categories = [];
  bool _isLoadingCategories = false;

  List<Map<String, String>> _salesTypes = [];
  bool _isLoadingSalesTypes = false;

  // Report results state
  _DatewiseSalesReport? _report;
  String? _errorMsg;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';


  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchSalesTypes();
  }

  Future<void> _fetchSalesTypes() async {
    setState(() => _isLoadingSalesTypes = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '48',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '12345' : deviceId,
        'lt': (lt == 0.0) ? '10.1650' : lt.toString(),
        'ln': (ln == 0.0) ? '77.7600' : ln.toString(),
      };

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final list = resJson['data'] as List? ?? [];
          setState(() {
            _salesTypes = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
            }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching sales types: $e');
    } finally {
      if (mounted) setState(() => _isLoadingSalesTypes = false);
    }
  }

  Future<void> _fetchCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '77',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'form': 'sm_main_form_26',
        'select': 'id,name',
      };

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final list = resJson['data'] as List? ?? [];
          setState(() {
            _categories = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
            }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    } finally {
      if (mounted) setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final ssFilter = _ssOption == 'Include SS' ? 'include' : 'exclude';

      final body = {
        'type': '84',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'datewise sales',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        's_type': _salesType,
        'ss_filter': ssFilter,
        'category': _category,
      };

      debugPrint('[Datewise Sales] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Datewise Sales] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _DatewiseSalesReport.fromJson(json);
            _isLoading = false;
            _showList = true;
            _query = '';
            _searchCtrl.clear();
          });
          return;
        } else {
          setState(() {
            _errorMsg = json['message']?.toString() ?? 'Failed to load report';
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

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _shareExcel() async {
    if (_report == null) return;
    await ReportExportService.shareExcel(
      context: context,
      title: 'Datewise Sales Report',
      fileName: 'datewise_sales_report',
      headers: ['DATE', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'],
      rows: _report!.data.map((i) => [
        i.date, i.taxable, i.cgst, i.sgst, i.igst, i.total
      ]).toList(),
      totalRow: ['TOTAL', _report!.totalTaxable, _report!.totalCgst, _report!.totalSgst, _report!.totalIgst, _report!.total],
    );
  }

  Future<void> _sharePdf() async {
    if (_report == null) return;
    await ReportExportService.sharePdf(
      context: context,
      title: 'Datewise Sales Report',
      fileName: 'datewise_sales_report',
      headers: ['DATE', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'],
      rows: _report!.data.map((i) => [
        i.date, _fmtAmt(i.taxable), _fmtAmt(i.cgst), _fmtAmt(i.sgst), _fmtAmt(i.igst), _fmtAmt(i.total)
      ]).toList(),
      totalRow: ['TOTAL', _fmtAmt(_report!.totalTaxable), _fmtAmt(_report!.totalCgst), _fmtAmt(_report!.totalSgst), _fmtAmt(_report!.totalIgst), _fmtAmt(_report!.total)],
    );
  }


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

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('From Date'),
            _dateTile(_fromDate, false),
            _lbl('To Date'),
            _dateTile(_toDate, true),

            _lbl('Sales Type'),
            DropdownButtonFormField<String>(
              initialValue: _salesType,
              onChanged: (v) => setState(() => _salesType = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Select Option'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._salesTypes.map((s) => DropdownMenuItem(
                      value: s['id'] ?? '',
                      child: Text(s['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            const SizedBox(height: 18),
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

            _lbl('Category'),
            DropdownButtonFormField<String>(
              initialValue: _category,
              onChanged: (v) => setState(() => _category = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Select Option'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._categories.map((c) => DropdownMenuItem(
                      value: c['id'] ?? '',
                      child: Text(c['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            _lbl('Destination'),
            _dd(_destination, [
              'EXCEL',
              'PDF',
              'SCREEN',
            ], (v) => setState(() => _destination = v!)),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(
                      color: _AppColors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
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

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(2);
    final dotIdx = parts.indexOf('.');
    final intPart = dotIdx == -1 ? parts : parts.substring(0, dotIdx);
    final decPart = dotIdx == -1 ? '' : parts.substring(dotIdx);

    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) {
        result = ',$result';
      }
      result = intPart[i] + result;
      count++;
    }
    return '$result$decPart';
  }

  Widget _buildHeaderCell(String text, {bool alignRight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );

  Widget _buildDataCell(String text, {
    bool alignRight = false,
    bool isBold = false,
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _buildTotalRow() {
    final double netTotal = _report?.total ?? 0.0;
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
                  'TOTAL :  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.textMid,
                  ),
                ),
                Text(
                  _fmtAmt(netTotal),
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
              onPressed: () => setState(() => _showList = false),
            ),
            const Expanded(
              child: Text(
                'Datewise Sales Report',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _AppColors.textDark,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share, size: 20, color: _AppColors.primaryLight),
              onPressed: _shareExcel,
              tooltip: 'Share Excel',
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, size: 20, color: _AppColors.primaryLight),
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

    Widget summaryItem(String label, double val, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: sw * 0.024,
              fontWeight: FontWeight.bold,
              color: _AppColors.textMid,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _fmtAmt(val),
            style: TextStyle(
              fontSize: sw * 0.028,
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
            .where((r) => r.date.toLowerCase().contains(q))
            .toList();

    final columnWidths = const <int, TableColumnWidth>{
      0: FixedColumnWidth(35), // S.No
      1: FixedColumnWidth(75), // Date
      2: FixedColumnWidth(65), // Taxable
      3: FixedColumnWidth(55), // CGST
      4: FixedColumnWidth(55), // SGST
      5: FixedColumnWidth(55), // IGST
      6: FixedColumnWidth(75), // Total
    };

    return Column(
      children: [
        _backBar(),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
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
              }),
              style: TextStyle(
                fontSize: sw * 0.033,
                color: _AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'Search date...',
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

        if (_report != null)
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summaryItem('TAXABLE', _report!.totalTaxable, _AppColors.primaryLight),
                summaryItem('CGST', _report!.totalCgst, _AppColors.red),
                summaryItem('SGST', _report!.totalSgst, _AppColors.red),
                summaryItem('IGST', _report!.totalIgst, _AppColors.green),
                summaryItem('TOTAL', _report!.total, _AppColors.primary),
              ],
            ),
          ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(
                      fontSize: sw * 0.034,
                      color: _AppColors.textLight,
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
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minWidth: MediaQuery.of(context).size.width - 28),
                          child: Column(
                            children: [
                              Table(
                                columnWidths: columnWidths,
                                border: TableBorder(
                                  horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                  verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                ),
                                children: [
                                  TableRow(
                                    decoration: const BoxDecoration(
                                      color: _AppColors.primary,
                                    ),
                                    children: [
                                      _buildHeaderCell('S.No'),
                                      _buildHeaderCell('Date'),
                                      _buildHeaderCell('Taxable', alignRight: true),
                                      _buildHeaderCell('CGST', alignRight: true),
                                      _buildHeaderCell('SGST', alignRight: true),
                                      _buildHeaderCell('IGST', alignRight: true),
                                      _buildHeaderCell('Total', alignRight: true),
                                    ],
                                  ),
                                ],
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Table(
                                    columnWidths: columnWidths,
                                    border: TableBorder(
                                      horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                      verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                    ),
                                    children: [
                                      for (int i = 0; i < list.length; i++)
                                        TableRow(
                                          decoration: BoxDecoration(
                                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                          ),
                                          children: [
                                            _buildDataCell(list[i].sno.toString()),
                                            _buildDataCell(list[i].date, isBold: true),
                                            _buildDataCell(_fmtAmt(list[i].taxable), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].cgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].sgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].igst), alignRight: true),
                                            _buildDataCell(
                                              _fmtAmt(list[i].total),
                                              alignRight: true,
                                              color: _AppColors.primary,
                                              isBold: true,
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
        _buildTotalRow(),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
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
}

