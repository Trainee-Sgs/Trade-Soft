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
//  PRODUCT WISE SALES PAGE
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
class _ProductWiseRecord {
  final int sno;
  final String pid;
  final String productName;
  final String hsn;
  final double salesQty;
  final double salesAmount;
  final double returnQty;
  final double returnAmount;
  final double netQty;
  final double netAmount;

  const _ProductWiseRecord({
    required this.sno,
    required this.pid,
    required this.productName,
    required this.hsn,
    required this.salesQty,
    required this.salesAmount,
    required this.returnQty,
    required this.returnAmount,
    required this.netQty,
    required this.netAmount,
  });

  factory _ProductWiseRecord.fromJson(Map<String, dynamic> json) =>
      _ProductWiseRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        pid: json['pid']?.toString() ?? '',
        productName: json['product_name']?.toString() ?? '',
        hsn: json['hsn']?.toString() ?? '',
        salesQty: double.tryParse(json['sales_qty']?.toString() ?? '') ?? 0,
        salesAmount: double.tryParse(json['sales_amount']?.toString() ?? '') ?? 0,
        returnQty: double.tryParse(json['return_qty']?.toString() ?? '') ?? 0,
        returnAmount: double.tryParse(json['return_amount']?.toString() ?? '') ?? 0,
        netQty: double.tryParse(json['net_qty']?.toString() ?? '') ?? 0,
        netAmount: double.tryParse(json['net_amount']?.toString() ?? '') ?? 0,
      );
}

class _ProductWiseReport {
  final double totalProducts;
  final double totalSalesQty;
  final double totalSales;
  final double totalReturnQty;
  final double totalReturn;
  final double netTotalQty;
  final double netTotal;
  final List<_ProductWiseRecord> data;

  const _ProductWiseReport({
    required this.totalProducts,
    required this.totalSalesQty,
    required this.totalSales,
    required this.totalReturnQty,
    required this.totalReturn,
    required this.netTotalQty,
    required this.netTotal,
    required this.data,
  });

  factory _ProductWiseReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _ProductWiseReport(
      totalProducts: double.tryParse(json['total_products']?.toString() ?? '') ?? 0,
      totalSalesQty: double.tryParse(json['total_sales_qty']?.toString() ?? '') ?? 0,
      totalSales: double.tryParse(json['total_sales']?.toString() ?? '') ?? 0,
      totalReturnQty: double.tryParse(json['total_return_qty']?.toString() ?? '') ?? 0,
      totalReturn: double.tryParse(json['total_return']?.toString() ?? '') ?? 0,
      netTotalQty: double.tryParse(json['net_total_qty']?.toString() ?? '') ?? 0,
      netTotal: double.tryParse(json['net_total']?.toString() ?? '') ?? 0,
      data: list.map((e) => _ProductWiseRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class ProductWiseSalesPage extends StatefulWidget {
  const ProductWiseSalesPage({super.key});

  @override
  State<ProductWiseSalesPage> createState() => _ProductWiseSalesPageState();
}

class _ProductWiseSalesPageState extends State<ProductWiseSalesPage> {
  // false = ADD NEW (filter form), true = VIEW LIST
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
  _ProductWiseReport? _report;
  String? _errorMsg;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 10;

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
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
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
            if (_categories.isNotEmpty) {
              _category = ''; // default empty
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    } finally {
      if (mounted) setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _fetchProductWiseReport() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      // sales_type mapping: dynamically fetched ID from dropdown
      final sType = _salesType;

      // ss_filter mapping: Include SS -> include, Exclude SS -> exclude
      final ssFilter = _ssOption == 'Include SS' ? 'include' : 'exclude';

      final body = {
        'type': '84',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'product wise sales',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'sales_type': sType,
        'ss_filter': ssFilter,
        'category': _category,
      };

      debugPrint('[Product Wise Sales] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Product Wise Sales] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _ProductWiseReport.fromJson(json);
            _isLoading = false;
            _showList = true;
            _query = '';
            _currentPage = 0;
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
      title: 'Product-wise Sales Report',
      fileName: 'product_wise_sales_report',
      headers: ['PRODUCT', 'HSN', 'SALES QTY', 'SALES AMT', 'RET QTY', 'RET AMT', 'NET QTY', 'NET AMT'],
      rows: _report!.data.map((i) => [
        i.productName, i.hsn, i.salesQty, i.salesAmount, i.returnQty, i.returnAmount, i.netQty, i.netAmount
      ]).toList(),
      totalRow: ['TOTAL', '', _report!.totalSalesQty, _report!.totalSales, _report!.totalReturnQty, _report!.totalReturn, _report!.netTotalQty, _report!.netTotal],
    );
  }

  Future<void> _sharePdf() async {
    if (_report == null) return;
    await ReportExportService.sharePdf(
      context: context,
      title: 'Product-wise Sales Report',
      fileName: 'product_wise_sales_report',
      headers: ['PRODUCT', 'HSN', 'SALES QTY', 'SALES AMT', 'RET QTY', 'RET AMT', 'NET QTY', 'NET AMT'],
      rows: _report!.data.map((i) => [
        i.productName, i.hsn, i.salesQty.toStringAsFixed(2), _fmtAmt(i.salesAmount), i.returnQty.toStringAsFixed(2), _fmtAmt(i.returnAmount), i.netQty.toStringAsFixed(2), _fmtAmt(i.netAmount)
      ]).toList(),
      totalRow: ['TOTAL', '', _report!.totalSalesQty.toStringAsFixed(2), _fmtAmt(_report!.totalSales), _report!.totalReturnQty.toStringAsFixed(2), _fmtAmt(_report!.totalReturn), _report!.netTotalQty.toStringAsFixed(2), _fmtAmt(_report!.netTotal)],
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(
          2, '0')}-${d.year}';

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

            // Sales Type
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
              decoration: _dec(''),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._salesTypes.map((s) => DropdownMenuItem(
                      value: s['id'] ?? '',
                      child: Text(s['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            // Include/Exclude SS Option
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
                    style: TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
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
                    style: TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
                  ),
                ],
              ),
            ),

            // Category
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
              decoration: _dec(''),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._categories.map((c) => DropdownMenuItem(
                      value: c['id'] ?? '',
                      child: Text(c['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            // Destination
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
                onPressed: _isLoading ? null : _fetchProductWiseReport,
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

  // ── VIEW LIST Body ─────────────────────────────────────────────────────────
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

  Widget _buildHeaderCell(String text, {bool alignRight = false}) =>
      Padding(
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
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _buildTotalRow() {
    final double netTotal = _report?.netTotal ?? 0.0;
    return Padding(
      padding: const EdgeInsets.only(right: 14, bottom: 14, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                ' - ${(_currentPage * _pageSize + _pageSize) < totalItems
                ? (_currentPage * _pageSize + _pageSize)
                : totalItems}'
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
                icon:
                const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
                onPressed: _currentPage > 0
                    ? () => setState(() => _currentPage--)
                    : null,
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
                icon:
                const Icon(Icons.arrow_forward_ios_rounded, size: 13),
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

  Widget _backBar() =>
      Container(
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
              onPressed: () =>
                  setState(() => _showList = false), // â† back to ADD NEW
            ),
            Expanded(
              child: const Text(
                'Product Wise Sales',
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

    Widget summaryItem(String label, double val, Color color, {bool isQty = false}) {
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
            isQty ? val.toStringAsFixed(0) : _fmtAmt(val),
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
                  r.productName.toLowerCase().contains(q) ||
                  r.hsn.toLowerCase().contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length
        ? (startIndex + _pageSize)
        : list.length;
    final pageList =
        list.isEmpty ? <_ProductWiseRecord>[] : list;

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // ── Back button bar ──
          _backBar(),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          // Search bar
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
                  hintText: 'Search product, hsn...',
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
                  style: TextStyle(
                      fontSize: sw * 0.030, color: _AppColors.textLight),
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
                  summaryItem(
                    'SALES',
                    _report!.totalSales,
                    _AppColors.primaryLight,
                  ),
                  summaryItem(
                    'RETURNS',
                    _report!.totalReturn,
                    _AppColors.red,
                  ),
                  summaryItem(
                    'NET QTY',
                    _report!.netTotalQty,
                    _AppColors.green,
                    isQty: true,
                  ),
                  summaryItem(
                    'NET AMT',
                    _report!.netTotal,
                    _AppColors.primary,
                  ),
                ],
              ),
            ),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No records found',
                      style: TextStyle(
                        fontSize: sw * 0.034,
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
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2.2),
                              1: FlexColumnWidth(1.4),
                              2: FlexColumnWidth(1.0),
                              3: FlexColumnWidth(1.4),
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
                                  color: _AppColors.primary,
                                ),
                                children: [
                                  _buildHeaderCell('Product Name'),
                                  _buildHeaderCell('HSN'),
                                  _buildHeaderCell('Qty', alignRight: true),
                                  _buildHeaderCell('amt', alignRight: true),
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
                                    _buildDataCell(
                                      pageList[i].productName,
                                      isBold: true,
                                    ),
                                    _buildDataCell(
                                      pageList[i].hsn.isNotEmpty ? pageList[i].hsn : '-',
                                    ),
                                    _buildDataCell(
                                      pageList[i].netQty.toStringAsFixed(0),
                                      alignRight: true,
                                    ),
                                    _buildDataCell(
                                      _fmtAmt(pageList[i].netAmount),
                                      alignRight: true,
                                      color: _AppColors.primary,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildTotalRow(),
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
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) =>
              Stack(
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
