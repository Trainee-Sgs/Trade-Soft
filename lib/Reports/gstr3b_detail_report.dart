import 'dart:convert';

import '../Services/http_service.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  GSTR-3B DETAIL REPORT PAGE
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

class _Gstr3bDetailItem {
  final int sno;
  final String particulars;
  final String category;
  final double taxRate;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double total;

  const _Gstr3bDetailItem({
    required this.sno,
    required this.particulars,
    required this.category,
    required this.taxRate,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
  });

  factory _Gstr3bDetailItem.fromJson(Map<String, dynamic> json, int idx) {
    return _Gstr3bDetailItem(
      sno: idx + 1,
      particulars: json['part']?.toString() ?? '',
      category: json['cat']?.toString() ?? '',
      taxRate: double.tryParse(json['tax']?.toString() ?? '') ?? 0.0,
      taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0.0,
      cgst: double.tryParse(json['cgst']?.toString() ?? '') ?? 0.0,
      sgst: double.tryParse(json['sgst']?.toString() ?? '') ?? 0.0,
      igst: double.tryParse(json['igst']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _Gstr3bDetailReport {
  final int totalRows;
  final List<_Gstr3bDetailItem> items;

  const _Gstr3bDetailReport({
    required this.totalRows,
    required this.items,
  });

  factory _Gstr3bDetailReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    List<_Gstr3bDetailItem> parsedItems = [];
    for (int i = 0; i < list.length; i++) {
      parsedItems.add(_Gstr3bDetailItem.fromJson(list[i], i));
    }
    return _Gstr3bDetailReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? list.length,
      items: parsedItems,
    );
  }
}

class Gstr3bDetailReportPage extends StatefulWidget {
  const Gstr3bDetailReportPage({super.key});

  @override
  State<Gstr3bDetailReportPage> createState() => _Gstr3bDetailReportPageState();
}

class _Gstr3bDetailReportPageState extends State<Gstr3bDetailReportPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  late List<String> _years;

  late String _selectedMonth;
  late String _selectedYear;
  String _destination = 'EXCEL';

  _Gstr3bDetailReport? _report;

  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  final List<double> _colWidths = [
    150, // PARTICULARS
    120, // CATEGORY
    80,  // TAX RATE
    100, // TAXABLE VALUE
    100, // CGST
    100, // SGST
    100, // IGST
    110  // TOTAL
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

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
        'report_type': 'gst r3bdetail',
        'month': _selectedMonth.toLowerCase(),
        'year': _selectedYear,
      };

      debugPrint('[GSTR-3B Detail Report] Request: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[GSTR-3B Detail Report] Response: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _Gstr3bDetailReport.fromJson(parsed);
            _isLoading = false;
            _showList = true;
            _currentPage = 0;
            _query = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'GSTR-3B Detail data is not available on the server';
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
        _errorMsg = 'Error fetching GSTR-3B Detail: $e';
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

  Widget _lbl(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _AppColors.textDark),
        ),
      );

  InputDecoration _dec() => InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
      );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        value: val,
        onChanged: fn,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
        style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
        decoration: _dec(),
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1)))
            .toList(),
      );

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('filterForm'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                  style: const TextStyle(color: _AppColors.red, fontSize: 13, fontWeight: FontWeight.w600),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('DISPLAY', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      );

  Widget _buildHeaderCell(String text, double width, {bool alignRight = false}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(text, textAlign: alignRight ? TextAlign.right : TextAlign.left, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
      );

  Widget _buildDataCell(String text, double width, {bool alignRight = false, bool isBold = false, Color? color}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(text, textAlign: alignRight ? TextAlign.right : TextAlign.left, style: TextStyle(fontSize: 11, fontWeight: isBold ? FontWeight.bold : FontWeight.w500, color: color ?? _AppColors.textDark)),
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double val, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: sw * 0.024, fontWeight: FontWeight.bold, color: _AppColors.textMid)),
          const SizedBox(height: 2),
          Text(_fmtAmt(val), style: TextStyle(fontSize: sw * 0.028, fontWeight: FontWeight.w800, color: color)),
        ],
      );
    }

    final rawList = _report?.items ?? [];
    final filtered = q.isEmpty
        ? rawList
        : rawList
            .where((r) =>
                r.particulars.toLowerCase().contains(q) ||
                r.category.toLowerCase().contains(q))
            .toList();

    // Client side totals calculation
    double sumTaxable = 0;
    double sumCgst = 0;
    double sumSgst = 0;
    double sumIgst = 0;
    double sumTotal = 0;
    for (final item in filtered) {
      sumTaxable += item.taxable;
      sumCgst += item.cgst;
      sumSgst += item.sgst;
      sumIgst += item.igst;
      sumTotal += item.total;
    }

    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_Gstr3bDetailItem>[] : filtered;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.primary), onPressed: () => setState(() => _showList = false)),
              const Expanded(
                child: Text('GSTR-3B(Detail) Report', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _AppColors.textDark)),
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
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: sh * 0.045,
                decoration: BoxDecoration(color: _AppColors.bg, borderRadius: BorderRadius.circular(sw * 0.022), border: Border.all(color: _AppColors.border)),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() { _query = v; _currentPage = 0; }),
                  style: TextStyle(fontSize: sw * 0.033, color: _AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: 'Search particulars, category...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: sw * 0.030),
                    prefixIcon: Icon(Icons.search_rounded, size: sw * 0.042, color: _AppColors.textLight),
                    suffixIcon: _query.isNotEmpty ? GestureDetector(onTap: () => setState(() { _searchCtrl.clear(); _query = ''; _currentPage = 0; }), child: Icon(Icons.close_rounded, size: sw * 0.038, color: _AppColors.textLight)) : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('$totalRows records', style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              summaryItem('TAXABLE', sumTaxable, _AppColors.primaryLight),
              summaryItem('TAX', (sumCgst + sumSgst + sumIgst), _AppColors.red),
              summaryItem('TOTAL', sumTotal, _AppColors.green),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: pageList.isEmpty
              ? const Center(child: Text('No records found', style: TextStyle(color: _AppColors.textMid, fontSize: 13, fontWeight: FontWeight.w500)))
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _AppColors.border), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))]),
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
                              Container(
                                color: _AppColors.primary,
                                child: Row(
                                  children: [
                                    _buildHeaderCell('PARTICULARS', _colWidths[0]),
                                    _buildHeaderCell('CATEGORY', _colWidths[1]),
                                    _buildHeaderCell('TAX RATE', _colWidths[2], alignRight: true),
                                    _buildHeaderCell('TAXABLE VALUE', _colWidths[3], alignRight: true),
                                    _buildHeaderCell('CGST', _colWidths[4], alignRight: true),
                                    _buildHeaderCell('SGST', _colWidths[5], alignRight: true),
                                    _buildHeaderCell('IGST', _colWidths[6], alignRight: true),
                                    _buildHeaderCell('TOTAL', _colWidths[7], alignRight: true),
                                  ],
                                ),
                              ),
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
                                            _buildDataCell(item.particulars, _colWidths[0]),
                                            _buildDataCell(item.category.isEmpty ? '-' : item.category, _colWidths[1]),
                                            _buildDataCell('${item.taxRate.toStringAsFixed(0)}%', _colWidths[2], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.taxable), _colWidths[3], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.cgst), _colWidths[4], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.sgst), _colWidths[5], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.igst), _colWidths[6], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.total), _colWidths[7], alignRight: true, color: _AppColors.primary, isBold: true),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                              Container(
                                decoration: const BoxDecoration(color: Color(0xFFECEFF4), border: Border(top: BorderSide(color: _AppColors.border, width: 1.5))),
                                child: Row(
                                  children: [
                                    _buildDataCell('Total', _colWidths[0], isBold: true),
                                    _buildDataCell('', _colWidths[1]),
                                    _buildDataCell('', _colWidths[2]),
                                    _buildDataCell(_fmtAmt(sumTaxable), _colWidths[3], alignRight: true, isBold: true),
                                    _buildDataCell(_fmtAmt(sumCgst), _colWidths[4], alignRight: true, isBold: true),
                                    _buildDataCell(_fmtAmt(sumSgst), _colWidths[5], alignRight: true, isBold: true),
                                    _buildDataCell(_fmtAmt(sumIgst), _colWidths[6], alignRight: true, isBold: true),
                                    _buildDataCell(_fmtAmt(sumTotal), _colWidths[7], alignRight: true, color: _AppColors.green, isBold: true),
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

        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Showing ${startIndex + 1} – $endIndex of $totalRows', style: const TextStyle(fontSize: 11.5, color: _AppColors.textMid, fontWeight: FontWeight.w500)),
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13), onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null, style: IconButton.styleFrom(foregroundColor: _AppColors.primaryLight, disabledForegroundColor: _AppColors.textLight, padding: const EdgeInsets.all(6))),
                    Text('${_currentPage + 1} / ${(totalRows / _pageSize).ceil()}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
                    IconButton(icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13), onPressed: (_currentPage + 1) * _pageSize < totalRows ? () => setState(() => _currentPage++) : null, style: IconButton.styleFrom(foregroundColor: _AppColors.primaryLight, disabledForegroundColor: _AppColors.textLight, padding: const EdgeInsets.all(6))),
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
        item.particulars,
        item.category.isEmpty ? '-' : item.category,
        '${item.taxRate.toStringAsFixed(0)}%',
        item.taxable,
        item.cgst,
        item.sgst,
        item.igst,
        item.total,
      ]);
    }

    double sumTaxable = 0, sumCgst = 0, sumSgst = 0, sumIgst = 0, sumTotal = 0;
    for (var i in list) {
      sumTaxable += i.taxable;
      sumCgst += i.cgst;
      sumSgst += i.sgst;
      sumIgst += i.igst;
      sumTotal += i.total;
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'GSTR-3B(Detail) Report',
      fileName: 'gstr3b_detail_report',
      headers: ['PARTICULARS', 'CATEGORY', 'TAX RATE', 'TAXABLE VALUE (₹)', 'CGST (₹)', 'SGST (₹)', 'IGST (₹)', 'TOTAL (₹)'],
      rows: rows,
      totalRow: [
        'Total', '', '',
        sumTaxable,
        sumCgst,
        sumSgst,
        sumIgst,
        sumTotal,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.particulars,
        item.category.isEmpty ? '-' : item.category,
        '${item.taxRate.toStringAsFixed(0)}%',
        _fmtAmt(item.taxable),
        _fmtAmt(item.cgst),
        _fmtAmt(item.sgst),
        _fmtAmt(item.igst),
        _fmtAmt(item.total),
      ]);
    }

    double sumTaxable = 0, sumCgst = 0, sumSgst = 0, sumIgst = 0, sumTotal = 0;
    for (var i in list) {
      sumTaxable += i.taxable;
      sumCgst += i.cgst;
      sumSgst += i.sgst;
      sumIgst += i.igst;
      sumTotal += i.total;
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'GSTR-3B(Detail) Report',
      fileName: 'gstr3b_detail_report',
      headers: ['PARTICULARS', 'CATEGORY', 'TAX RATE', 'TAXABLE VALUE', 'CGST', 'SGST', 'IGST', 'TOTAL'],
      rows: rows,
      totalRow: [
        'Total', '', '',
        _fmtAmt(sumTaxable),
        _fmtAmt(sumCgst),
        _fmtAmt(sumSgst),
        _fmtAmt(sumIgst),
        _fmtAmt(sumTotal),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(top: false, child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: _showList ? _viewListBody() : _addNewBody())),
    );
  }
}
