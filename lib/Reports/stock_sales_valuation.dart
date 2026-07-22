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
//  STOCK SALES VALUATION REPORT PAGE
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

class _StockSalesValuationItem {
  final int sno;
  final String descr;
  final double stock;
  final double price;
  final double ttsales;
  final double sprice;
  final double tsales;

  const _StockSalesValuationItem({
    required this.sno,
    required this.descr,
    required this.stock,
    required this.price,
    required this.ttsales,
    required this.sprice,
    required this.tsales,
  });

  factory _StockSalesValuationItem.fromJson(Map<String, dynamic> json) => _StockSalesValuationItem(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        descr: json['descr']?.toString().trim() ?? '',
        stock: double.tryParse(json['stock']?.toString() ?? '') ?? 0.0,
        price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
        ttsales: double.tryParse(json['ttsales']?.toString() ?? '') ?? 0.0,
        sprice: double.tryParse(json['sprice']?.toString() ?? '') ?? 0.0,
        tsales: double.tryParse(json['tsales']?.toString() ?? '') ?? 0.0,
      );
}

class _StockSalesValuationReport {
  final int totalRows;
  final double totalTsales;
  final double totalTtsales;
  final List<_StockSalesValuationItem> data;

  const _StockSalesValuationReport({
    required this.totalRows,
    required this.totalTsales,
    required this.totalTtsales,
    required this.data,
  });

  factory _StockSalesValuationReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _StockSalesValuationReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalTsales: double.tryParse(json['total_tsales']?.toString() ?? '') ?? 0.0,
      totalTtsales: double.tryParse(json['total_ttsales']?.toString() ?? '') ?? 0.0,
      data: list.map((e) => _StockSalesValuationItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class StockSalesValuationPage extends StatefulWidget {
  const StockSalesValuationPage({super.key});

  @override
  State<StockSalesValuationPage> createState() => _StockSalesValuationPageState();
}

class _StockSalesValuationPageState extends State<StockSalesValuationPage> {
  bool _showList = false;

  // Filter parameters
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();

  List<_CategoryItem> _categories = [];
  _CategoryItem? _selectedCategory;
  bool _categoriesLoading = false;

  String _destination = 'EXCEL';
  bool _isLoadingReport = false;
  String? _errorMsg;

  _StockSalesValuationReport? _report;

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
        'report_type': 'stock valuation',
        'category': _selectedCategory?.id ?? '',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
      };

      debugPrint('[Stock Sales Valuation] Request payload: $body');

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('[Stock Sales Valuation] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _StockSalesValuationReport.fromJson(json);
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

            _lbl('From Date'),
            _dateTile(_fromDate, false),
            _lbl('To Date'),
            _dateTile(_toDate, true),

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
                    'Stock Sales Valuation',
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
              const Text('Total Cost Valuation:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.totalTtsales.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.primaryLight)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Sales Valuation:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.totalTsales.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.green)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();
    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
            .where(
              (r) => r.descr.toLowerCase().contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length ? (startIndex + _pageSize) : list.length;
    final pageList = list.isEmpty ? <_StockSalesValuationItem>[] : list;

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
                  hintText: 'Search item description...',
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
                      'No stock valuation records found',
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
                                2: FixedColumnWidth(80),  // Stock
                                3: FixedColumnWidth(80),  // Cost Price
                                4: FixedColumnWidth(100), // Cost Valuation
                                5: FixedColumnWidth(80),  // Sales Price
                                6: FixedColumnWidth(100), // Sales Valuation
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
                                    _buildHeaderCell('Stock', alignRight: true),
                                    _buildHeaderCell('Cost Price', alignRight: true),
                                    _buildHeaderCell('Cost Valuation', alignRight: true),
                                    _buildHeaderCell('Sales Price', alignRight: true),
                                    _buildHeaderCell('Sales Valuation', alignRight: true),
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
                                        pageList[i].descr.isEmpty ? '-' : pageList[i].descr,
                                        isBold: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].stock.toStringAsFixed(0),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].stock < 0
                                            ? _AppColors.red
                                            : (pageList[i].stock > 0 ? _AppColors.green : _AppColors.textDark),
                                      ),
                                      _buildDataCell(
                                        pageList[i].price.toStringAsFixed(0),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].ttsales.toStringAsFixed(0),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].ttsales < 0 ? _AppColors.red : null,
                                      ),
                                      _buildDataCell(
                                        pageList[i].sprice.toStringAsFixed(0),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].tsales.toStringAsFixed(0),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].tsales < 0 ? _AppColors.red : null,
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

