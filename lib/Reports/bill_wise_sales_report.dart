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
import '../Services/report_export_service.dart';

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
class _BillWiseSalesItem {
  final String invNo;
  final String date;
  final String name;
  final String itemName;
  final double price;
  final double qty;
  final double taxPer;
  final double cgst;
  final double sgst;
  final double totalTax;
  final double total;

  const _BillWiseSalesItem({
    required this.invNo,
    required this.date,
    required this.name,
    required this.itemName,
    required this.price,
    required this.qty,
    required this.taxPer,
    required this.cgst,
    required this.sgst,
    required this.totalTax,
    required this.total,
  });
}

class _BillWiseSalesReport {
  final int totalRows;
  final double totalCgst;
  final double totalSgst;
  final double totalTax;
  final double total;
  final String fromDate;
  final String toDate;
  final List<_BillWiseSalesItem> items;

  const _BillWiseSalesReport({
    required this.totalRows,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalTax,
    required this.total,
    required this.fromDate,
    required this.toDate,
    required this.items,
  });

  factory _BillWiseSalesReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    final itemsList = <_BillWiseSalesItem>[];
    
    for (final bill in list) {
      final invNo = bill['inv_no']?.toString().trim() ?? '';
      final date = bill['date']?.toString().trim() ?? '';
      final name = bill['name']?.toString().trim() ?? '';
      
      final billItems = bill['items'] as List? ?? [];
      
      if (billItems.isNotEmpty) {
        for (final item in billItems) {
          final p = double.tryParse(item['price']?.toString() ?? '') ?? 0.0;
          final q = double.tryParse(item['qty']?.toString() ?? '') ?? 0.0;
          final tx = double.tryParse(item['taxtotal']?.toString() ?? '') ?? 0.0;
          final apiTotal = double.tryParse(item['total']?.toString() ?? '') ?? 0.0;
          itemsList.add(_BillWiseSalesItem(
            invNo: invNo,
            date: date,
            name: name,
            itemName: item['pname']?.toString().trim() ?? '',
            price: p,
            qty: q,
            taxPer: double.tryParse(item['tax_per']?.toString() ?? '') ?? 0.0,
            cgst: double.tryParse(item['cgst']?.toString() ?? '') ?? 0.0,
            sgst: double.tryParse(item['sgst']?.toString() ?? '') ?? 0.0,
            totalTax: tx,
            total: apiTotal != 0.0 ? apiTotal : (p * q) + tx,
          ));
        }
      } else {
        final p = double.tryParse(bill['price']?.toString() ?? '') ?? 0.0;
        final q = double.tryParse(bill['qty']?.toString() ?? '') ?? 0.0;
        final tx = double.tryParse(bill['taxtotal']?.toString() ?? '') ?? 0.0;
        final apiTotal = double.tryParse(bill['total']?.toString() ?? '') ?? 0.0;
        itemsList.add(_BillWiseSalesItem(
          invNo: invNo,
          date: date,
          name: name,
          itemName: bill['pname']?.toString().trim() ?? '',
          price: p,
          qty: q,
          taxPer: double.tryParse(bill['tax_per']?.toString() ?? '') ?? 0.0,
          cgst: double.tryParse(bill['cgst']?.toString() ?? '') ?? 0.0,
          sgst: double.tryParse(bill['sgst']?.toString() ?? '') ?? 0.0,
          totalTax: tx,
          total: apiTotal != 0.0 ? apiTotal : (p * q) + tx,
        ));
      }
    }

    return _BillWiseSalesReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalCgst: double.tryParse(json['total_cgst']?.toString() ?? '') ?? 0.0,
      totalSgst: double.tryParse(json['total_sgst']?.toString() ?? '') ?? 0.0,
      totalTax: double.tryParse(json['total_tax']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      fromDate: json['from_date']?.toString().trim() ?? '',
      toDate: json['to_date']?.toString().trim() ?? '',
      items: itemsList,
    );
  }
}

class BillWiseSalesReportPage extends StatefulWidget {
  const BillWiseSalesReportPage({super.key});

  @override
  State<BillWiseSalesReportPage> createState() => _BillWiseSalesReportPageState();
}

class _BillWiseSalesReportPageState extends State<BillWiseSalesReportPage> {
  bool _showList = false;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  
  String _salesType = '';
  String _ssOption = 'Include SS';
  String _category = '';
  String _destination = 'EXCEL';
  final _productSearchCtrl = TextEditingController();
  String _selectedProductId = '';

  bool _isLoading = false;
  String? _errorMsg;

  List<Map<String, String>> _categories = [];
  bool _isLoadingCategories = false;

  List<Map<String, String>> _salesTypes = [];
  bool _isLoadingSalesTypes = false;

  _BillWiseSalesReport? _report;
  
  final _searchCtrl = TextEditingController();
  String _query       = '';
  int    _currentPage = 0;
  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchSalesTypes();
  }

  @override
  void dispose() {
    _productSearchCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _shareExcel() async {
    if (_report == null) return;
    await ReportExportService.shareExcel(
      context: context,
      title: 'Bill-wise Sales Report',
      fileName: 'bill_wise_sales_report',
      headers: ['INV NO', 'DATE', 'NAME', 'ITEM', 'PRICE', 'QTY', 'TAX %', 'CGST', 'SGST', 'TOTAL TAX', 'TOTAL'],
      rows: _report!.items.map((i) => [
        i.invNo, i.date, i.name, i.itemName.isEmpty ? '-' : i.itemName, i.price, i.qty, '${i.taxPer}%', i.cgst, i.sgst, i.totalTax, i.total
      ]).toList(),
      totalRow: ['', '', '', '', '', '', '', '', '', 'TOTAL', _report!.total],
    );
  }

  Future<void> _sharePdf() async {
    if (_report == null) return;
    await ReportExportService.sharePdf(
      context: context,
      title: 'Bill-wise Sales Report',
      fileName: 'bill_wise_sales_report',
      headers: ['INV NO', 'DATE', 'NAME', 'ITEM', 'PRICE', 'QTY', 'TAX %', 'CGST', 'SGST', 'TOTAL TAX', 'TOTAL'],
      rows: _report!.items.map((i) => [
        i.invNo, i.date, i.name, i.itemName.isEmpty ? '-' : i.itemName, _fmtAmt(i.price), i.qty.toStringAsFixed(2), '${i.taxPer}%', _fmtAmt(i.cgst), _fmtAmt(i.sgst), _fmtAmt(i.totalTax), _fmtAmt(i.total)
      ]).toList(),
      totalRow: ['', '', '', '', '', '', '', '', '', 'TOTAL', _fmtAmt(_report!.total)],
    );
  }

  String _generateBillWiseCsv() {
    final headers = ['INV NO', 'DATE', 'NAME', 'ITEM', 'PRICE', 'QTY', 'TAX', 'CGST', 'SGST', 'TOTAL TAX', 'TOTAL'];
    String csv = '${headers.join(',')}\n';
    if (_report != null) {
      for (final item in _report!.items) {
        csv += '"${item.invNo}","${item.date}","${item.name}","${item.itemName}",${item.price},${item.qty},"${item.taxPer}%",${item.cgst},${item.sgst},${item.totalTax},${item.total}\n';
      }
      csv += ',,,,,,,,,TOTAL,${_report!.total}\n';
    }
    return csv;
  }

  Future<void> _fetchSalesTypes() async {
    setState(() => _isLoadingSalesTypes = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '48',
        'cid': (cid == 0) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
      };

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final list = resJson['data'] as List? ?? [];
          setState(() {
            _salesTypes = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
            }).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching sales types: $e');
    } finally {
      if (mounted) setState(() => _isLoadingSalesTypes = false);
    }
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
        'cid': (cid == 0) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'form': 'sm_main_form_26',
        'select': 'id,name',
      };

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final list = resJson['data'] as List? ?? [];
          setState(() {
            _categories = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
            }).toList();
            if (_categories.isNotEmpty) {
              _category = ''; 
            }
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
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = <String, String>{
        'type'        : '84',
        'cid'         : (cid == 0) ? '' : cid.toString(),
        'device_id'   : deviceId.isEmpty ? '145' : deviceId,
        'lt'          : (lt == 0.0)      ? '145' : lt.toString(),
        'ln'          : (ln == 0.0)      ? '145' : ln.toString(),
        'report_type' : 'billwise sales',
        'sdate'       : _apiDate(_fromDate),
        'edate'       : _apiDate(_toDate),
        'pid'         : _selectedProductId,
        'ss'          : _ssOption == 'Include SS' ? '1' : '0',
        'sales_type'  : _salesType,
        'category'    : _category,
      };

      final res = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j['error'] == false) {
          setState(() {
            _report      = _BillWiseSalesReport.fromJson(j);
            _isLoading   = false;
            _showList    = true;
            _query       = '';
            _currentPage = 0;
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

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  String _fmtAmt(num? amt) {
    if (amt == null) return '0.00';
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_fmt(dt),
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark)),
              const Icon(Icons.calendar_today_outlined, size: 16, color: _AppColors.textMid),
            ],
          ),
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
        decoration: _dec(''),
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _hCell(String t, {required double width, bool right = false}) => SizedBox(
        width: width,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
      );

  Widget _dCell(String t,
          {required double width, bool right = false, bool bold = false, Color? color}) =>
      SizedBox(
        width: width,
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

  Widget _filterFormBody() => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('From Date'),
            _dateTile(_fromDate, false),

            _lbl('To Date'),
            _dateTile(_toDate, true),

            // Sales Type
            _lbl('Sales Type'),
            DropdownButtonFormField<String>(
              value: _salesType.isEmpty ? null : _salesType,
              onChanged: (v) => setState(() => _salesType = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select One option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._salesTypes.map((s) => DropdownMenuItem(
                      value: s['id'] ?? '',
                      child: Text(s['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            // Include/Exclude SS Option
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _AppColors.border),
              ),
              child: Row(
                children: [
                  Radio<String>(
                    value: 'Include SS',
                    groupValue: _ssOption,
                    onChanged: (v) => setState(() => _ssOption = v!),
                    activeColor: _AppColors.primaryLight,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const Text(
                    'Include SS',
                    style: TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
                  ),
                  const SizedBox(width: 16),
                  Radio<String>(
                    value: 'Exclude SS',
                    groupValue: _ssOption,
                    onChanged: (v) => setState(() => _ssOption = v!),
                    activeColor: _AppColors.primaryLight,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const Text(
                    'Exclude SS',
                    style: TextStyle(
                        fontSize: 13.5, color: _AppColors.textDark),
                  ),
                ],
              ),
            ),

            // Product Input
            _lbl('Product'),
            _InlineProductSearch(
              controller: _productSearchCtrl,
              onSelected: (name, id) {
                _productSearchCtrl.text = name;
                _selectedProductId = id;
              },
            ),

            // Category
            _lbl('Category'),
            DropdownButtonFormField<String>(
              value: _category.isEmpty ? null : _category,
              onChanged: (v) => setState(() => _category = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._categories.map((c) => DropdownMenuItem(
                      value: c['id'] ?? '',
                      child: Text(c['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

            // Destination
            _lbl('Destination'),
            _dd(_destination, [
              'EXCEL',
              'PDF',
              'SCREEN',
            ], (v) => setState(() => _destination = v!)),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(
                      color: _AppColors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _fetchReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AppColors.primaryLight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'DISPLAY',
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5),
                        ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final list = _report?.items ?? [];

    final q = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? list
        : list
            .where((r) =>
                r.invNo.toLowerCase().contains(q) ||
                r.name.toLowerCase().contains(q) ||
                r.itemName.toLowerCase().contains(q))
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= filtered.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < filtered.length
        ? (startIndex + _pageSize)
        : filtered.length;
    final pageList = filtered.isEmpty
        ? <_BillWiseSalesItem>[]
        : filtered;

    final totalRows = filtered.length;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
                onPressed: () => setState(() => _showList = false),
              ),
              const Expanded(
                child: Text('Sales Summary',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _AppColors.textDark)),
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
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  textAlignVertical: TextAlignVertical.center,
                  controller: _searchCtrl,
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                  decoration: const InputDecoration(
                    hintText: 'Search invoice / name...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, size: 18, color: _AppColors.textLight),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() {
                    _query       = v;
                    _currentPage = 0;
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Text('$totalRows records',
                  style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        Expanded(
          child: pageList.isEmpty
              ? const Center(
                  child: Text('No records found',
                      style: TextStyle(
                          color: _AppColors.textMid,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)))
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: sw * 1.25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          color: _AppColors.primary,
                          child: Row(
                            children: [
                              _hCell('INV NO',   width: 100),
                              _hCell('DATE',     width: 100),
                              _hCell('NAME',     width: 160),
                              _hCell('ITEM',     width: 160),
                              _hCell('PRICE',    width: 90,  right: true),
                              _hCell('QTY',      width: 60,  right: true),
                              _hCell('TAX %',    width: 60,  right: true),
                              _hCell('CGST',     width: 90,  right: true),
                              _hCell('SGST',     width: 90,  right: true),
                              _hCell('TOTAL TAX',width: 90,  right: true),
                              _hCell('TOTAL',    width: 100, right: true),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Column(
                              children: List.generate(pageList.length, (i) {
                                final isEven = i % 2 == 0;
                                final item = pageList[i];
                                return Container(
                                  color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                                  child: Row(
                                    children: [
                                      _dCell(item.invNo,   width: 100),
                                      _dCell(item.date,    width: 100),
                                      _dCell(item.name,    width: 160),
                                      _dCell(item.itemName.isEmpty ? '-' : item.itemName, width: 160),
                                      _dCell(item.price == 0 ? '-' : _fmtAmt(item.price),           width: 90,  right: true),
                                      _dCell(item.qty == 0 ? '-' : item.qty.toStringAsFixed(2),      width: 60,  right: true),
                                      _dCell(item.taxPer == 0 ? '-' : '${item.taxPer}%',             width: 60,  right: true),
                                      _dCell(item.cgst == 0 ? '-' : _fmtAmt(item.cgst),             width: 90,  right: true),
                                      _dCell(item.sgst == 0 ? '-' : _fmtAmt(item.sgst),             width: 90,  right: true),
                                      _dCell(item.totalTax == 0 ? '-' : _fmtAmt(item.totalTax),     width: 90,  right: true),
                                      _dCell(_fmtAmt(item.total), width: 100, right: true, bold: true, color: _AppColors.green),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),

        // Pagination
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Showing ${startIndex + 1} – $endIndex of ${filtered.length}',
                    style: const TextStyle(
                        fontSize: 11.5,
                        color: _AppColors.textMid,
                        fontWeight: FontWeight.w500)),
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
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: _AppColors.textDark)),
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
          
        // Total row
        if (filtered.isNotEmpty)
          Padding(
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
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('TOTAL :  ',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _AppColors.textMid)),
                    Text('\u20B9${_fmtAmt(_report?.total ?? 0)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _AppColors.green)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }



  Widget _buildHeaderCell(String text, {bool alignRight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildDataCell(String text, {bool alignRight = false, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          color: _AppColors.textDark,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: Column(
        children: [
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
              child: _showList ? _viewListBody() : _filterFormBody(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Inline Product Search Widget ──────────────────────────────────────────────
class _InlineProductSearch extends StatefulWidget {
  final TextEditingController controller;
  final void Function(String name, String id) onSelected;

  const _InlineProductSearch({
    required this.controller,
    required this.onSelected,
  });

  @override
  State<_InlineProductSearch> createState() => _InlineProductSearchState();
}

class _InlineProductSearchState extends State<_InlineProductSearch> {
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  bool _showDropdown = false;
  bool _isLoading = false;
  List<Map<String, String>> _results = [];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _search(widget.controller.text);
        setState(() => _showDropdown = true);
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _showDropdown = false);
        });
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      if (mounted) {
        setState(() {
          _results = [];
          _isLoading = false;
        });
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: {
          'type': '57',
          'cid': cid.toString(),
          'lt': lt.toString(),
          'ln': ln.toString(),
          'device_id': deviceId,
          'search': q,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final data = resJson['data'] as List? ?? [];
          final temp = <Map<String, String>>[];
          for (final item in data) {
            final id = item['id']?.toString() ?? '';
            final name = item['name']?.toString() ?? '';
            if (id.isNotEmpty && name.isNotEmpty) {
              temp.add({'id': id, 'name': name});
            }
          }
          if (mounted) {
            setState(() {
              _results = temp;
              _isLoading = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Product search error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _focusNode.hasFocus ? _AppColors.primaryLight : _AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.search_rounded, size: 18, color: _AppColors.textMid),
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                  decoration: const InputDecoration(
                    hintText: 'Product',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: 13.5),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (val) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () => _search(val));
                  },
                ),
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _AppColors.primaryLight),
                  ),
                ),
            ],
          ),
        ),
        if (_showDropdown && _results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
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
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final item = _results[i];
                return ListTile(
                  title: Text(item['name'] ?? '', style: const TextStyle(fontSize: 13.5)),
                  onTap: () {
                    widget.onSelected(item['name'] ?? '', item['id'] ?? '');
                    setState(() {
                      _showDropdown = false;
                      _focusNode.unfocus();
                    });
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}
