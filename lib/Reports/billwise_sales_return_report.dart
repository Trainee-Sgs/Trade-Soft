import 'dart:convert';
import 'package:flutter/material.dart';
import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  BILLWISE SALES RETURN REPORT PAGE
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

class _CategoryModel {
  final String id;
  final String name;

  const _CategoryModel({required this.id, required this.name});

  factory _CategoryModel.fromJson(Map<String, dynamic> json) {
    return _CategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class _SalesTypeModel {
  final String id;
  final String name;

  const _SalesTypeModel({required this.id, required this.name});

  factory _SalesTypeModel.fromJson(Map<String, dynamic> json) {
    return _SalesTypeModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class _BillwiseSalesReturnItem {
  final String invNo;
  final String date;
  final String name;
  final String item;
  final double price;
  final double qty;
  final double tax;
  final double cgst;
  final double sgst;
  final double totalTax;
  final double total;

  const _BillwiseSalesReturnItem({
    required this.invNo,
    required this.date,
    required this.name,
    required this.item,
    required this.price,
    required this.qty,
    required this.tax,
    required this.cgst,
    required this.sgst,
    required this.totalTax,
    required this.total,
  });


}

class _BillwiseSalesReturnReport {
  final double total;
  final double totalTax;
  final List<_BillwiseSalesReturnItem> items;

  const _BillwiseSalesReturnReport({
    required this.total,
    required this.totalTax,
    required this.items,
  });

  factory _BillwiseSalesReturnReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    final itemsList = <_BillwiseSalesReturnItem>[];
    
    for (final bill in list) {
      final invNo = bill['inv_no']?.toString().trim() ?? bill['invno']?.toString().trim() ?? '';
      final date = bill['date']?.toString().trim() ?? '';
      final name = bill['name']?.toString().trim() ?? '';
      
      final billItems = bill['items'] as List? ?? [];
      
      if (billItems.isNotEmpty) {
        for (final item in billItems) {
          itemsList.add(_BillwiseSalesReturnItem(
            invNo: invNo,
            date: date,
            name: name,
            item: item['pname']?.toString().trim() ?? '',
            price: double.tryParse(item['price']?.toString() ?? '') ?? 0.0,
            qty: double.tryParse(item['qty']?.toString() ?? '') ?? 0.0,
            tax: double.tryParse(item['tax_per']?.toString() ?? '') ?? 0.0,
            cgst: double.tryParse(item['cgst']?.toString() ?? '') ?? 0.0,
            sgst: double.tryParse(item['sgst']?.toString() ?? '') ?? 0.0,
            totalTax: double.tryParse(item['taxtotal']?.toString() ?? '') ?? 0.0,
            total: double.tryParse(item['total']?.toString() ?? '') ?? 0.0,
          ));
        }
      } else {
        itemsList.add(_BillwiseSalesReturnItem(
          invNo: invNo,
          date: date,
          name: name,
          item: bill['pname']?.toString().trim() ?? '',
          price: double.tryParse(bill['price']?.toString() ?? '') ?? 0.0,
          qty: double.tryParse(bill['qty']?.toString() ?? '') ?? 0.0,
          tax: double.tryParse(bill['tax_per']?.toString() ?? '') ?? 0.0,
          cgst: double.tryParse(bill['cgst']?.toString() ?? '') ?? 0.0,
          sgst: double.tryParse(bill['sgst']?.toString() ?? '') ?? 0.0,
          totalTax: double.tryParse(bill['taxtotal']?.toString() ?? '') ?? 0.0,
          total: double.tryParse(bill['total']?.toString() ?? '') ?? 0.0,
        ));
      }
    }

    return _BillwiseSalesReturnReport(
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      totalTax: double.tryParse(json['total_tax']?.toString() ?? json['totaltax']?.toString() ?? '') ?? 0.0,
      items: itemsList,
    );
  }
}

class BillwiseSalesReturnReportPage extends StatefulWidget {
  const BillwiseSalesReturnReportPage({super.key});

  @override
  State<BillwiseSalesReturnReportPage> createState() => _BillwiseSalesReturnReportPageState();
}

class _BillwiseSalesReturnReportPageState extends State<BillwiseSalesReturnReportPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  // Dropdown states
  List<_CategoryModel> _categories = [];
  String _selectedCategoryId = '';

  List<_SalesTypeModel> _salesTypes = [];
  String _selectedSalesTypeId = '';

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';

  _BillwiseSalesReturnReport? _report;

  // Search & Pagination in UI List
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  // Column widths for the 11 columns in screenshot:
  // INV NO | DATE | NAME | ITEM | PRICE | QTY | TAX | CGST | SGST | TOTAL TAX | TOTAL
  final List<double> _colWidths = [
    100, // INV NO
    95,  // DATE
    180, // NAME
    160, // ITEM
    85,  // PRICE
    70,  // QTY
    70,  // TAX
    75,  // CGST
    75,  // SGST
    95,  // TOTAL TAX
    110  // TOTAL
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchSalesTypes();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final deviceId = session['device_id']?.toString() ?? '145';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '77',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
          'form': 'sm_main_form_26',
          'select': 'id,name',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_CategoryModel> loaded = [];
          for (var item in data) {
            loaded.add(_CategoryModel.fromJson(item));
          }
          setState(() {
            _categories = loaded;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  Future<void> _fetchSalesTypes() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final deviceId = session['device_id']?.toString() ?? '145';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '48',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_SalesTypeModel> loaded = [];
          for (var item in data) {
            loaded.add(_SalesTypeModel.fromJson(item));
          }
          setState(() {
            _salesTypes = loaded;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching sales types: $e');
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

      final body = {
        'type': '84',
        'cid': (cid == 0) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': lt == 0.0 ? '145' : lt.toString(),
        'ln': ln == 0.0 ? '145' : ln.toString(),
        'report_type': 'billwise sales return',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'category': _selectedCategoryId,
        'sales_type': _selectedSalesTypeId,
      };

      debugPrint('[Billwise Sales Return Report] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[Billwise Sales Return Report] Response payload: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _BillwiseSalesReturnReport.fromJson(parsed);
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

  // Dialog selectors removed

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

            _lbl('Category'),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategoryId,
              onChanged: (v) => setState(() => _selectedCategoryId = v ?? ''),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option')),
                ..._categories.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
              ],
            ),

            _lbl('Sales Type'),
            DropdownButtonFormField<String>(
              initialValue: _selectedSalesTypeId,
              onChanged: (v) => setState(() => _selectedSalesTypeId = v ?? ''),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select One option')),
                ..._salesTypes.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
              ],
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
                r.invNo.toLowerCase().contains(q) ||
                r.name.toLowerCase().contains(q) ||
                r.item.toLowerCase().contains(q))
            .toList();

    double totalTax = 0.0;
    double totalAmount = 0.0;
    for (final item in filtered) {
      totalTax += item.totalTax;
      totalAmount += item.total;
    }

    final displayTotalTax = q.isEmpty ? (_report?.totalTax ?? 0.0) : totalTax;
    final displayTotalAmount = q.isEmpty ? (_report?.total ?? 0.0) : totalAmount;

    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_BillwiseSalesReturnItem>[] : filtered;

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
                  'Billwise Sales Return Report',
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
                    hintText: 'Search invoice no, name or item...',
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
              summaryItem('TOTAL TAX AMOUNT', displayTotalTax, _AppColors.primaryLight),
              summaryItem('TOTAL RETURN AMOUNT', displayTotalAmount, _AppColors.green),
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
                                    _buildHeaderCell('INV NO', _colWidths[0]),
                                    _buildHeaderCell('DATE', _colWidths[1]),
                                    _buildHeaderCell('NAME', _colWidths[2]),
                                    _buildHeaderCell('ITEM', _colWidths[3]),
                                    _buildHeaderCell('PRICE', _colWidths[4], alignRight: true),
                                    _buildHeaderCell('QTY', _colWidths[5], alignRight: true),
                                    _buildHeaderCell('TAX', _colWidths[6], alignRight: true),
                                    _buildHeaderCell('CGST', _colWidths[7], alignRight: true),
                                    _buildHeaderCell('SGST', _colWidths[8], alignRight: true),
                                    _buildHeaderCell('TOTAL TAX', _colWidths[9], alignRight: true),
                                    _buildHeaderCell('TOTAL', _colWidths[10], alignRight: true),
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
                                            _buildDataCell(item.invNo.isEmpty ? '-' : item.invNo, _colWidths[0]),
                                            _buildDataCell(item.date, _colWidths[1]),
                                            _buildDataCell(item.name, _colWidths[2], isBold: true),
                                            _buildDataCell(item.item, _colWidths[3]),
                                            _buildDataCell(_fmtAmt(item.price), _colWidths[4], alignRight: true),
                                            _buildDataCell(item.qty.toStringAsFixed(1), _colWidths[5], alignRight: true),
                                            _buildDataCell('${item.tax.toStringAsFixed(0)}%', _colWidths[6], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.cgst), _colWidths[7], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.sgst), _colWidths[8], alignRight: true),
                                            _buildDataCell(_fmtAmt(item.totalTax), _colWidths[9], alignRight: true, color: _AppColors.primaryLight, isBold: true),
                                            _buildDataCell(_fmtAmt(item.total), _colWidths[10], alignRight: true, color: _AppColors.primary, isBold: true),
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
                                    _buildDataCell('', _colWidths[3]),
                                    _buildDataCell('', _colWidths[4]),
                                    _buildDataCell('', _colWidths[5]),
                                    _buildDataCell('', _colWidths[6]),
                                    _buildDataCell('', _colWidths[7]),
                                    _buildDataCell('', _colWidths[8]),
                                    _buildDataCell(_fmtAmt(displayTotalTax), _colWidths[9], alignRight: true, color: _AppColors.primaryLight, isBold: true),
                                    _buildDataCell(_fmtAmt(displayTotalAmount), _colWidths[10], alignRight: true, color: _AppColors.green, isBold: true),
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
        item.invNo.isEmpty ? '-' : item.invNo,
        item.date,
        item.name,
        item.item,
        item.price,
        item.qty,
        '${item.tax.toStringAsFixed(0)}%',
        item.cgst,
        item.sgst,
        item.totalTax,
        item.total,
      ]);
    }

    final totals = _report;

    await ReportExportService.shareExcel(
      context: context,
      title: 'Billwise Sales Return Report',
      fileName: 'billwise_sales_return_report',
      headers: [
        'INV NO', 'DATE', 'NAME', 'ITEM', 'PRICE', 'QTY', 'TAX', 'CGST', 'SGST', 'TOTAL TAX', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '', '', '', '', '', '',
        totals.totalTax, totals.total,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.items ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.invNo.isEmpty ? '-' : item.invNo,
        item.date,
        item.name,
        item.item,
        _fmtAmt(item.price),
        item.qty.toStringAsFixed(1),
        '${item.tax.toStringAsFixed(0)}%',
        _fmtAmt(item.cgst),
        _fmtAmt(item.sgst),
        _fmtAmt(item.totalTax),
        _fmtAmt(item.total),
      ]);
    }

    final totals = _report;

    await ReportExportService.sharePdf(
      context: context,
      title: 'Billwise Sales Return Report',
      fileName: 'billwise_sales_return_report',
      headers: [
        'INV NO', 'DATE', 'NAME', 'ITEM', 'PRICE', 'QTY', 'TAX', 'CGST', 'SGST', 'TOTAL TAX', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '', '', '', '', '', '',
        _fmtAmt(totals.totalTax), _fmtAmt(totals.total),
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
        child: Scaffold(
          backgroundColor: _AppColors.bg,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _showList ? _viewListBody() : _addNewBody(),
          ),
        ),
      ),
    );
  }
}
