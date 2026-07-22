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

// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ 
//  LEDGER STATEMENT PAGE
// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ 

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

// ── Ledger Model ────────────────────────────────────────────────────────────
class _LedgerModel {
  final String id;
  final String name;

  const _LedgerModel({
    required this.id,
    required this.name,
  });

  factory _LedgerModel.fromJson(Map<String, dynamic> json) => _LedgerModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
      );
}

// ── Statement Item Model ──────────────────────────────────────────────────────
class _StatementItem {
  final int sno;
  final String date;
  final String ref;
  final String transType;
  final String particulars;
  final double debit;
  final double credit;
  final double balance;

  const _StatementItem({
    required this.sno,
    required this.date,
    required this.ref,
    required this.transType,
    required this.particulars,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  factory _StatementItem.fromJson(Map<String, dynamic> json) {
    final rawDebit = json['debit'];
    final rawCredit = json['credit'];

    double debitVal = 0;
    if (rawDebit is num) {
      debitVal = rawDebit.toDouble();
    } else if (rawDebit is String && rawDebit.isNotEmpty) {
      debitVal = double.tryParse(rawDebit) ?? 0;
    }

    double creditVal = 0;
    if (rawCredit is num) {
      creditVal = rawCredit.toDouble();
    } else if (rawCredit is String && rawCredit.isNotEmpty) {
      creditVal = double.tryParse(rawCredit) ?? 0;
    }

    return _StatementItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      ref: json['ref']?.toString() ?? json['ref_no']?.toString() ?? '',
      transType: json['trans_type']?.toString() ?? json['type']?.toString() ?? '',
      particulars: json['particulars']?.toString() ?? '',
      debit: debitVal,
      credit: creditVal,
      balance: double.tryParse(json['balance']?.toString() ?? '') ?? 0,
    );
  }
}

// ── Ledger Statement Report Model ─────────────────────────────────────────────
class _LedgerStatementReport {
  final double openingBalance;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final List<_StatementItem> data;

  const _LedgerStatementReport({
    required this.openingBalance,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    required this.data,
  });

  factory _LedgerStatementReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _LedgerStatementReport(
      openingBalance: double.tryParse(json['opening_balance']?.toString() ?? '') ?? 0,
      totalDebit: double.tryParse(json['total_debit']?.toString() ?? '') ?? 0,
      totalCredit: double.tryParse(json['total_credit']?.toString() ?? '') ?? 0,
      closingBalance: double.tryParse(json['closing_balance']?.toString() ?? '') ?? 0,
      data: list.map((e) => _StatementItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class LedgerStatementPage extends StatefulWidget {
  const LedgerStatementPage({super.key});

  @override
  State<LedgerStatementPage> createState() => _LedgerStatementPageState();
}

class _LedgerStatementPageState extends State<LedgerStatementPage> {
  // false = ADD NEW (filter form), true = VIEW LIST
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'SCREEN';
  final _ledgerCtrl = TextEditingController();

  // Ledger autocomplete list
  List<_LedgerModel> _allLedgers = [];
  List<_LedgerModel> _filteredLedgers = [];
  bool _loadingLedgers = false;
  String? _ledgerError;

  _LedgerModel? _selectedLedger;

  // Statement Report state
  _LedgerStatementReport? _report;
  String? _reportError;

  // View list search & pagination
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _isLoading = false;
  int _currentPage = 0;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _fetchLedgers();
  }

  Future<void> _fetchLedgers() async {
    setState(() {
      _loadingLedgers = true;
      _ledgerError = null;
    });
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '145';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';
      final uid = session['uid']?.toString() ?? '2';

      final body = {
        'type': '77',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'form': 'sm_main_form_51',
        'select': 'id,name',
      };

      debugPrint('[Ledger Statement] Fetch Ledgers body: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List dataList = resJson['data'] ?? [];
          final List<_LedgerModel> ledgers = [];
          for (var item in dataList) {
            final ledger = _LedgerModel.fromJson(item);
            if (ledger.id.isNotEmpty && ledger.name.isNotEmpty) {
              ledgers.add(ledger);
            }
          }
          setState(() {
            _allLedgers = ledgers;
            _loadingLedgers = false;
          });
          return;
        }
      }
      setState(() {
        _ledgerError = 'Failed to load ledgers';
        _loadingLedgers = false;
      });
    } catch (e) {
      setState(() {
        _ledgerError = 'Error: $e';
        _loadingLedgers = false;
      });
    }
  }

  void _onSearchChanged(String val) {
    final q = val.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => _filteredLedgers = []);
      return;
    }
    setState(() {
      _filteredLedgers = _allLedgers
          .where((l) => l.name.toLowerCase().contains(q))
          .toList();
    });
  }

  Future<void> _fetchStatementReport() async {
    if (_selectedLedger == null) return;
    setState(() {
      _isLoading = true;
      _reportError = null;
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
        'page': '1',
        'limit': '1000',
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'ledger statement',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'led_id': _selectedLedger!.id,
      };

      debugPrint('[Ledger Statement] Fetch report payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Ledger Statement] Fetch report response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _LedgerStatementReport.fromJson(json);
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _reportError = json['message']?.toString() ?? 'API returned error';
          });
        }
      } else {
        setState(() {
          _reportError = 'Server error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _reportError = 'Connection error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _ledgerCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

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
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isTo ? _toDate = picked : _fromDate = picked);
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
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
            .map((e) => DropdownMenuItem(
                value: e,
                child: Text(e,
                    overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _fmt(dt),
                style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              ),
              const Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: _AppColors.textMid,
              ),
            ],
          ),
        ),
      );

  // ── ADD NEW Body ───────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('From Date'),
            _dateTile(_fromDate, false),

            _lbl('To Date'),
            _dateTile(_toDate, true),

            // Ledger Name
            _lbl('Ledger Name'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ledgerCtrl,
                    style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    decoration: _dec('Search ledger name...'),
                    onChanged: _onSearchChanged,
                  ),
                ),
                if (_loadingLedgers)
                  const Padding(
                    padding: EdgeInsets.only(left: 12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _AppColors.primaryLight,
                      ),
                    ),
                  ),
              ],
            ),

            if (_ledgerError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _ledgerError!,
                        style: const TextStyle(color: _AppColors.red, fontSize: 12),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      onPressed: _fetchLedgers,
                    ),
                  ],
                ),
              ),

            if (_filteredLedgers.isNotEmpty)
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
                  itemCount: _filteredLedgers.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: _AppColors.border),
                  itemBuilder: (context, index) {
                    final l = _filteredLedgers[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        l.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _AppColors.textDark,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedLedger = l;
                          _ledgerCtrl.text = l.name;
                          _filteredLedgers = [];
                        });
                      },
                    );
                  },
                ),
              ),

            if (_reportError != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _reportError!,
                  style: const TextStyle(
                    color: _AppColors.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            // Destination
            _lbl('Destination'),
            _dd(_destination, [
              'SCREEN',
              'EXCEL',
              'PDF',
            ], (v) => setState(() => _destination = v!)),

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading || _selectedLedger == null
                    ? null
                    : _fetchStatementReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _AppColors.border,
                  disabledForegroundColor: _AppColors.textLight,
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

  // ── VIEW LIST Helpers ──────────────────────────────────────────────────────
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _buildTotalRow() {
    final double closing = _report?.closingBalance ?? 0.0;
    return Padding(
      padding: const EdgeInsets.only(right: 14, bottom: 14, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                  'TOTAL CLOSING :  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.textMid,
                  ),
                ),
                Text(
                  _fmtAmt(closing),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: closing >= 0 ? _AppColors.green : _AppColors.red,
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
            'Showing '
            '${totalItems == 0 ? 0 : _currentPage * _pageSize + 1}'
            ' - '
            '${(_currentPage * _pageSize + _pageSize) < totalItems ? (_currentPage * _pageSize + _pageSize) : totalItems}'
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

  // ── Back Bar ───────────────────────────────────────────────────────────────
  Future<void> _shareExcel() async {
    final list = _report?.data ?? [];
    
    final rows = <List<dynamic>>[
      ['', '', '', 'Opening Balance', '', '', _report?.openingBalance ?? 0.0],
    ];
    
    for (var item in list) {
      rows.add([
        item.date,
        item.ref,
        item.transType,
        item.particulars,
        item.debit,
        item.credit,
        item.balance,
      ]);
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'Ledger Statement',
      fileName: 'ledger_statement_report',
      headers: ['Date', 'Ref', 'Type', 'Particulars', 'Debit', 'Credit', 'Balance'],
      rows: rows,
      totalRow: [
        '', '', '', 'TOTAL',
        _report?.totalDebit ?? 0.0,
        _report?.totalCredit ?? 0.0,
        _report?.closingBalance ?? 0.0,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.data ?? [];
    
    final rows = <List<String>>[
      ['', '', '', 'Opening Balance', '', '', 'Rs. ${(_report?.openingBalance ?? 0.0).toStringAsFixed(2)}'],
    ];
    
    for (var item in list) {
      rows.add([
        item.date,
        item.ref,
        item.transType,
        item.particulars,
        item.debit == 0 ? '' : 'Rs. ${item.debit.toStringAsFixed(2)}',
        item.credit == 0 ? '' : 'Rs. ${item.credit.toStringAsFixed(2)}',
        'Rs. ${item.balance.toStringAsFixed(2)}',
      ]);
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'Ledger Statement',
      fileName: 'ledger_statement_report',
      headers: ['Date', 'Ref', 'Type', 'Particulars', 'Debit', 'Credit', 'Balance'],
      rows: rows,
      totalRow: [
        '', '', '', 'TOTAL',
        'Rs. ${(_report?.totalDebit ?? 0.0).toStringAsFixed(2)}',
        'Rs. ${(_report?.totalCredit ?? 0.0).toStringAsFixed(2)}',
        'Rs. ${(_report?.closingBalance ?? 0.0).toStringAsFixed(2)}',
      ],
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
              onPressed: () => setState(() => _showList = false),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Ledger Statement',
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

  // ── VIEW LIST Body ─────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double amt, Color color) {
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
            _fmtAmt(amt),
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
                  r.particulars.toLowerCase().contains(q) ||
                  r.transType.toLowerCase().contains(q) ||
                  r.ref.toLowerCase().contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex =
        (startIndex + _pageSize) < list.length ? (startIndex + _pageSize) : list.length;
    final pageList = list.isEmpty ? <_StatementItem>[] : list;

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // ── Back button bar ──
          _backBar(),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          // ── Search bar ──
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
                  hintText: 'Search particulars, type, ref...',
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
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: sw * 0.030,
                    color: _AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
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
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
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
                              defaultColumnWidth: const FixedColumnWidth(110),
                              columnWidths: const {
                                0: FixedColumnWidth(55),  // SNO
                                1: FixedColumnWidth(90),  // DATE
                                2: FixedColumnWidth(90),  // REF
                                3: FixedColumnWidth(90),  // TYPE
                                4: FixedColumnWidth(140), // PARTICULARS
                                5: FixedColumnWidth(100), // DEBIT
                                6: FixedColumnWidth(100), // CREDIT
                                7: FixedColumnWidth(110), // BALANCE
                              },
                              border: const TableBorder(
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
                                // ── Header ──
                                TableRow(
                                  decoration: const BoxDecoration(
                                    color: _AppColors.primary,
                                  ),
                                  children: [
                                    _buildHeaderCell('SNO'),
                                    _buildHeaderCell('DATE'),
                                    _buildHeaderCell('REF'),
                                    _buildHeaderCell('TYPE'),
                                    _buildHeaderCell('PARTICULARS'),
                                    _buildHeaderCell(
                                      'DEBIT',
                                      alignRight: true,
                                    ),
                                    _buildHeaderCell(
                                      'CREDIT',
                                      alignRight: true,
                                    ),
                                    _buildHeaderCell(
                                      'BALANCE',
                                      alignRight: true,
                                    ),
                                  ],
                                ),
                                // ── Data Rows ──
                                for (int i = 0; i < pageList.length; i++)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                    ),
                                    children: [
                                      _buildDataCell(pageList[i].sno.toString()),
                                      _buildDataCell(pageList[i].date),
                                      _buildDataCell(pageList[i].ref),
                                      _buildDataCell(pageList[i].transType),
                                      _buildDataCell(
                                        pageList[i].particulars,
                                        isBold: true,
                                      ),
                                      _buildDataCell(
                                        pageList[i].debit == 0
                                            ? ''
                                            : _fmtAmt(pageList[i].debit),
                                        alignRight: true,
                                        color: _AppColors.red,
                                      ),
                                      _buildDataCell(
                                        pageList[i].credit == 0
                                            ? ''
                                            : _fmtAmt(pageList[i].credit),
                                        alignRight: true,
                                        color: _AppColors.green,
                                      ),
                                      _buildDataCell(
                                        _fmtAmt(pageList[i].balance),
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
                    ),
                    if (_report != null)
                      Container(
                        color: Colors.white,
                        padding: EdgeInsets.fromLTRB(sw * 0.040, sh * 0.016, sw * 0.040, sh * 0.016),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            summaryItem(
                              'OPENING',
                              _report!.openingBalance,
                              _AppColors.primaryLight,
                            ),
                            summaryItem('DEBIT', _report!.totalDebit, _AppColors.red),
                            summaryItem('CREDIT', _report!.totalCredit, _AppColors.green),
                            summaryItem(
                              'CLOSING',
                              _report!.closingBalance,
                              _AppColors.primary,
                            ),
                          ],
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
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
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
