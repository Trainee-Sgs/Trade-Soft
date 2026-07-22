import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/shared_preference.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  BILL WISE RECEIPT REPORT PAGE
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
class _PayTypeModel {
  final String id;
  final String value;
  final String label;
  const _PayTypeModel({required this.id, required this.value, required this.label});
  factory _PayTypeModel.fromJson(Map<String, dynamic> j) => _PayTypeModel(
        id: j['id']?.toString() ?? '',
        value: j['value']?.toString() ?? '',
        label: j['label']?.toString() ?? '',
      );
}

class _AccountModel {
  final String id;
  final String name;
  const _AccountModel({required this.id, required this.name});
  factory _AccountModel.fromJson(Map<String, dynamic> j) => _AccountModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
      );
}

class _NameModel {
  final String id;
  final String name;
  const _NameModel({required this.id, required this.name});
  factory _NameModel.fromJson(Map<String, dynamic> j) => _NameModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
      );
}

class _ReceiptItem {
  final int    sno;
  final String date;
  final String billNo;
  final String name;
  final String payType;
  final String payAccount;
  final String remarks;
  final double total;

  const _ReceiptItem({
    required this.sno,
    required this.date,
    required this.billNo,
    required this.name,
    required this.payType,
    required this.payAccount,
    required this.remarks,
    required this.total,
  });

  factory _ReceiptItem.fromJson(Map<String, dynamic> j) => _ReceiptItem(
        sno:        int.tryParse(j['sno']?.toString() ?? '') ?? 0,
        date:       j['date']?.toString() ?? '',
        billNo:     j['bill_no']?.toString() ?? j['billno']?.toString() ?? '',
        name:       j['name']?.toString() ?? '',
        payType:    j['pay_type']?.toString() ?? j['paytype']?.toString() ?? '',
        payAccount: j['pay_acc']?.toString() ?? j['pay_account']?.toString() ?? j['payaccount']?.toString() ?? '',
        remarks:    j['remark']?.toString() ?? j['remarks']?.toString() ?? '',
        total:      double.tryParse(j['total']?.toString() ?? '') ?? 0.0,
      );
}

class _ReceiptReport {
  final double             total;
  final List<_ReceiptItem> items;
  const _ReceiptReport({required this.total, required this.items});
  factory _ReceiptReport.fromJson(Map<String, dynamic> j) {
    final list = j['data'] as List? ?? [];
    return _ReceiptReport(
      total: double.tryParse(j['total']?.toString() ?? '') ?? 0.0,
      items: list.map((e) => _ReceiptItem.fromJson(e)).toList(),
    );
  }
}

// ── Column widths & headers ───────────────────────────────────────────────────
const List<double> _kColWidths = [50, 100, 90, 180, 110, 130, 160, 110];
const List<String> _kHeaders   = ['SNO', 'DATE', 'BILL NO', 'NAME', 'PAY TYPE', 'PAY ACCOUNT', 'REMARKS', 'TOTAL'];

// ══════════════════════════════════════════════════════════════════════════════
class BillWiseReceiptReportPage extends StatefulWidget {
  const BillWiseReceiptReportPage({super.key});
  @override
  State<BillWiseReceiptReportPage> createState() => _BillWiseReceiptReportPageState();
}

class _BillWiseReceiptReportPageState extends State<BillWiseReceiptReportPage> {
  bool _showList  = false;
  bool _isLoading = false;
  String? _errorMsg;

  List<_PayTypeModel> _payTypes = [];
  _PayTypeModel?      _selectedPayType;

  List<_AccountModel> _accounts = [];
  _AccountModel?      _selectedAccount;

  List<_NameModel>    _names = [];
  _NameModel?         _selectedName;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate   = DateTime.now();

  _ReceiptReport? _report;

  final _searchCtrl = TextEditingController();
  String _query       = '';
  int    _currentPage = 0;
  static const int _pageSize = 15;

  double get _tableWidth => _kColWidths.reduce((a, b) => a + b);

  @override
  void initState() {
    super.initState();
    _fetchPayTypes();
    _fetchAccounts();
    _fetchNames();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Session helper ─────────────────────────────────────────────────────────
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

  // ── API fetches ─────────────────────────────────────────────────────────────
  Future<void> _fetchPayTypes() async {
    try {
      final s = await _session();
      final res = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'type': '71', ...s, 'list_id': '22'},
      );
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false || j['error'] == 'false') {
          final list = j['dropdown'] as List? ?? [];
          if (mounted) setState(() => _payTypes = list.map((e) => _PayTypeModel.fromJson(e as Map<String, dynamic>)).toList());
        }
      }
    } catch (e) { debugPrint('payTypes: $e'); }
  }

  Future<void> _fetchAccounts() async {
    try {
      final s = await _session();
      final res = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'type': '59', ...s},
      );
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false || j['error'] == 'false') {
          final list = j['data'] as List? ?? [];
          if (mounted) setState(() => _accounts = list.map((e) => _AccountModel.fromJson(e as Map<String, dynamic>)).toList());
        }
      }
    } catch (e) { debugPrint('accounts: $e'); }
  }

  Future<void> _fetchNames() async {
    try {
      final s = await _session();
      final res = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'type': '48', ...s},
      );
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false || j['error'] == 'false') {
          final list = j['data'] as List? ?? [];
          if (mounted) setState(() => _names = list.map((e) => _NameModel.fromJson(e as Map<String, dynamic>)).toList());
        }
      }
    } catch (e) { debugPrint('names: $e'); }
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
        'report_type': 'billwise receipt',
        'sdate':       _apiDate(_fromDate),
        'edate':       _apiDate(_toDate),
      };
      if (_selectedName     != null) body['name']     = _selectedName!.id;
      if (_selectedPayType  != null) body['pay_type'] = _selectedPayType!.value;
      if (_selectedAccount  != null) body['pay_acc']  = _selectedAccount!.id;

      final res = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final parsed = jsonDecode(res.body);
        if (parsed['error'] == false) {
          setState(() {
            _report      = _ReceiptReport.fromJson(parsed);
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
  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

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

  // ── Date picker ─────────────────────────────────────────────────────────────
  Future<void> _pickDate(bool isTo) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isTo ? _toDate : _fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() { if (isTo) _toDate = picked; else _fromDate = picked; });
  }

  // ── Picker dialogs ──────────────────────────────────────────────────────────
  void _showNameDialog() => _pickerDialog<_NameModel>(
        title: 'Select Name',
        items: _names,
        label: (e) => e.name,
        onSelect: (e) => setState(() => _selectedName = e),
        onClear: () => setState(() => _selectedName = null),
      );
  void _showPayTypeDialog() => _pickerDialog<_PayTypeModel>(
        title: 'Select Pay Type',
        items: _payTypes,
        label: (e) => e.label,
        onSelect: (e) => setState(() => _selectedPayType = e),
        onClear: () => setState(() => _selectedPayType = null),
      );
  void _showAccountDialog() => _pickerDialog<_AccountModel>(
        title: 'Select Pay Account',
        items: _accounts,
        label: (e) => e.name,
        onSelect: (e) => setState(() => _selectedAccount = e),
        onClear: () => setState(() => _selectedAccount = null),
      );

  void _pickerDialog<T>({
    required String title,
    required List<T> items,
    required String Function(T) label,
    required void Function(T) onSelect,
    required void Function() onClear,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        String q = '';
        return StatefulBuilder(builder: (ctx, setS) {
          final filtered = items.where((e) => label(e).toLowerCase().contains(q.toLowerCase())).toList();
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SizedBox(width: 320, height: 400, child: Column(children: [
              Padding(padding: const EdgeInsets.all(16), child:
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setS(() => q = v),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    prefixIcon: const Icon(Icons.search_rounded, size: 16, color: _AppColors.textLight),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Expanded(child: ListView(children: [
                ListTile(dense: true,
                  title: const Text('All', style: TextStyle(fontSize: 13)),
                  onTap: () { onClear(); Navigator.pop(ctx); },
                ),
                ...filtered.map((e) => ListTile(dense: true,
                  title: Text(label(e), style: const TextStyle(fontSize: 13)),
                  onTap: () { onSelect(e); Navigator.pop(ctx); },
                )),
              ])),
            ])),
          );
        });
      },
    );
  }

  Future<void> _shareCsv() async {
    if (_report == null) return;
    try {
      String csv = '${_kHeaders.join(',')}\n';
      for (final item in _report!.items) {
        csv += '"${item.sno}","${item.date}","${item.billNo}","${item.name}","${item.payType}","${item.payAccount}","${item.remarks}",${item.total}\n';
      }
      csv += ',,,,,,TOTAL,${_report!.total}\n';
      final dir  = await getTemporaryDirectory();
      final file = File('${dir.path}/bill_wise_receipt_report.csv');
      await file.writeAsString(csv, encoding: utf8);
      await Share.shareXFiles([XFile(file.path, mimeType: 'text/csv')], subject: 'Bill Wise Receipt Report');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV error: $e')));
    }
  }

  void _showShareDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4, decoration: BoxDecoration(color: _AppColors.border, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text('Share Report', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.table_chart_outlined, color: _AppColors.green),
          title: const Text('Share as Excel (CSV)'),
          onTap: () { Navigator.pop(context); _shareCsv(); },
        ),
        const SizedBox(height: 8),
      ])),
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

  Widget _dateTile(DateTime dt, bool isTo) => GestureDetector(
        onTap: () => _pickDate(isTo),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _AppColors.border)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(_fmt(dt), style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark)),
            const Icon(Icons.calendar_today_outlined, size: 16, color: _AppColors.textMid),
          ]),
        ),
      );

  Widget _pickerField(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _AppColors.border)),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark))),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
        ]),
      );

  Widget _filterFormBody() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('From Date'),
          _dateTile(_fromDate, false),
          _lbl('To Date'),
          _dateTile(_toDate, true),
          _lbl('Name'),
          GestureDetector(onTap: _showNameDialog, child: _pickerField(_selectedName?.name ?? 'Select Name')),
          _lbl('Pay Type'),
          GestureDetector(onTap: _showPayTypeDialog, child: _pickerField(_selectedPayType?.label ?? 'Select One option')),
          _lbl('Pay Account'),
          GestureDetector(onTap: _showAccountDialog, child: _pickerField(_selectedAccount?.name ?? 'Select Option')),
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
    final list     = _report?.items ?? [];
    final q        = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? list
        : list.where((r) =>
            r.billNo.toLowerCase().contains(q) ||
            r.name.toLowerCase().contains(q) ||
            r.payType.toLowerCase().contains(q)).toList();

    final startIdx = _currentPage * _pageSize;
    final endIdx   = (startIdx + _pageSize).clamp(0, filtered.length);
    final pageList = filtered.isEmpty ? <_ReceiptItem>[] : filtered;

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
            child: Text('Bill Wise Receipt Report',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 20, color: _AppColors.primaryLight),
            onPressed: _report != null ? _showShareDialog : null,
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
                hintText: 'Search bill no / name...',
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
              child: Text('TOTAL: \u20B9${_fmtAmt(_report?.total ?? 0)}',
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
                          _hCell(_kHeaders[i], _kColWidths[i], right: i == 7))),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: Column(children: List.generate(pageList.length, (i) {
                          final item = pageList[i];
                          return Container(
                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                            child: Row(children: [
                              _dCell(item.sno.toString(),                             _kColWidths[0]),
                              _dCell(item.date,                                       _kColWidths[1]),
                              _dCell(item.billNo.isEmpty    ? '-' : item.billNo,      _kColWidths[2]),
                              _dCell(item.name,                                       _kColWidths[3]),
                              _dCell(item.payType.isEmpty   ? '-' : item.payType,     _kColWidths[4]),
                              _dCell(item.payAccount.isEmpty? '-' : item.payAccount,  _kColWidths[5]),
                              _dCell(item.remarks.isEmpty   ? '-' : item.remarks,     _kColWidths[6]),
                              _dCell('\u20B9${_fmtAmt(item.total)}', _kColWidths[7], right: true, bold: true, color: _AppColors.green),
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
            Text('\u20B9${_fmtAmt(_report?.total ?? 0)}',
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
