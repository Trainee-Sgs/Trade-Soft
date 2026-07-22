import 'dart:convert';
import 'package:flutter/material.dart';

import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  GST SALES TCS REPORT PAGE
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
class _GstTcsItem {
  final int sno;
  final String date;
  final String billNo;
  final String name;
  final String gst;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double tcs;
  final double total;

  const _GstTcsItem({
    required this.sno,
    required this.date,
    required this.billNo,
    required this.name,
    required this.gst,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.tcs,
    required this.total,
  });

  factory _GstTcsItem.fromJson(Map<String, dynamic> json) {
    return _GstTcsItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      billNo: json['bill_no']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      gst: json['gst']?.toString() ?? json['gstin']?.toString() ?? '',
      taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0.0,
      cgst: double.tryParse(json['cgst']?.toString() ?? '') ?? 0.0,
      sgst: double.tryParse(json['sgst']?.toString() ?? '') ?? 0.0,
      igst: double.tryParse(json['igst']?.toString() ?? '') ?? 0.0,
      tcs: double.tryParse(json['tcs']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _GstTcsTotals {
  final double totalTaxable;
  final double totalCgst;
  final double totalSgst;
  final double totalIgst;
  final double totalTcs;
  final double total;

  const _GstTcsTotals({
    required this.totalTaxable,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalIgst,
    required this.totalTcs,
    required this.total,
  });

  factory _GstTcsTotals.fromJson(Map<String, dynamic> json) {
    return _GstTcsTotals(
      totalTaxable: double.tryParse(json['total_taxable']?.toString() ?? '') ?? 0.0,
      totalCgst: double.tryParse(json['total_cgst']?.toString() ?? '') ?? 0.0,
      totalSgst: double.tryParse(json['total_sgst']?.toString() ?? '') ?? 0.0,
      totalIgst: double.tryParse(json['total_igst']?.toString() ?? '') ?? 0.0,
      totalTcs: double.tryParse(json['total_tcs']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _GstTcsReport {
  final int totalRows;
  final _GstTcsTotals totals;
  final List<_GstTcsItem> items;

  const _GstTcsReport({
    required this.totalRows,
    required this.totals,
    required this.items,
  });

  factory _GstTcsReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _GstTcsReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totals: _GstTcsTotals.fromJson(json),
      items: list.map((e) => _GstTcsItem.fromJson(e)).toList(),
    );
  }
}

// ── Customer Model ────────────────────────────────────────────────────────────
class _CustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const _CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory _CustomerModel.fromJson(Map<String, dynamic> json) => _CustomerModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString().trim() ?? '',
      );
}

// ── Page Widget ────────────────────────────────═══════════════════════════════
class GstSalesTcsReportPage extends StatefulWidget {
  const GstSalesTcsReportPage({super.key});

  @override
  State<GstSalesTcsReportPage> createState() => _GstSalesTcsReportPageState();
}

class _GstSalesTcsReportPageState extends State<GstSalesTcsReportPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  // Dropdown list assets
  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  late List<String> _years;

  // Text controller for Name Search input
  final _nameCtrl = TextEditingController();

  // Customer Autocomplete search state
  List<_CustomerModel> _customers = [];
  bool _searchingCustomers = false;
  _CustomerModel? _selectedCustomer;

  // Selected values
  late String _selectedMonth;
  late String _selectedYear;
  String _destination = 'EXCEL';

  _GstTcsReport? _report;

  Future<void> _searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _customers = [];
        _searchingCustomers = false;
      });
      return;
    }
    setState(() {
      _searchingCustomers = true;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': (cid == 0 || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'type': '56',
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'search': q,
      };

      debugPrint('[GST Sales TCS Report] Customer Search Request: $body');
      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          setState(() {
            _customers = list.map((e) => _CustomerModel.fromJson(e)).toList();
            _searchingCustomers = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('[GST Sales TCS Report] Customer Search error: $e');
    }
    setState(() {
      _searchingCustomers = false;
    });
  }

  // Search & Pagination
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  // Fixed widths for the 10 columns
  final List<double> _colWidths = [
    85,  // DATE
    85,  // BILL NO
    150, // NAME
    120, // GSTIN
    95,  // TAXABLE
    90,  // CGST
    90,  // SGST
    90,  // IGST
    90,  // TCS
    105  // TOTAL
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
    _nameCtrl.dispose();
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
        'report_type': 'gstsales tcs',
        'name': _nameCtrl.text,
        'month': _selectedMonth.toLowerCase(),
        'year': _selectedYear,
      };

      debugPrint('[GST Sales TCS Report] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[GST Sales TCS Report] Response payload: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _GstTcsReport.fromJson(parsed);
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
            _lbl('Name'),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec().copyWith(
                hintText: 'Search customer name...',
                hintStyle: const TextStyle(color: _AppColors.textLight, fontSize: 13),
              ),
              onChanged: _searchCustomers,
            ),

            if (_searchingCustomers)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _AppColors.primaryLight,
                    ),
                  ),
                ),
              ),

            if (_customers.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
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
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: _customers.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: _AppColors.border),
                  itemBuilder: (context, index) {
                    final c = _customers[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        c.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _AppColors.textDark,
                        ),
                      ),
                      subtitle: c.mobile.isNotEmpty
                          ? Text(
                              c.mobile,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _AppColors.textMid,
                              ),
                            )
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedCustomer = c;
                          _nameCtrl.text = c.name;
                          _customers = [];
                        });
                      },
                    );
                  },
                ),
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
                r.date.toLowerCase().contains(q) ||
                r.billNo.toLowerCase().contains(q) ||
                r.name.toLowerCase().contains(q) ||
                r.gst.toLowerCase().contains(q))
            .toList();

    // Pagination slice
    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_GstTcsItem>[] : filtered;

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
                  'GST Sales TCS Report',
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
                    hintText: 'Search date, bill no, name...',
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
                summaryItem('TAXABLE', totals.totalTaxable, _AppColors.primaryLight),
                summaryItem('TCS', totals.totalTcs, _AppColors.red),
                summaryItem('TOTAL', totals.total, _AppColors.green),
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
                                    _buildHeaderCell('DATE', _colWidths[0]),
                                    _buildHeaderCell('BILL NO', _colWidths[1]),
                                    _buildHeaderCell('NAME', _colWidths[2]),
                                    _buildHeaderCell('GSTIN', _colWidths[3]),
                                    _buildHeaderCell('TAXABLE', _colWidths[4], alignRight: true),
                                    _buildHeaderCell('CGST', _colWidths[5], alignRight: true),
                                    _buildHeaderCell('SGST', _colWidths[6], alignRight: true),
                                    _buildHeaderCell('IGST', _colWidths[7], alignRight: true),
                                    _buildHeaderCell('TCS', _colWidths[8], alignRight: true),
                                    _buildHeaderCell('TOTAL', _colWidths[9], alignRight: true),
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
                                            _buildDataCell(item.billNo, _colWidths[1]),
                                            _buildDataCell(item.name, _colWidths[2]),
                                            _buildDataCell(item.gst.isEmpty ? '-' : item.gst, _colWidths[3]),
                                            _buildDataCell(_fmtAmt(item.taxable), _colWidths[4], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.cgst), _colWidths[5], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.sgst), _colWidths[6], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.igst), _colWidths[7], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.tcs), _colWidths[8], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.total), _colWidths[9], alignRight: true, color: _AppColors.primary, isBold: true),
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
                                      _buildDataCell('', _colWidths[1]),
                                      _buildDataCell('', _colWidths[2]),
                                      _buildDataCell('', _colWidths[3]),
                                      _buildDataCell(_fmtAmt(totals.totalTaxable), _colWidths[4], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.totalCgst), _colWidths[5], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.totalSgst), _colWidths[6], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.totalIgst), _colWidths[7], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.totalTcs), _colWidths[8], alignRight: true, isBold: true),
                                      _buildDataCell(_fmtAmt(totals.total), _colWidths[9], alignRight: true, color: _AppColors.green, isBold: true),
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
        item.billNo,
        item.name,
        item.gst,
        item.taxable,
        item.cgst,
        item.sgst,
        item.igst,
        item.tcs,
        item.total,
      ]);
    }

    final totals = _report?.totals;

    await ReportExportService.shareExcel(
      context: context,
      title: 'GST Sales TCS Report',
      fileName: 'gst_sales_tcs_report',
      headers: [
        'DATE', 'BILL NO', 'NAME', 'GSTIN', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TCS', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '',
        totals.totalTaxable, totals.totalCgst, totals.totalSgst, totals.totalIgst, totals.totalTcs, totals.total,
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
        item.name,
        item.gst.isEmpty ? '-' : item.gst,
        _fmtAmt(item.taxable),
        _fmtAmt(item.cgst),
        _fmtAmt(item.sgst),
        _fmtAmt(item.igst),
        _fmtAmt(item.tcs),
        _fmtAmt(item.total),
      ]);
    }

    final totals = _report?.totals;

    await ReportExportService.sharePdf(
      context: context,
      title: 'GST Sales TCS Report',
      fileName: 'gst_sales_tcs_report',
      headers: [
        'DATE', 'BILL NO', 'NAME', 'GSTIN', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TCS', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '',
        _fmtAmt(totals.totalTaxable), _fmtAmt(totals.totalCgst), _fmtAmt(totals.totalSgst), _fmtAmt(totals.totalIgst), _fmtAmt(totals.totalTcs), _fmtAmt(totals.total),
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
