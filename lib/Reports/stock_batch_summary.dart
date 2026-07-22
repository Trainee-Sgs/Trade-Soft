import 'dart:async';

import '../Services/http_service.dart';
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

// ══════════════════════════════════════════════════════════════════════════════
//  STOCK BATCHWISE SUMMARY REPORT PAGE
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

// ── Data Models ───────────────────────────────────────────────────────────────
class _CategoryItem {
  final String id;
  final String name;

  const _CategoryItem({required this.id, required this.name});

  factory _CategoryItem.fromJson(Map<String, dynamic> json) => _CategoryItem(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
      );
}

class _BatchItem {
  final String id;
  final String batchNo;
  final String productId;

  const _BatchItem({
    required this.id,
    required this.batchNo,
    required this.productId,
  });

  factory _BatchItem.fromJson(Map<String, dynamic> json) => _BatchItem(
        id: json['id']?.toString() ?? '',
        batchNo: json['batch_no']?.toString() ?? '',
        productId: json['name']?.toString() ?? '', // product id
      );
}

class _StockBatchSummaryItem {
  final int sno;
  final String descr;
  final String batchNo;
  final String edate;
  final double opening;
  final double inward;
  final double outward;
  final double closing;

  const _StockBatchSummaryItem({
    required this.sno,
    required this.descr,
    required this.batchNo,
    required this.edate,
    required this.opening,
    required this.inward,
    required this.outward,
    required this.closing,
  });

  factory _StockBatchSummaryItem.fromJson(Map<String, dynamic> json) => _StockBatchSummaryItem(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        descr: json['descr']?.toString().trim() ?? '',
        batchNo: json['batch_no']?.toString() ?? '',
        edate: json['edate']?.toString() ?? '',
        opening: double.tryParse(json['opening']?.toString() ?? '') ?? 0.0,
        inward: double.tryParse(json['inward']?.toString() ?? '') ?? 0.0,
        outward: double.tryParse(json['outward']?.toString() ?? '') ?? 0.0,
        closing: double.tryParse(json['closing']?.toString() ?? json['stock']?.toString() ?? '') ?? 0.0,
      );
}

class _StockBatchSummaryReport {
  final int totalRows;
  final List<_StockBatchSummaryItem> data;

  const _StockBatchSummaryReport({
    required this.totalRows,
    required this.data,
  });

  factory _StockBatchSummaryReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _StockBatchSummaryReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      data: list.map((e) => _StockBatchSummaryItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class StockBatchwiseSummaryPage extends StatefulWidget {
  const StockBatchwiseSummaryPage({super.key});

  @override
  State<StockBatchwiseSummaryPage> createState() => _StockBatchwiseSummaryPageState();
}

class _StockBatchwiseSummaryPageState extends State<StockBatchwiseSummaryPage> {
  bool _showList = false;

  // Filter parameters
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  
  List<_CategoryItem> _categories = [];
  _CategoryItem? _selectedCategory;
  bool _categoriesLoading = false;

  // Product Selection
  final _productSearchCtrl = TextEditingController();
  String _selectedProductId = '';
  
  // Batch Selection
  final _batchCtrl = TextEditingController();

  String _destination = 'EXCEL';
  bool _isLoadingReport = false;
  String? _errorMsg;

  _StockBatchSummaryReport? _report;

  // View list pagination & search
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    setState(() => _categoriesLoading = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: {
          'type': '77',
          'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
          'device_id': (deviceId.isEmpty) ? '145' : deviceId,
          'lt': (lt == 0.0) ? '145' : lt.toString(),
          'ln': (ln == 0.0) ? '145' : ln.toString(),
          'form': 'sm_main_form_26',
          'select': 'id,name',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          setState(() {
            _categories = list.map((e) => _CategoryItem.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading categories: $e');
    } finally {
      if (mounted) setState(() => _categoriesLoading = false);
    }
  }



  Future<void> _fetchReport() async {
    setState(() {
      _isLoadingReport = true;
      _errorMsg = null;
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
        'report_type': 'stock batch summary',
        'category': _selectedCategory?.id ?? '',
        'pid': _selectedProductId,
        'batchid': _batchCtrl.text.trim(),
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
      };

      debugPrint('[Stock Batchwise Summary] Request payload: $body');

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('[Stock Batchwise Summary] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _StockBatchSummaryReport.fromJson(json);
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = json['message']?.toString() ?? 'Failed to load report';
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server Error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error loading report: $e';
      });
    } finally {
      if (mounted) setState(() => _isLoadingReport = false);
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate,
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
      setState(() => _fromDate = picked);
    }
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate,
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
      setState(() => _toDate = picked);
    }
  }

  @override
  void dispose() {
    _productSearchCtrl.dispose();
    _batchCtrl.dispose();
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

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('From Date'),
            GestureDetector(
              onTap: _pickFromDate,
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
                      _fmt(_fromDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                  ],
                ),
              ),
            ),

            _lbl('To Date'),
            GestureDetector(
              onTap: _pickToDate,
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
                      _fmt(_toDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                  ],
                ),
              ),
            ),

            _lbl('Category'),
            DropdownButtonFormField<_CategoryItem>(
              initialValue: _selectedCategory,
              onChanged: (v) => setState(() => _selectedCategory = v),
              isExpanded: true,
              hint: _categoriesLoading
                  ? const Text('Loading categories...', style: TextStyle(fontSize: 13.5, color: _AppColors.textMid))
                  : const Text('Select Option', style: TextStyle(color: _AppColors.textLight, fontSize: 13.5)),
              icon: _categoriesLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _AppColors.primaryLight),
                    )
                  : const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: _categories
                  .map((e) => DropdownMenuItem<_CategoryItem>(value: e, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                  .toList(),
            ),

            _lbl('Product'),
            _InlineProductSearch(
              controller: _productSearchCtrl,
              onSelected: (name, id) {
                setState(() {
                  _productSearchCtrl.text = name;
                  _selectedProductId = id;
                });
              },
            ),

            _lbl('Batch'),
            TextFormField(
              controller: _batchCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Enter Batch ID or Number'),
            ),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                  .toList(),
            ),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: _AppColors.red, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoadingReport ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: _isLoadingReport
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
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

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
                child: Padding(
                  padding: EdgeInsets.only(right: 48.0),
                  child: Text(
                    'Stock Batchwise Summary',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _AppColors.textDark,
                    ),
                  ),
                ),
              ),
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
              (r) => r.descr.toLowerCase().contains(q) || r.batchNo.toLowerCase().contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length ? (startIndex + _pageSize) : list.length;
    final pageList = list.isEmpty ? <_StockBatchSummaryItem>[] : list;

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _backBar(),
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
                  hintText: 'Search item/batch description...',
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
                      'No stock records found',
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
                                1: FixedColumnWidth(160), // Description
                                2: FixedColumnWidth(100), // Batch No
                                3: FixedColumnWidth(100), // Expiry Date
                                4: FixedColumnWidth(80),  // Opening
                                5: FixedColumnWidth(80),  // Inward
                                6: FixedColumnWidth(80),  // Outward
                                7: FixedColumnWidth(80),  // Closing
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
                                    _buildHeaderCell('Description'),
                                    _buildHeaderCell('Batch No'),
                                    _buildHeaderCell('Expiry Date'),
                                    _buildHeaderCell('Opening', alignRight: true),
                                    _buildHeaderCell('Inward', alignRight: true),
                                    _buildHeaderCell('Outward', alignRight: true),
                                    _buildHeaderCell('Closing', alignRight: true),
                                  ],
                                ),
                                for (int i = 0; i < pageList.length; i++)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      _buildDataCell(pageList[i].sno.toString()),
                                      _buildDataCell(
                                        pageList[i].descr.isEmpty ? '[No Description]' : pageList[i].descr,
                                        isBold: true,
                                        color: pageList[i].descr.isEmpty ? _AppColors.textLight : null,
                                      ),
                                      _buildDataCell(pageList[i].batchNo.isEmpty ? '-' : pageList[i].batchNo),
                                      _buildDataCell(pageList[i].edate.isEmpty ? '-' : pageList[i].edate),
                                      _buildDataCell(pageList[i].opening.toStringAsFixed(0), alignRight: true),
                                      _buildDataCell(pageList[i].inward.toStringAsFixed(0), alignRight: true),
                                      _buildDataCell(pageList[i].outward.toStringAsFixed(0), alignRight: true),
                                      _buildDataCell(
                                        pageList[i].closing.toStringAsFixed(0),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].closing < 0
                                            ? _AppColors.red
                                            : (pageList[i].closing > 0 ? _AppColors.green : _AppColors.textDark),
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
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [...previousChildren, ?currentChild],
          ),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}

// ── Inline Product Search Widget ──────────────────────────────────────────────
class _InlineProductSearch extends StatefulWidget {
  final TextEditingController controller;
  final void Function(String name, String id) onSelected;

  const _InlineProductSearch({
    required this.controller,
    required this.onSelected,
  });

  @override
  State<_InlineProductSearch> createState() => _InlineProductSearchState();
}

class _InlineProductSearchState extends State<_InlineProductSearch> {
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  bool _showDropdown = false;
  bool _isLoading = false;
  List<Map<String, String>> _results = [];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _search(widget.controller.text);
        setState(() => _showDropdown = true);
      } else {
        // Delayed to allow tap on dropdown item
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _showDropdown = false);
        });
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      if (mounted) {
        setState(() {
          _results = [];
          _isLoading = false;
        });
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: {
          'type': '57',
          'cid': cid.toString(),
          'lt': lt.toString(),
          'ln': ln.toString(),
          'device_id': deviceId,
          'search': q,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final data = resJson['data'] as List? ?? [];
          final temp = <Map<String, String>>[];
          for (final item in data) {
            final id = item['id']?.toString() ?? '';
            final name = item['name']?.toString() ?? '';
            if (id.isNotEmpty && name.isNotEmpty) {
              temp.add({'id': id, 'name': name});
            }
          }
          if (mounted) {
            setState(() {
              _results = temp;
              _isLoading = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Product search error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _focusNode.hasFocus ? _AppColors.primaryLight : _AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.search_rounded, size: 18, color: _AppColors.textMid),
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                  decoration: const InputDecoration(
                    hintText: 'Search Product...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: 13.5),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (val) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () => _search(val));
                  },
                ),
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _AppColors.primaryLight),
                  ),
                ),
            ],
          ),
        ),
        if (_showDropdown && _results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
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
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final item = _results[i];
                return ListTile(
                  title: Text(item['name'] ?? '', style: const TextStyle(fontSize: 13.5)),
                  onTap: () {
                    widget.onSelected(item['name'] ?? '', item['id'] ?? '');
                    setState(() {
                      _showDropdown = false;
                      _focusNode.unfocus();
                    });
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

