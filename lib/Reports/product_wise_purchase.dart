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

class _AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
}

class _ProductWisePurchaseRecord {
  final int sno;
  final String name;
  final double quantity;
  final double amount;

  const _ProductWisePurchaseRecord({
    required this.sno,
    required this.name,
    required this.quantity,
    required this.amount,
  });

  factory _ProductWisePurchaseRecord.fromJson(Map<String, dynamic> json) =>
      _ProductWisePurchaseRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        name: json['name']?.toString() ?? json['product_name']?.toString() ?? json['pname']?.toString() ?? '',
        quantity: double.tryParse((json['quantity'] ?? json['qty'])?.toString() ?? '') ?? 0,
        amount: double.tryParse((json['amount'] ?? json['sum'] ?? json['total_amount'] ?? json['net_amount'] ?? json['total'] ?? json['amt'])?.toString() ?? '') ?? 0,
      );
}

class _ProductWisePurchaseReport {
  final List<_ProductWisePurchaseRecord> data;
  final double totalQuantity;
  final double totalAmount;

  const _ProductWisePurchaseReport({
    required this.data,
    required this.totalQuantity,
    required this.totalAmount,
  });

  factory _ProductWisePurchaseReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _ProductWisePurchaseReport(
      data: list.map((e) => _ProductWisePurchaseRecord.fromJson(e)).toList(),
      totalQuantity: double.tryParse((json['total_quantity'] ?? json['total_qty'])?.toString() ?? '') ?? 0,
      totalAmount: double.tryParse((json['total_amount'] ?? json['total_sum'])?.toString() ?? '') ?? 0,
    );
  }
}

class ProductWisePurchasePage extends StatefulWidget {
  const ProductWisePurchasePage({super.key});

  @override
  State<ProductWisePurchasePage> createState() => _ProductWisePurchasePageState();
}

class _ProductWisePurchasePageState extends State<ProductWisePurchasePage> {
  bool _showList = false;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _salesType = '';
  String _category = '';
  String _destination = 'EXCEL';
  bool _isLoading = false;

  List<Map<String, String>> _categories = [];
  bool _isLoadingCategories = false;

  List<Map<String, String>> _salesTypes = [];
  bool _isLoadingSalesTypes = false;

  _ProductWisePurchaseReport? _report;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchSalesTypes();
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
      };

      final response = await HttpService.post(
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'form': 'sm_main_form_26',
        'select': 'id,name',
      };

      final response = await HttpService.post(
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

      final body = <String, String>{
        'type': '84',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'productwise purchase',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
      };

      if (_category.isNotEmpty) {
        body['category'] = _category;
      }
      if (_salesType.isNotEmpty) {
        body['sales_type'] = _salesType;
      }

      debugPrint('[Product Wise Purchase] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Product Wise Purchase] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _ProductWisePurchaseReport.fromJson(json);
            _isLoading = false;
            _showList = true;
          });
          return;
        } else {
          setState(() {
            _errorMsg = json['message']?.toString() ?? 'Failed to load report';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _shareExcel() async {
    if (_report == null) return;
    await ReportExportService.shareExcel(
      context: context,
      title: 'Product-wise Purchase Report',
      fileName: 'product_wise_purchase_report',
      headers: ['PRODUCT', 'QUANTITY', 'AMOUNT'],
      rows: _report!.data.map((i) => [
        i.name, i.quantity, i.amount
      ]).toList(),
      totalRow: ['TOTAL', _report!.totalQuantity, _report!.totalAmount],
    );
  }

  Future<void> _sharePdf() async {
    if (_report == null) return;
    await ReportExportService.sharePdf(
      context: context,
      title: 'Product-wise Purchase Report',
      fileName: 'product_wise_purchase_report',
      headers: ['PRODUCT', 'QUANTITY', 'AMOUNT'],
      rows: _report!.data.map((i) => [
        i.name, i.quantity.toStringAsFixed(2), _fmtAmt(i.amount)
      ]).toList(),
      totalRow: ['TOTAL', _report!.totalQuantity.toStringAsFixed(2), _fmtAmt(_report!.totalAmount)],
    );
  }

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
      lastDate: DateTime(2030),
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
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: _AppColors.textMid,
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(dt),
                style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              ),
            ],
          ),
        ),
      );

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

  Widget _filterBody() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Product Wise Purchase Reports',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.textDark,
                ),
              ),
            ),
            _lbl('From Date'),
            _dateTile(_fromDate, false),
            _lbl('To Date'),
            _dateTile(_toDate, true),

            _lbl('Sales Type'),
            DropdownButtonFormField<String>(
              value: _salesType,
              onChanged: (v) => setState(() => _salesType = v!),
              isExpanded: true,
              icon: _isLoadingSalesTypes
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select One option')),
                ..._salesTypes.map((e) => DropdownMenuItem(value: e['id'], child: Text(e['name'] ?? ''))),
              ],
            ),

            _lbl('Category'),
            DropdownButtonFormField<String>(
              value: _category,
              onChanged: (v) => setState(() => _category = v!),
              isExpanded: true,
              icon: _isLoadingCategories
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option')),
                ..._categories.map((e) => DropdownMenuItem(value: e['id'], child: Text(e['name'] ?? ''))),
              ],
            ),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
              ),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
            ),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),

            const SizedBox(height: 28),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5A75E6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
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
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'DISPLAY',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      );

  Widget _buildHeaderCell(String text, {bool alignRight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: _AppColors.textDark,
          ),
        ),
      );

  Widget _buildDataCell(String text, {
    bool alignRight = false,
    bool isBold = false,
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _cellWrapper(double w, Widget child, {bool isLast = false}) => Container(
        width: w,
        decoration: isLast ? null : const BoxDecoration(
          border: Border(right: BorderSide(color: _AppColors.border, width: 0.5)),
        ),
        child: child,
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;

    final list = _report?.data ?? [];

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
                onPressed: () => setState(() => _showList = false),
              ),
              const Expanded(
                child: Text(
                  'Product Wise Purchase Reports',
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
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(color: _AppColors.textMid, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: sw),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          color: Colors.white,
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                _cellWrapper(sw * 0.12, _buildHeaderCell('SNO')),
                                _cellWrapper(sw * 0.45, _buildHeaderCell('NAME')),
                                _cellWrapper(sw * 0.22, _buildHeaderCell('QUANTITY', alignRight: true)),
                                _cellWrapper(sw * 0.21, _buildHeaderCell('AMOUNT', alignRight: true), isLast: true),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, thickness: 1, color: _AppColors.border),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: List.generate(list.length, (i) {
                                final item = list[i];
                                return Container(
                                  decoration: const BoxDecoration(
                                    border: Border(bottom: BorderSide(color: _AppColors.border, width: 0.5)),
                                  ),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      children: [
                                        _cellWrapper(sw * 0.12, _buildDataCell(item.sno.toString())),
                                        _cellWrapper(sw * 0.45, _buildDataCell(item.name)),
                                        _cellWrapper(sw * 0.22, _buildDataCell(item.quantity.toInt().toString(), alignRight: true)),
                                        _cellWrapper(sw * 0.21, _buildDataCell(_fmtAmt(item.amount), alignRight: true), isLast: true),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                        if (list.isNotEmpty)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              border: const Border(bottom: BorderSide(color: _AppColors.border, width: 0.5)),
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  _cellWrapper(sw * 0.12, _buildDataCell('')),
                                  _cellWrapper(sw * 0.45, _buildDataCell('TOTAL', isBold: true)),
                                  _cellWrapper(sw * 0.22, _buildDataCell(_report?.totalQuantity.toInt().toString() ?? '0', alignRight: true, isBold: true)),
                                  _cellWrapper(sw * 0.21, _buildDataCell(_fmtAmt(_report?.totalAmount ?? 0), alignRight: true, isBold: true), isLast: true),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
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
        child: _showList ? _viewListBody() : _filterBody(),
      ),
    );
  }
}
