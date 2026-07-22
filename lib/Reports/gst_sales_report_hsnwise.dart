import 'dart:convert';
import 'package:flutter/material.dart';
import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  GST SALES REPORT HSN WISE PAGE
// ══════════════════════════════════════════════════════════════════════════════

class _AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Color(0xFFF4F6F9);
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFAABBCC);
  static const border       = Color(0xFFE2E8F0);
  static const green        = Color(0xFF28A745);
}

// ── Models ────────────────────────────────────────────────────────────────────
class _CategoryModel {
  final String id;
  final String name;
  const _CategoryModel({required this.id, required this.name});
  factory _CategoryModel.fromJson(Map<String, dynamic> j) => _CategoryModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
      );
}

class _HsnItem {
  final String hsn;
  final String cat;
  final String pcat; // Category ID
  final String taxType; // Tax Rate
  final double qty;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double total;

  const _HsnItem({
    required this.hsn,
    required this.cat,
    required this.pcat,
    required this.taxType,
    required this.qty,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
  });

  factory _HsnItem.fromJson(Map<String, dynamic> j) => _HsnItem(
        hsn:     j['hsn']?.toString() ?? '',
        cat:     j['cat']?.toString() ?? '',
        pcat:    j['pcat']?.toString() ?? '',
        taxType: j['tax_type']?.toString() ?? '',
        qty:     double.tryParse(j['qty']?.toString() ?? '') ?? 0.0,
        taxable: double.tryParse(j['taxable']?.toString() ?? '') ?? 0.0,
        cgst:    double.tryParse(j['cgst']?.toString() ?? '') ?? 0.0,
        sgst:    double.tryParse(j['sgst']?.toString() ?? '') ?? 0.0,
        igst:    double.tryParse(j['igst']?.toString() ?? '') ?? 0.0,
        total:   double.tryParse(j['ttotal']?.toString() ?? '') ?? 0.0,
      );
}

class _HsnReport {
  final double totalTaxable;
  final double totalCgst;
  final double totalSgst;
  final double totalIgst;
  final double total;
  final List<_HsnItem> items;

  const _HsnReport({
    required this.totalTaxable,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalIgst,
    required this.total,
    required this.items,
  });

  factory _HsnReport.fromJson(Map<String, dynamic> j) {
    final list = j['data'] as List? ?? [];
    return _HsnReport(
      totalTaxable: double.tryParse(j['total_taxable']?.toString() ?? '') ?? 0.0,
      totalCgst:    double.tryParse(j['total_cgst']?.toString() ?? '') ?? 0.0,
      totalSgst:    double.tryParse(j['total_sgst']?.toString() ?? '') ?? 0.0,
      totalIgst:    double.tryParse(j['total_igst']?.toString() ?? '') ?? 0.0,
      total:        double.tryParse(j['total']?.toString() ?? '') ?? 0.0,
      items:        list.map((e) => _HsnItem.fromJson(e)).toList(),
    );
  }
}

// ── Column widths & headers ───────────────────────────────────────────────────
const List<double> _kColWidths = [100, 120, 80, 80, 110, 100, 100, 100, 120];
const List<String> _kHeaders   = ['HSN', 'CAT', 'TAX', 'QTY', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'];

class GstSalesReportHsnWisePage extends StatefulWidget {
  const GstSalesReportHsnWisePage({super.key});
  @override
  State<GstSalesReportHsnWisePage> createState() => _GstSalesReportHsnWisePageState();
}

class _GstSalesReportHsnWisePageState extends State<GstSalesReportHsnWisePage> {
  bool _showList  = false;
  bool _isLoading = false;
  String? _errorMsg;

  List<_CategoryModel> _categories = [];
  _CategoryModel?      _selectedCategory;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  late String _selectedMonth;

  List<String> _years = [];
  late String _selectedYear;

  _HsnReport? _report;

  final _searchCtrl = TextEditingController();
  String _query       = '';
  int    _currentPage = 0;
  static const int _pageSize = 15;

  double get _tableWidth => _kColWidths.reduce((a, b) => a + b);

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

  Future<Map<String, String>> _session() async {
    final s = await SessionManager.getAll();
    return {
      'cid':       s['cid']?.toString()       ?? '21472147',
      'lt':        s['lt']?.toString()         ?? '145',
      'ln':        s['ln']?.toString()         ?? '145',
      'device_id': s['device_id']?.toString()  ?? '145',
      'uid':       s['uid']?.toString()        ?? '1',
    };
  }

  Future<void> _fetchCategories() async {
    try {
      final s = await _session();
      final res = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'type': '77', ...s, 'form': 'sm_main_form_26', 'select': 'id,name'},
      );
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false || j['error'] == 'false') {
          final list = j['data'] as List? ?? [];
          if (mounted) setState(() => _categories = list.map((e) => _CategoryModel.fromJson(e as Map<String, dynamic>)).toList());
        }
      }
    } catch (e) { debugPrint('categories: $e'); }
  }

  Future<void> _fetchReport() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final s = await _session();
      final body = <String, String>{
        'type':        '84',
        'cid':         s['cid']!,
        'lt':          s['lt']!,
        'ln':          s['ln']!,
        'device_id':   s['device_id']!,
        'report_type': 'gstsales hsn',
        'month':       _selectedMonth.toLowerCase(),
        'year':        _selectedYear,
      };

      final res = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final parsed = jsonDecode(res.body);
        if (parsed['error'] == false) {
          setState(() {
            _report      = _HsnReport.fromJson(parsed);
            _isLoading   = false;
            _showList    = true;
            _currentPage = 0;
            _query       = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() { _errorMsg = parsed['message']?.toString() ?? 'No data'; _isLoading = false; });
        }
      } else {
        setState(() { _errorMsg = 'Server error: ${res.statusCode}'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = 'Error: $e'; _isLoading = false; });
    }
  }

  // ── Formatters ──────────────────────────────────────────────────────────────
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

  // ── Cell widgets ────────────────────────────────────────────────────────────
  Widget _hCell(String t, double w, {bool right = false}) => SizedBox(
        width: w,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      );

  Widget _dCell(String t, double w, {bool right = false, bool bold = false, Color? color}) => SizedBox(
        width: w,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? _AppColors.textDark)),
        ),
      );

  // ── Filter form ─────────────────────────────────────────────────────────────
  Widget _lbl(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _AppColors.textDark)),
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

  Widget _filterFormBody() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Category'),
          DropdownButtonFormField<_CategoryModel?>(
            value: _selectedCategory,
            onChanged: (v) => setState(() => _selectedCategory = v),
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
            decoration: _dec(),
            items: [
              const DropdownMenuItem<_CategoryModel?>(value: null, child: Text('Select Option')),
              ..._categories.map((c) => DropdownMenuItem<_CategoryModel?>(value: c, child: Text(c.name, overflow: TextOverflow.ellipsis, maxLines: 1))),
            ],
          ),
          _lbl('Month'),
          DropdownButtonFormField<String>(
            value: _selectedMonth,
            onChanged: (v) => setState(() => _selectedMonth = v!),
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
            decoration: _dec(),
            items: _months.map((m) => DropdownMenuItem<String>(value: m, child: Text(m, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
          ),
          _lbl('Year'),
          DropdownButtonFormField<String>(
            value: _selectedYear,
            onChanged: (v) => setState(() => _selectedYear = v!),
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
            decoration: _dec(),
            items: _years.map((y) => DropdownMenuItem<String>(value: y, child: Text(y, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
          ),
          _lbl('Destination'),
          DropdownButtonFormField<String>(
            value: 'EXCEL',
            onChanged: (v) {},
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
            style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
            decoration: _dec(),
            items: const [
              DropdownMenuItem<String>(value: 'EXCEL', child: Text('EXCEL')),
            ],
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _fetchReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: _AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 2,
              ),
              child: _isLoading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('DISPLAY', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            ),
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFCA28)),
              ),
              child: Text(_errorMsg!, style: const TextStyle(fontSize: 13, color: Color(0xFF856404))),
            ),
          ],
        ]),
      );

  // ── Report list ─────────────────────────────────────────────────────────────
  Widget _listBody() {
    final list = _report?.items ?? [];
    final filteredByCategory = _selectedCategory == null
        ? list
        : list.where((item) => item.pcat == _selectedCategory!.id).toList();

    final q = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? filteredByCategory
        : filteredByCategory.where((r) =>
            r.hsn.toLowerCase().contains(q) ||
            r.cat.toLowerCase().contains(q)).toList();

    final startIdx = _currentPage * _pageSize;
    final endIdx   = (startIdx + _pageSize).clamp(0, filtered.length);
    final pageList = filtered.isEmpty ? <_HsnItem>[] : filtered;

    final sumTaxable = filtered.fold(0.0, (a, b) => a + b.taxable);
    final sumCgst    = filtered.fold(0.0, (a, b) => a + b.cgst);
    final sumSgst    = filtered.fold(0.0, (a, b) => a + b.sgst);
    final sumIgst    = filtered.fold(0.0, (a, b) => a + b.igst);
    final sumTotal   = filtered.fold(0.0, (a, b) => a + b.total);

    return Column(children: [
      // Toolbar
      Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
            onPressed: () => setState(() => _showList = false),
          ),
          const Expanded(
            child: Text('GST Sales Report HSN wise',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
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
        ]),
      ),

      // Search + count
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            decoration: BoxDecoration(color: _AppColors.bg, borderRadius: BorderRadius.circular(8)),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Search HSN / category...',
                hintStyle: TextStyle(color: _AppColors.textLight, fontSize: 13),
                prefixIcon: Icon(Icons.search_rounded, size: 18, color: _AppColors.textLight),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: InputBorder.none,
                isDense: true,
              ),
              onChanged: (v) => setState(() { _query = v; _currentPage = 0; }),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Text('${filtered.length} records', style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: _AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(20)),
              child: Text('TOTAL: \u20B9${_fmtAmt(sumTotal)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _AppColors.primaryLight)),
            ),
          ]),
        ]),
      ),

      // Table
      Expanded(
        child: pageList.isEmpty
            ? const Center(child: Text('No records found', style: TextStyle(color: _AppColors.textMid, fontSize: 13)))
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: _tableWidth,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      color: _AppColors.primary,
                      child: Row(children: List.generate(_kHeaders.length, (i) =>
                          _hCell(_kHeaders[i], _kColWidths[i], right: i >= 4))),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: Column(children: List.generate(pageList.length, (i) {
                          final item = pageList[i];
                          return Container(
                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                            child: Row(children: [
                              _dCell(item.hsn, _kColWidths[0]),
                              _dCell(item.cat.isEmpty ? '-' : item.cat, _kColWidths[1]),
                              _dCell('${item.taxType}%', _kColWidths[2], right: true),
                              _dCell(item.qty.toString(), _kColWidths[3], right: true),
                              _dCell('\u20B9${_fmtAmt(item.taxable)}', _kColWidths[4], right: true),
                              _dCell('\u20B9${_fmtAmt(item.cgst)}', _kColWidths[5], right: true),
                              _dCell('\u20B9${_fmtAmt(item.sgst)}', _kColWidths[6], right: true),
                              _dCell('\u20B9${_fmtAmt(item.igst)}', _kColWidths[7], right: true),
                              _dCell('\u20B9${_fmtAmt(item.total)}', _kColWidths[8], right: true, bold: true, color: _AppColors.green),
                            ]),
                          );
                        })),
                      ),
                    ),
                  ]),
                ),
              ),
      ),

      // Grand total
      if (filtered.isNotEmpty)
        Container(
          color: _AppColors.primary.withOpacity(0.06),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            const Text('GRAND TOTAL: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _AppColors.textDark)),
            Text('\u20B9${_fmtAmt(sumTotal)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _AppColors.green)),
          ]),
        ),

      // Pagination
      if (filtered.length > _pageSize)
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 13),
              onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
              style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6)),
            ),
            Text('${_currentPage + 1} / ${(filtered.length / _pageSize).ceil()}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
              onPressed: (_currentPage + 1) * _pageSize < filtered.length
                  ? () => setState(() => _currentPage++)
                  : null,
              style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6)),
            ),
          ]),
        ),
    ]);
  }

  Future<void> _shareExcel() async {
    final list = _report?.items ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.hsn,
        item.cat,
        item.taxType,
        item.qty,
        item.taxable,
        item.cgst,
        item.sgst,
        item.igst,
        item.total,
      ]);
    }

    final r = _report;

    await ReportExportService.shareExcel(
      context: context,
      title: 'GST Sales Report HSN wise',
      fileName: 'gst_sales_report_hsnwise',
      headers: ['HSN', 'CAT', 'TAX', 'QTY', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'],
      rows: rows,
      totalRow: r == null ? null : [
        'Total', '', '', '',
        r.totalTaxable, r.totalCgst, r.totalSgst, r.totalIgst, r.total,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.hsn,
        item.cat.isEmpty ? '-' : item.cat,
        '${item.taxType}%',
        item.qty.toString(),
        _fmtAmt(item.taxable),
        _fmtAmt(item.cgst),
        _fmtAmt(item.sgst),
        _fmtAmt(item.igst),
        _fmtAmt(item.total),
      ]);
    }

    final r = _report;

    await ReportExportService.sharePdf(
      context: context,
      title: 'GST Sales Report HSN wise',
      fileName: 'gst_sales_report_hsnwise',
      headers: ['HSN', 'CAT', 'TAX', 'QTY', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'],
      rows: rows,
      totalRow: r == null ? null : [
        'Total', '', '', '',
        _fmtAmt(r.totalTaxable), _fmtAmt(r.totalCgst), _fmtAmt(r.totalSgst), _fmtAmt(r.totalIgst), _fmtAmt(r.total),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: Column(children: [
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
            child: _showList ? _listBody() : _filterFormBody(),
          ),
        ),
      ]),
    );
  }
}
