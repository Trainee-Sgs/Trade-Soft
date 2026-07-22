import 'dart:convert';
import 'package:flutter/material.dart';
import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  GST SALES REPORT DATEWISE PAGE
// ══════════════════════════════════════════════════════════════════════════════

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
class _GstDatewiseItem {
  final int sno;
  final String date;
  final double taxable;
  final double ttax;
  final double ttotal;
  final double tb0;
  final double ta0;
  final double tb5;
  final double ta5;
  final double tb12;
  final double ta12;
  final double tb18;
  final double ta18;
  final double tb28;
  final double ta28;

  const _GstDatewiseItem({
    required this.sno,
    required this.date,
    required this.taxable,
    required this.ttax,
    required this.ttotal,
    required this.tb0,
    required this.ta0,
    required this.tb5,
    required this.ta5,
    required this.tb12,
    required this.ta12,
    required this.tb18,
    required this.ta18,
    required this.tb28,
    required this.ta28,
  });

  factory _GstDatewiseItem.fromJson(Map<String, dynamic> json) {
    return _GstDatewiseItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0.0,
      ttax: double.tryParse(json['ttax']?.toString() ?? '') ?? 0.0,
      ttotal: double.tryParse(json['ttotal']?.toString() ?? '') ?? 0.0,
      tb0: double.tryParse(json['tb0']?.toString() ?? '') ?? 0.0,
      ta0: double.tryParse(json['ta0']?.toString() ?? '') ?? 0.0,
      tb5: double.tryParse(json['tb5']?.toString() ?? '') ?? 0.0,
      ta5: double.tryParse(json['ta5']?.toString() ?? '') ?? 0.0,
      tb12: double.tryParse(json['tb12']?.toString() ?? '') ?? 0.0,
      ta12: double.tryParse(json['ta12']?.toString() ?? '') ?? 0.0,
      tb18: double.tryParse(json['tb18']?.toString() ?? '') ?? 0.0,
      ta18: double.tryParse(json['ta18']?.toString() ?? '') ?? 0.0,
      tb28: double.tryParse(json['tb28']?.toString() ?? '') ?? 0.0,
      ta28: double.tryParse(json['ta28']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _GstDatewiseTotals {
  final double ttax;
  final double ta0;
  final double tb0;
  final double ta5;
  final double tb5;
  final double ta12;
  final double tb12;
  final double ta18;
  final double tb18;
  final double ta28;
  final double tb28;
  final double taxable;
  final double ttotal;

  const _GstDatewiseTotals({
    required this.ttax,
    required this.ta0,
    required this.tb0,
    required this.ta5,
    required this.tb5,
    required this.ta12,
    required this.tb12,
    required this.ta18,
    required this.tb18,
    required this.ta28,
    required this.tb28,
    required this.taxable,
    required this.ttotal,
  });

  factory _GstDatewiseTotals.fromJson(Map<String, dynamic> json) {
    return _GstDatewiseTotals(
      ttax: double.tryParse(json['ttax']?.toString() ?? '') ?? 0.0,
      ta0: double.tryParse(json['ta0']?.toString() ?? '') ?? 0.0,
      tb0: double.tryParse(json['tb0']?.toString() ?? '') ?? 0.0,
      ta5: double.tryParse(json['ta5']?.toString() ?? '') ?? 0.0,
      tb5: double.tryParse(json['tb5']?.toString() ?? '') ?? 0.0,
      ta12: double.tryParse(json['ta12']?.toString() ?? '') ?? 0.0,
      tb12: double.tryParse(json['tb12']?.toString() ?? '') ?? 0.0,
      ta18: double.tryParse(json['ta18']?.toString() ?? '') ?? 0.0,
      tb18: double.tryParse(json['tb18']?.toString() ?? '') ?? 0.0,
      ta28: double.tryParse(json['ta28']?.toString() ?? '') ?? 0.0,
      tb28: double.tryParse(json['tb28']?.toString() ?? '') ?? 0.0,
      taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0.0,
      ttotal: double.tryParse(json['ttotal']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _GstDatewiseReport {
  final int totalRows;
  final _GstDatewiseTotals totals;
  final List<_GstDatewiseItem> items;

  const _GstDatewiseReport({
    required this.totalRows,
    required this.totals,
    required this.items,
  });

  factory _GstDatewiseReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _GstDatewiseReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totals: _GstDatewiseTotals.fromJson(json['totals'] ?? {}),
      items: list.map((e) => _GstDatewiseItem.fromJson(e)).toList(),
    );
  }
}

// ── Page Widget ───────────────────────────────────────────────────────────────
class GstSalesDatewiseReportsPage extends StatefulWidget {
  const GstSalesDatewiseReportsPage({super.key});

  @override
  State<GstSalesDatewiseReportsPage> createState() => _GstSalesDatewiseReportsPageState();
}

class _GstSalesDatewiseReportsPageState extends State<GstSalesDatewiseReportsPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  // Dropdown list assets
  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  late List<String> _years;

  List<Map<String, String>> _categories = [];
  bool _isLoadingCategories = false;

  // Selected values
  String _selectedCategory = '';
  late String _selectedMonth;
  late String _selectedYear;
  String _destination = 'EXCEL';

  _GstDatewiseReport? _report;

  // Search & Pagination
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  // Fixed widths for the 14 columns
  final List<double> _colWidths = [
    90,  // Date
    95,  // Taxable
    85,  // Tax
    95,  // Total
    110, // Taxbl.Amt @0%
    100, // Tax Amt @0%
    110, // Taxbl.Amt @5%
    100, // Tax Amt @5%
    115, // Taxbl.Amt @12%
    100, // Tax Amt @12%
    115, // Taxbl.Amt @18%
    100, // Tax Amt @18%
    115, // Taxbl.Amt @28%
    100  // Tax Amt @28%
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = _months[now.month - 1];
    _selectedYear = now.year.toString();
    _years = List.generate(16, (i) => (2020 + i).toString());
    _fetchCategories();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
        'cid': (cid == 0) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': lt == 0.0 ? '145' : lt.toString(),
        'ln': ln == 0.0 ? '145' : ln.toString(),
        'form': 'sm_main_form_26',
        'select': 'id,name',
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          final list = parsed['data'] as List? ?? [];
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

      final body = {
        'type': '84',
        'cid': (cid == 0) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': lt == 0.0 ? '145' : lt.toString(),
        'ln': ln == 0.0 ? '145' : ln.toString(),
        'report_type': 'gst salesdate',
        'cat': _selectedCategory,
        'month': _selectedMonth.toLowerCase(),
        'year': _selectedYear,
      };

      debugPrint('[GST Sales Datewise Reports] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[GST Sales Datewise Reports] Response payload: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _GstDatewiseReport.fromJson(parsed);
            _isLoading = false;
            _showList = true;
            _currentPage = 0;
            _query = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to load report data';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server responded with status: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error fetching report: $e';
        _isLoading = false;
      });
    }
  }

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

  // ── Header UI Component ─────────────────────────────────────────────────────
  Widget _lbl(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _AppColors.textDark,
          ),
        ),
      );

  InputDecoration _dec() => InputDecoration(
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
        value: val,
        onChanged: fn,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: _AppColors.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
        decoration: _dec(),
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1)))
            .toList(),
      );

  // ── FILTER FORM UI ──────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('filterForm'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('Category'),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              onChanged: (v) => setState(() => _selectedCategory = v!),
              isExpanded: true,
              icon: _isLoadingCategories
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option')),
                ..._categories.map((c) => DropdownMenuItem(
                      value: c['id'] ?? '',
                      child: Text(c['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1),
                    )),
              ],
            ),

            _lbl('Month'),
            _dd(_selectedMonth, _months, (v) => setState(() => _selectedMonth = v!)),

            _lbl('Year'),
            _dd(_selectedYear, _years, (v) => setState(() => _selectedYear = v!)),

            _lbl('Destination'),
            _dd(_destination, ['EXCEL', 'PDF', 'SCREEN'], (v) => setState(() => _destination = v!)),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: _AppColors.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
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

  // ── HEADER & DATA CELLS ─────────────────────────────────────────────────────
  Widget _buildHeaderCell(String text, double width, {bool alignRight = false}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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

  Widget _buildDataCell(String text, double width, {bool alignRight = false, bool isBold = false, Color? color}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  // ── REPORT LIST UI ──────────────────────────────────────────────────────────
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

    final rawList = _report?.items ?? [];
    final filtered = q.isEmpty
        ? rawList
        : rawList
            .where((r) =>
                r.date.toLowerCase().contains(q))
            .toList();

    // Pagination slice
    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_GstDatewiseItem>[] : filtered;

    final totals = _report?.totals;

    return Column(
      children: [
        // Back Bar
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
                onPressed: () => setState(() => _showList = false),
              ),
              const Expanded(
                child: Text(
                  'GST Sales Report Datewise',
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
                onPressed: _report != null ? _shareExcel : null,
                tooltip: 'Share Excel',
              ),
              IconButton(
                icon: const Icon(Icons.picture_as_pdf, size: 20, color: _AppColors.primaryLight),
                onPressed: _report != null ? _sharePdf : null,
                tooltip: 'Share PDF',
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search Bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
              const SizedBox(height: 12),
              Text(
                '$totalRows records',
                style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Top Summary Row
        if (totals != null)
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summaryItem('TAXABLE', totals.taxable, _AppColors.primaryLight),
                summaryItem('TAX', totals.ttax, _AppColors.red),
                summaryItem('TOTAL', totals.ttotal, _AppColors.green),
              ],
            ),
          ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Horizontal Scrollable Data Table
        Expanded(
          child: pageList.isEmpty
              ? const Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(
                      color: _AppColors.textMid,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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
                          width: _tableTotalWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Table Header ──
                              Container(
                                color: _AppColors.primary,
                                child: Row(
                                  children: [
                                    _buildHeaderCell('Date', _colWidths[0]),
                                    _buildHeaderCell('Taxable', _colWidths[1], alignRight: true),
                                    _buildHeaderCell('Tax', _colWidths[2], alignRight: true),
                                    _buildHeaderCell('Total', _colWidths[3], alignRight: true),
                                    _buildHeaderCell('Taxbl.Amt @0%', _colWidths[4], alignRight: true),
                                    _buildHeaderCell('Tax Amt @0%', _colWidths[5], alignRight: true),
                                    _buildHeaderCell('Taxbl.Amt @5%', _colWidths[6], alignRight: true),
                                    _buildHeaderCell('Tax Amt @5%', _colWidths[7], alignRight: true),
                                    _buildHeaderCell('Taxbl.Amt @12%', _colWidths[8], alignRight: true),
                                    _buildHeaderCell('Tax Amt @12%', _colWidths[9], alignRight: true),
                                    _buildHeaderCell('Taxbl.Amt @18%', _colWidths[10], alignRight: true),
                                    _buildHeaderCell('Tax Amt @18%', _colWidths[11], alignRight: true),
                                    _buildHeaderCell('Taxbl.Amt @28%', _colWidths[12], alignRight: true),
                                    _buildHeaderCell('Tax Amt @28%', _colWidths[13], alignRight: true),
                                  ],
                                ),
                              ),

                              // ── Table Body ──
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    children: List.generate(pageList.length, (i) {
                                      final isEven = i % 2 == 0;
                                      final item = pageList[i];
                                      return Container(
                                        color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                                        child: Row(
                                          children: [
                                            _buildDataCell(item.date, _colWidths[0]),
                                            _buildDataCell(_fmtAmt(item.taxable), _colWidths[1], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ttax), _colWidths[2], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ttotal), _colWidths[3], alignRight: true, color: _AppColors.primary, isBold: true),
                                            _buildDataCell(_fmtAmt(item.tb0), _colWidths[4], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ta0), _colWidths[5], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.tb5), _colWidths[6], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ta5), _colWidths[7], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.tb12), _colWidths[8], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ta12), _colWidths[9], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.tb18), _colWidths[10], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ta18), _colWidths[11], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.tb28), _colWidths[12], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.ta28), _colWidths[13], alignRight: true),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),

                              // ── Table Totals Row ──
                              if (totals != null)
                                Container(
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFECEFF4),
                                    border: Border(
                                      top: BorderSide(color: _AppColors.border, width: 1.5),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      _buildDataCell('Total', _colWidths[0], isBold: true),
                                      _buildDataCell(_fmtAmt(totals.taxable), _colWidths[1], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ttax), _colWidths[2], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ttotal), _colWidths[3], alignRight: true, color: _AppColors.green, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.tb0), _colWidths[4], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ta0), _colWidths[5], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.tb5), _colWidths[6], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ta5), _colWidths[7], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.tb12), _colWidths[8], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ta12), _colWidths[9], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.tb18), _colWidths[10], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ta18), _colWidths[11], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.tb28), _colWidths[12], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.ta28), _colWidths[13], alignRight: true, isBold: true),
                                    ],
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

        // Pagination UI
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${startIndex + 1} – $endIndex of $totalRows',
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
                      onPressed: _currentPage > 0
                          ? () => setState(() => _currentPage--)
                          : null,
                      style: IconButton.styleFrom(
                        foregroundColor: _AppColors.primaryLight,
                        disabledForegroundColor: _AppColors.textLight,
                        padding: const EdgeInsets.all(6),
                      ),
                    ),
                    Text(
                      '${_currentPage + 1} / ${(totalRows / _pageSize).ceil()}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: _AppColors.textDark,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                      onPressed: (_currentPage + 1) * _pageSize < totalRows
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
      ],
    );
  }

  Future<void> _shareExcel() async {
    final list = _report?.items ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.date,
        item.taxable,
        item.ttax,
        item.ttotal,
        item.tb0,
        item.ta0,
        item.tb5,
        item.ta5,
        item.tb12,
        item.ta12,
        item.tb18,
        item.ta18,
        item.tb28,
        item.ta28,
      ]);
    }

    final totals = _report?.totals;

    await ReportExportService.shareExcel(
      context: context,
      title: 'GST Sales Report Datewise',
      fileName: 'gst_sales_report_datewise',
      headers: [
        'DATE', 'TAXABLE', 'TAX', 'TOTAL',
        'TB0', 'TA0', 'TB5', 'TA5', 'TB12', 'TA12', 'TB18', 'TA18', 'TB28', 'TA28'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total',
        totals.taxable, totals.ttax, totals.ttotal,
        totals.tb0, totals.ta0, totals.tb5, totals.ta5, totals.tb12, totals.ta12, totals.tb18, totals.ta18, totals.tb28, totals.ta28,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.date,
        _fmtAmt(item.taxable),
        _fmtAmt(item.ttax),
        _fmtAmt(item.ttotal),
        _fmtAmt(item.tb0),
        _fmtAmt(item.ta0),
        _fmtAmt(item.tb5),
        _fmtAmt(item.ta5),
        _fmtAmt(item.tb12),
        _fmtAmt(item.ta12),
        _fmtAmt(item.tb18),
        _fmtAmt(item.ta18),
        _fmtAmt(item.tb28),
        _fmtAmt(item.ta28),
      ]);
    }

    final totals = _report?.totals;

    await ReportExportService.sharePdf(
      context: context,
      title: 'GST Sales Report Datewise',
      fileName: 'gst_sales_report_datewise',
      headers: [
        'DATE', 'TAXABLE', 'TAX', 'TOTAL',
        'TB0', 'TA0', 'TB5', 'TA5', 'TB12', 'TA12', 'TB18', 'TA18', 'TB28', 'TA28'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total',
        _fmtAmt(totals.taxable), _fmtAmt(totals.ttax), _fmtAmt(totals.ttotal),
        _fmtAmt(totals.tb0), _fmtAmt(totals.ta0), _fmtAmt(totals.tb5), _fmtAmt(totals.ta5), _fmtAmt(totals.tb12), _fmtAmt(totals.ta12), _fmtAmt(totals.tb18), _fmtAmt(totals.ta18), _fmtAmt(totals.tb28), _fmtAmt(totals.ta28),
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
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}
