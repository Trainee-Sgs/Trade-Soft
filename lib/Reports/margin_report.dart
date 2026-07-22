import 'dart:convert';

import '../Services/http_service.dart';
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

// ══════════════════════════════════════════════════════════════════════════════
//  MARGIN REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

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
class _MarginRecord {
  final int    sno;
  final String pid;
  final String pname;
  final double qty;
  final double sprice;
  final double sum;
  final double pprice;
  final double psum;
  final double margin;

  const _MarginRecord({
    required this.sno,
    required this.pid,
    required this.pname,
    required this.qty,
    required this.sprice,
    required this.sum,
    required this.pprice,
    required this.psum,
    required this.margin,
  });

  factory _MarginRecord.fromJson(Map<String, dynamic> j) => _MarginRecord(
    sno:    int.tryParse(j['sno']?.toString()       ?? '') ?? 0,
    pid:    j['pid']?.toString()                    ?? '',
    pname:  j['pname']?.toString()                  ?? '',
    qty:    double.tryParse(j['qty']?.toString()    ?? '') ?? 0,
    sprice: double.tryParse(j['sprice']?.toString() ?? '') ?? 0,
    sum:    double.tryParse(j['sum']?.toString()    ?? '') ?? 0,
    pprice: double.tryParse(j['pprice']?.toString() ?? '') ?? 0,
    psum:   double.tryParse(j['psum']?.toString()   ?? '') ?? 0,
    margin: double.tryParse(j['margin']?.toString() ?? '') ?? 0,
  );
}

class _MarginReport {
  final String fromDate;
  final String toDate;
  final int    totalRows;
  final double totalSales;
  final double totalPur;
  final double totalMargin;
  final List<_MarginRecord> data;

  const _MarginReport({
    required this.fromDate,
    required this.toDate,
    required this.totalRows,
    required this.totalSales,
    required this.totalPur,
    required this.totalMargin,
    required this.data,
  });

  factory _MarginReport.fromJson(Map<String, dynamic> j) {
    final list = j['data'] as List? ?? [];
    return _MarginReport(
      fromDate:    j['from_date']?.toString()   ?? '',
      toDate:      j['to_date']?.toString()     ?? '',
      totalRows:   int.tryParse(j['total_rows']?.toString()     ?? '') ?? 0,
      totalSales:  double.tryParse(j['total_sales']?.toString() ?? '') ?? 0,
      totalPur:    double.tryParse(j['total_pur']?.toString()   ?? '') ?? 0,
      totalMargin: double.tryParse(j['total_margin']?.toString() ?? '') ?? 0,
      data: list.map((e) => _MarginRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class MarginReportPage extends StatefulWidget {
  const MarginReportPage({super.key});

  @override
  State<MarginReportPage> createState() => _MarginReportPageState();
}

class _MarginReportPageState extends State<MarginReportPage> {
  bool _showList = false;

  // Form
  DateTime _fromDate    = DateTime.now();
  DateTime _toDate      = DateTime.now();
  String   _category    = '';
  String   _destination = 'EXCEL';
  bool     _isLoading   = false;

  List<Map<String, String>> _categories          = [];
  bool                      _isLoadingCategories = false;

  // Report
  _MarginReport? _report;
  String?        _errorMsg;

  // List view
  final _searchCtrl = TextEditingController();
  String _query       = '';

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── API Calls ──────────────────────────────────────────────────────────────

  Future<void> _fetchCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'type'      : '77',
        'cid'       : (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id' : deviceId.isEmpty ? '145' : deviceId,
        'lt'        : (lt == 0.0)      ? '145' : lt.toString(),
        'ln'        : (ln == 0.0)      ? '145' : ln.toString(),
        'form'      : 'sm_main_form_26',
        'select'    : 'id,name',
      };

      final res = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false) {
          final list = j['data'] as List? ?? [];
          setState(() {
            _categories = list
                .map((e) => {
              'id'  : e['id']?.toString()   ?? '',
              'name': e['name']?.toString() ?? '',
            })
                .toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Category fetch error: $e');
    } finally {
      if (mounted) setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _fetchReport() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = <String, String>{
        'type'        : '84',
        'cid'         : (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id'   : deviceId.isEmpty ? '145' : deviceId,
        'lt'          : (lt == 0.0)      ? '145' : lt.toString(),
        'ln'          : (ln == 0.0)      ? '145' : ln.toString(),
        'report_type' : 'margin report',
        'sdate'       : _apiDate(_fromDate),
        'edate'       : _apiDate(_toDate),
        if (_category.isNotEmpty) 'category': _category,
      };

      debugPrint('[MarginReport] Request: $body');
      final res = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[MarginReport] Response: ${res.body}');

      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false) {
          setState(() {
            _report      = _MarginReport.fromJson(j);
            _isLoading   = false;
            _showList    = true;
            _query       = '';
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
        const Icon(Icons.calendar_today_rounded,
            size: 14, color: _AppColors.textMid),
        const SizedBox(width: 8),
        Text(_fmt(dt),
            style: const TextStyle(
                fontSize: 13.5, color: _AppColors.textDark)),
      ]),
    ),
  );

  Widget _buildHeaderCell(String text, {bool alignRight = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    child: Text(text,
        textAlign: alignRight ? TextAlign.right : TextAlign.center,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.white)),
  );

  Widget _buildDataCell(String text,
      {bool alignRight = false, bool isBold = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Text(text,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: TextStyle(
                fontSize: 10,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: color ?? _AppColors.textDark)),
      );

  Widget _backBar() => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: Row(children: [
      IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 18, color: _AppColors.primary),
        onPressed: () => setState(() => _showList = false),
      ),
      const Expanded(
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(right: 48),
            child: Text('Margin Report',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _AppColors.textDark)),
          ),
        ),
      ),
    ]),
  );


  // ── Filter Form ────────────────────────────────────────────────────────────

  Widget _filterFormBody() => SingleChildScrollView(
    key: const ValueKey('filterForm'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _lbl('From Date'),
        _dateTile(_fromDate, false),
        _lbl('To Date'),
        _dateTile(_toDate, true),
        _lbl('Category'),
        DropdownButtonFormField<String>(
          initialValue: _category,
          onChanged: (v) => setState(() => _category = v!),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: _AppColors.textMid),
          style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
          decoration: _dec('Select Option'),
          items: [
            const DropdownMenuItem(
                value: '',
                child: Text('Select Option',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false)),
            ..._categories.map((c) => DropdownMenuItem(
              value: c['id'] ?? '',
              child: Text(c['name'] ?? '',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  softWrap: false),
            )),
          ],
        ),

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

  // ── Results List ───────────────────────────────────────────────────────────

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q  = _query.toLowerCase().trim();

    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
        .where((r) => r.pname.toLowerCase().contains(q))
        .toList();

    // ── TOTAL ROW values ──
    final double totSales  = _report?.totalSales  ?? 0;
    final double totPur    = _report?.totalPur    ?? 0;
    final double totMargin = _report?.totalMargin ?? 0;

    final columnWidths = const <int, TableColumnWidth>{
      0: FixedColumnWidth(38),  // SNO
      1: FixedColumnWidth(130), // NAME
      2: FixedColumnWidth(55),  // SALES QTY
      3: FixedColumnWidth(65),  // SALES PRICE
      4: FixedColumnWidth(72),  // SALES AMT
      5: FixedColumnWidth(72),  // PUR PRICE
      6: FixedColumnWidth(72),  // PUR AMT
      7: FixedColumnWidth(72),  // MARGIN
    };

    return Column(
      children: [
        // Back bar
        _backBar(),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() { _query = v; }),
              style: TextStyle(
                  fontSize: sw * 0.033, color: _AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Search product name...',
                hintStyle: TextStyle(
                    color: _AppColors.textLight, fontSize: sw * 0.030),
                prefixIcon: Icon(Icons.search_rounded,
                    size: sw * 0.042, color: _AppColors.textLight),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                    onTap: () => setState(() {
                      _searchCtrl.clear();
                      _query = '';
                    }),
                    child: Icon(Icons.close_rounded,
                        size: sw * 0.038,
                        color: _AppColors.textLight))
                    : null,
                border: InputBorder.none,
                contentPadding:
                const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),

        // Record count
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(children: [
            Text('${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                    fontSize: sw * 0.030,
                    color: _AppColors.textLight)),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Table Area
        Expanded(
          child: list.isEmpty
              ? Center(
            child: Text('No records found',
                style: TextStyle(
                    fontSize: sw * 0.034,
                    color: _AppColors.textLight)),
          )
              : Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _AppColors.border),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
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
                        // ── HEADER TABLE ──
                        Table(
                          columnWidths: columnWidths,
                          border: TableBorder(
                            horizontalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                            verticalInside: BorderSide(
                                color: _AppColors.border, width: 1),
                          ),
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(
                                  color: _AppColors.primary),
                              children: [
                                _buildHeaderCell('SNO'),
                                _buildHeaderCell('NAME'),
                                _buildHeaderCell('SALES\nQTY',
                                    alignRight: true),
                                _buildHeaderCell('SALES\nPRICE',
                                    alignRight: true),
                                _buildHeaderCell('SALES\nAMT',
                                    alignRight: true),
                                _buildHeaderCell('PURCHASE\nPRICE',
                                    alignRight: true),
                                _buildHeaderCell('PURCHASE\nAMT',
                                    alignRight: true),
                                _buildHeaderCell('MARGIN',
                                    alignRight: true),
                              ],
                            ),
                          ],
                        ),
                        // ── DATA & TOTAL TABLE ──
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            physics: const BouncingScrollPhysics(),
                            child: Table(
                              columnWidths: columnWidths,
                              border: TableBorder(
                                horizontalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                                verticalInside: BorderSide(
                                    color: _AppColors.border, width: 1),
                              ),
                              children: [
                                for (int i = 0; i < list.length; i++)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: i % 2 == 0
                                          ? Colors.white
                                          : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      _buildDataCell(
                                          list[i].sno.toString()),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 9, horizontal: 4),
                                        child: Text(
                                          list[i].pname,
                                          style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: _AppColors.textDark),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      _buildDataCell(
                                        list[i].qty.toStringAsFixed(
                                            list[i].qty % 1 == 0 ? 0 : 2),
                                        alignRight: true,
                                      ),
                                      _buildDataCell(
                                          _fmtAmt(list[i].sprice),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].sum),
                                          alignRight: true,
                                          color: _AppColors.primaryLight),
                                      _buildDataCell(
                                          _fmtAmt(list[i].pprice),
                                          alignRight: true),
                                      _buildDataCell(
                                          _fmtAmt(list[i].psum),
                                          alignRight: true,
                                          color: _AppColors.red),
                                      _buildDataCell(
                                        _fmtAmt(list[i].margin),
                                        alignRight: true,
                                        isBold: true,
                                        color: list[i].margin >= 0
                                            ? _AppColors.green
                                            : _AppColors.red,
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
        // ── BOTTOM SUMMARY OUTSIDE TABLE ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 4,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SALES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totSales), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.primaryLight)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PURCHASE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totPur), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _AppColors.red)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MARGIN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _AppColors.textLight)),
                  Text(_fmtAmt(totMargin), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: totMargin >= 0 ? _AppColors.green : _AppColors.red)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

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
          child: _showList ? _viewListBody() : _filterFormBody(),
        ),
      ),
    );
  }
}
