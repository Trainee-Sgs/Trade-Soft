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
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  TRIAL BALANCE REPORT PAGE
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

class _TrialBalanceItem {
  final String section;
  final String part;
  final double debit;
  final double credit;
  final String debitRaw;
  final String creditRaw;

  const _TrialBalanceItem({
    required this.section,
    required this.part,
    required this.debit,
    required this.credit,
    required this.debitRaw,
    required this.creditRaw,
  });

  factory _TrialBalanceItem.fromJson(Map<String, dynamic> json) {
    final dRaw = json['debit']?.toString().trim() ?? '';
    final cRaw = json['credit']?.toString().trim() ?? '';
    return _TrialBalanceItem(
      section: json['section']?.toString().trim() ?? '',
      part: json['part']?.toString().trim() ?? '',
      debitRaw: dRaw,
      creditRaw: cRaw,
      debit: double.tryParse(dRaw) ?? 0.0,
      credit: double.tryParse(cRaw) ?? 0.0,
    );
  }
}

class _TrialBalanceReport {
  final double totalDebit;
  final double totalCredit;
  final int totalRows;
  final List<_TrialBalanceItem> items;

  const _TrialBalanceReport({
    required this.totalDebit,
    required this.totalCredit,
    required this.totalRows,
    required this.items,
  });

  factory _TrialBalanceReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _TrialBalanceReport(
      totalDebit: double.tryParse(json['total_debit']?.toString() ?? '') ?? 0.0,
      totalCredit: double.tryParse(json['total_credit']?.toString() ?? '') ?? 0.0,
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      items: list.map((e) => _TrialBalanceItem.fromJson(e)).toList(),
    );
  }
}

class TrialBalancePage extends StatefulWidget {
  const TrialBalancePage({super.key});

  @override
  State<TrialBalancePage> createState() => _TrialBalancePageState();
}

class _TrialBalancePageState extends State<TrialBalancePage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';

  _TrialBalanceReport? _report;

  // Search & Pagination
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  final List<double> _colWidths = [
    160, // SECTION
    200, // PART
    110, // DEBIT
    110  // CREDIT
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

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
        'report_type': 'trial balance',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
      };

      debugPrint('[Trial Balance] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[Trial Balance] Response: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _TrialBalanceReport.fromJson(parsed);
            _isLoading = false;
            _showList = true;
            _currentPage = 0;
            _query = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to load trial balance data';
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

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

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

  Future<void> _pickDate(bool isTo) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isTo ? _toDate : _fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _AppColors.primaryLight,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _AppColors.textDark,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isTo) {
          _toDate = picked;
        } else {
          _fromDate = picked;
        }
      });
    }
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

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('filterForm'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trial Balance',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _AppColors.textDark,
              ),
            ),
            const SizedBox(height: 14),

            _lbl('From Date'),
            InkWell(
              onTap: () => _pickDate(false),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(_fromDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('To Date'),
            InkWell(
              onTap: () => _pickDate(true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(_toDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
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

  Future<void> _shareExcel() async {
    final list = _report?.items ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.section,
        item.part,
        item.debit,
        item.credit,
      ]);
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'Trial Balance',
      fileName: 'trial_balance_report',
      headers: ['Section', 'Particulars', 'Debit', 'Credit'],
      rows: rows,
      totalRow: [
        '', 'TOTAL',
        _report?.totalDebit ?? 0.0,
        _report?.totalCredit ?? 0.0,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.section,
        item.part,
        item.debit == 0 ? '' : 'Rs. ${item.debit.toStringAsFixed(2)}',
        item.credit == 0 ? '' : 'Rs. ${item.credit.toStringAsFixed(2)}',
      ]);
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'Trial Balance',
      fileName: 'trial_balance_report',
      headers: ['Section', 'Particulars', 'Debit', 'Credit'],
      rows: rows,
      totalRow: [
        '', 'TOTAL',
        'Rs. ${(_report?.totalDebit ?? 0.0).toStringAsFixed(2)}',
        'Rs. ${(_report?.totalCredit ?? 0.0).toStringAsFixed(2)}',
      ],
    );
  }

  Widget _backBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
              onPressed: () => setState(() => _showList = false),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Trial Balance',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _AppColors.textDark,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share, color: _AppColors.primary, size: 20),
              onPressed: _shareExcel,
              tooltip: 'Share Excel',
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: _AppColors.primary, size: 20),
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
                r.section.toLowerCase().contains(q) ||
                r.part.toLowerCase().contains(q))
            .toList();

    double totalDebit = 0.0;
    double totalCredit = 0.0;
    for (final item in filtered) {
      totalDebit += item.debit;
      totalCredit += item.credit;
    }

    final double displayTotalDebit = q.isEmpty ? (_report?.totalDebit ?? 0.0) : totalDebit;
    final double displayTotalCredit = q.isEmpty ? (_report?.totalCredit ?? 0.0) : totalCredit;

    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_TrialBalanceItem>[] : filtered;

    return Column(
      children: [
        _backBar(),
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
                    hintText: 'Search section or part...',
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
              summaryItem('TOTAL DEBIT', displayTotalDebit, _AppColors.primaryLight),
              summaryItem('TOTAL CREDIT', displayTotalCredit, _AppColors.green),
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
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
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
                              Container(
                                color: _AppColors.primary,
                                child: Row(
                                  children: [
                                    _buildHeaderCell('SECTION', _colWidths[0]),
                                    _buildHeaderCell('PART', _colWidths[1]),
                                    _buildHeaderCell('DEBIT', _colWidths[2], alignRight: true),
                                    _buildHeaderCell('CREDIT', _colWidths[3], alignRight: true),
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
                                            _buildDataCell(item.section, _colWidths[0]),
                                            _buildDataCell(item.part, _colWidths[1], isBold: true),
                                            _buildDataCell(item.debitRaw == '-' ? '-' : _fmtAmt(item.debit), _colWidths[2], alignRight: true, color: item.debit > 0 ? _AppColors.primaryLight : null),
                                            _buildDataCell(item.creditRaw == '-' ? '-' : _fmtAmt(item.credit), _colWidths[3], alignRight: true, color: item.credit > 0 ? _AppColors.green : null),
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
                                    _buildDataCell(_fmtAmt(displayTotalDebit), _colWidths[2], alignRight: true, color: _AppColors.primaryLight, isBold: true),
                                    _buildDataCell(_fmtAmt(displayTotalCredit), _colWidths[3], alignRight: true, color: _AppColors.green, isBold: true),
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
                Text('Showing ${startIndex + 1} – $endIndex of ${filtered.length}',
                    style: const TextStyle(fontSize: 11.5, color: _AppColors.textMid, fontWeight: FontWeight.w500)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}
