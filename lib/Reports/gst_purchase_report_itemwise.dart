import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  GST PURCHASE REPORT ITEMWISE PAGE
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
class _GstPurchaseItem {
  final int snoSeq;
  final String date;
  final String transNo;
  final String billNo;
  final double taxable;
  final double ttax;
  final String pcat;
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

  const _GstPurchaseItem({
    required this.snoSeq,
    required this.date,
    required this.transNo,
    required this.billNo,
    required this.taxable,
    required this.ttax,
    required this.pcat,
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

  factory _GstPurchaseItem.fromJson(Map<String, dynamic> j) => _GstPurchaseItem(
        snoSeq:  int.tryParse(j['sno_seq']?.toString() ?? '') ?? 0,
        date:    j['date']?.toString() ?? '',
        transNo: j['trans_no']?.toString() ?? '',
        billNo:  j['sno']?.toString() ?? '',
        taxable: double.tryParse(j['taxable']?.toString() ?? '') ?? 0.0,
        ttax:    double.tryParse(j['ttax']?.toString() ?? '') ?? 0.0,
        pcat:    j['pcat']?.toString() ?? '',
        ttotal:  double.tryParse(j['ttotal']?.toString() ?? '') ?? 0.0,
        tb0:     double.tryParse(j['tb0']?.toString() ?? '') ?? 0.0,
        ta0:     double.tryParse(j['ta0']?.toString() ?? '') ?? 0.0,
        tb5:     double.tryParse(j['tb5']?.toString() ?? '') ?? 0.0,
        ta5:     double.tryParse(j['ta5']?.toString() ?? '') ?? 0.0,
        tb12:    double.tryParse(j['tb12']?.toString() ?? '') ?? 0.0,
        ta12:    double.tryParse(j['ta12']?.toString() ?? '') ?? 0.0,
        tb18:    double.tryParse(j['tb18']?.toString() ?? '') ?? 0.0,
        ta18:    double.tryParse(j['ta18']?.toString() ?? '') ?? 0.0,
        tb28:    double.tryParse(j['tb28']?.toString() ?? '') ?? 0.0,
        ta28:    double.tryParse(j['ta28']?.toString() ?? '') ?? 0.0,
      );
}

class _GstPurchaseTotals {
  final double ttax;
  final double ta0;
  final double ta5;
  final double ta12;
  final double ta18;
  final double ta28;
  final double taxable;
  final double ttotal;
  final double tb0;
  final double tb5;
  final double tb12;
  final double tb18;
  final double tb28;

  const _GstPurchaseTotals({
    required this.ttax,
    required this.ta0,
    required this.ta5,
    required this.ta12,
    required this.ta18,
    required this.ta28,
    required this.taxable,
    required this.ttotal,
    required this.tb0,
    required this.tb5,
    required this.tb12,
    required this.tb18,
    required this.tb28,
  });

  factory _GstPurchaseTotals.fromJson(Map<String, dynamic> j) => _GstPurchaseTotals(
        ttax:    double.tryParse(j['ttax']?.toString() ?? '') ?? 0.0,
        ta0:     double.tryParse(j['ta0']?.toString() ?? '') ?? 0.0,
        ta5:     double.tryParse(j['ta5']?.toString() ?? '') ?? 0.0,
        ta12:    double.tryParse(j['ta12']?.toString() ?? '') ?? 0.0,
        ta18:    double.tryParse(j['ta18']?.toString() ?? '') ?? 0.0,
        ta28:    double.tryParse(j['ta28']?.toString() ?? '') ?? 0.0,
        taxable: double.tryParse(j['taxable']?.toString() ?? '') ?? 0.0,
        ttotal:  double.tryParse(j['ttotal']?.toString() ?? '') ?? 0.0,
        tb0:     double.tryParse(j['tb0']?.toString() ?? '') ?? 0.0,
        tb5:     double.tryParse(j['tb5']?.toString() ?? '') ?? 0.0,
        tb12:    double.tryParse(j['tb12']?.toString() ?? '') ?? 0.0,
        tb18:    double.tryParse(j['tb18']?.toString() ?? '') ?? 0.0,
        tb28:    double.tryParse(j['tb28']?.toString() ?? '') ?? 0.0,
      );
}

class _GstPurchaseReport {
  final int totalRows;
  final _GstPurchaseTotals totals;
  final List<_GstPurchaseItem> items;

  const _GstPurchaseReport({
    required this.totalRows,
    required this.totals,
    required this.items,
  });

  factory _GstPurchaseReport.fromJson(Map<String, dynamic> j) {
    final list = j['data'] as List? ?? [];
    return _GstPurchaseReport(
      totalRows: int.tryParse(j['total_rows']?.toString() ?? '') ?? 0,
      totals:    _GstPurchaseTotals.fromJson(j['totals'] ?? {}),
      items:     list.map((e) => _GstPurchaseItem.fromJson(e)).toList(),
    );
  }
}

// ── Column widths & headers ───────────────────────────────────────────────────
const List<double> _kColWidths = [85, 85, 90, 80, 95, 105, 95, 105, 95, 115, 100, 115, 100, 115, 100];
const List<String> _kHeaders   = [
  'Date', 'Bill No', 'Taxable', 'Tax', 'Total',
  'Taxbl.Amt @0%', 'Tax Amt @0%',
  'Taxbl.Amt @5%', 'Tax Amt @5%',
  'Taxbl.Amt @12%', 'Tax Amt @12%',
  'Taxbl.Amt @18%', 'Tax Amt @18%',
  'Taxbl.Amt @28%', 'Tax Amt @28%'
];

class GstPurchaseReportItemwisePage extends StatefulWidget {
  const GstPurchaseReportItemwisePage({super.key});
  @override
  State<GstPurchaseReportItemwisePage> createState() => _GstPurchaseReportItemwisePageState();
}

class _GstPurchaseReportItemwisePageState extends State<GstPurchaseReportItemwisePage> {
  bool _showList  = false;
  bool _isLoading = false;
  String? _errorMsg;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  late String _selectedMonth;

  List<String> _years = [];
  late String _selectedYear;

  _GstPurchaseReport? _report;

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
        'report_type': 'gst purchase intem',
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
            _report      = _GstPurchaseReport.fromJson(parsed);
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

  // ── Share ────────────────────────────────═══════════════════════════════════
  Future<void> _shareExcel() async {
    final list = _report?.items ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.date,
        item.billNo,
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
      title: 'GST Purchase Report Itemwise',
      fileName: 'gst_purchase_report_itemwise',
      headers: _kHeaders,
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '',
        totals.taxable, totals.ttax, totals.ttotal,
        totals.tb0, totals.ta0,
        totals.tb5, totals.ta5,
        totals.tb12, totals.ta12,
        totals.tb18, totals.ta18,
        totals.tb28, totals.ta28,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.date,
        item.billNo,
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
      title: 'GST Purchase Report Itemwise',
      fileName: 'gst_purchase_report_itemwise',
      headers: _kHeaders,
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '',
        _fmtAmt(totals.taxable), _fmtAmt(totals.ttax), _fmtAmt(totals.ttotal),
        _fmtAmt(totals.tb0), _fmtAmt(totals.ta0),
        _fmtAmt(totals.tb5), _fmtAmt(totals.ta5),
        _fmtAmt(totals.tb12), _fmtAmt(totals.ta12),
        _fmtAmt(totals.tb18), _fmtAmt(totals.ta18),
        _fmtAmt(totals.tb28), _fmtAmt(totals.ta28),
      ],
    );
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
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
      );

  Widget _filterFormBody() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
    final q = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? list
        : list.where((r) =>
            r.date.toLowerCase().contains(q) ||
            r.billNo.toLowerCase().contains(q)).toList();

    final startIdx = _currentPage * _pageSize;
    final endIdx   = (startIdx + _pageSize).clamp(0, filtered.length);
    final pageList = filtered.isEmpty ? <_GstPurchaseItem>[] : filtered;

    final t = _report?.totals;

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
            child: Text('GST Purchase Report Itemwise',
                textAlign: TextAlign.center,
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
                hintText: 'Search bill no / date...',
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
              child: Text('TOTAL: \u20B9${_fmtAmt(t?.ttotal ?? 0)}',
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
                          _hCell(_kHeaders[i], _kColWidths[i], right: i >= 2))),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: Column(children: List.generate(pageList.length, (i) {
                          final item = pageList[i];
                          return Container(
                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                            child: Row(children: [
                              _dCell(item.date, _kColWidths[0]),
                              _dCell(item.billNo.isEmpty ? '-' : item.billNo, _kColWidths[1]),
                              _dCell('\u20B9${_fmtAmt(item.taxable)}', _kColWidths[2], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ttax)}',    _kColWidths[3], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ttotal)}',  _kColWidths[4], right: true, bold: true, color: _AppColors.green),
                              _dCell('\u20B9${_fmtAmt(item.tb0)}',     _kColWidths[5], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ta0)}',     _kColWidths[6], right: true),
                              _dCell('\u20B9${_fmtAmt(item.tb5)}',     _kColWidths[7], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ta5)}',     _kColWidths[8], right: true),
                              _dCell('\u20B9${_fmtAmt(item.tb12)}',    _kColWidths[9], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ta12)}',    _kColWidths[10], right: true),
                              _dCell('\u20B9${_fmtAmt(item.tb18)}',    _kColWidths[11], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ta18)}',    _kColWidths[12], right: true),
                              _dCell('\u20B9${_fmtAmt(item.tb28)}',    _kColWidths[13], right: true),
                              _dCell('\u20B9${_fmtAmt(item.ta28)}',    _kColWidths[14], right: true),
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
      if (filtered.isNotEmpty && t != null)
        Container(
          color: _AppColors.primary.withOpacity(0.06),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            const Text('GRAND TOTAL: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _AppColors.textDark)),
            Text('\u20B9${_fmtAmt(t.ttotal)}',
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
