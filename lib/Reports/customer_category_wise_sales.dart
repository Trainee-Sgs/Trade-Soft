import 'dart:convert';
import 'package:flutter/material.dart';

import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  CUSTOMER CATEGORY WISE SALES PAGE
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
class _CustomerModel {
  final String id;
  final String name;
  final String mobile;

  const _CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
  });

  factory _CustomerModel.fromJson(Map<String, dynamic> json) => _CustomerModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
        mobile: json['mobile']?.toString() ?? '',
      );
}

class _CustomerProductSalesRecord {
  final int    sno;
  final String pname;
  final double qty;
  final double price;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double total;

  const _CustomerProductSalesRecord({
    required this.sno,
    required this.pname,
    required this.qty,
    required this.price,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
  });

  factory _CustomerProductSalesRecord.fromJson(Map<String, dynamic> json) =>
      _CustomerProductSalesRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        pname: json['pname']?.toString() ?? '',
        qty: double.tryParse(json['qty']?.toString() ?? '') ?? 0.0,
        price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
        taxable: double.tryParse(json['taxable']?.toString() ?? '') ?? 0.0,
        cgst: double.tryParse(json['cgst']?.toString() ?? '') ?? 0.0,
        sgst: double.tryParse(json['sgst']?.toString() ?? '') ?? 0.0,
        igst: double.tryParse(json['igst']?.toString() ?? '') ?? 0.0,
        total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      );
}

class _CustomerCategoryWiseSalesReport {
  final int totalRows;
  final double totalTaxable;
  final double totalCgst;
  final double totalSgst;
  final double totalIgst;
  final double total;
  final List<_CustomerProductSalesRecord> data;

  const _CustomerCategoryWiseSalesReport({
    required this.totalRows,
    required this.totalTaxable,
    required this.totalCgst,
    required this.totalSgst,
    required this.totalIgst,
    required this.total,
    required this.data,
  });

  factory _CustomerCategoryWiseSalesReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerCategoryWiseSalesReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalTaxable: double.tryParse(json['total_taxable']?.toString() ?? '') ?? 0.0,
      totalCgst: double.tryParse(json['total_cgst']?.toString() ?? '') ?? 0.0,
      totalSgst: double.tryParse(json['total_sgst']?.toString() ?? '') ?? 0.0,
      totalIgst: double.tryParse(json['total_igst']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      data: list.map((e) => _CustomerProductSalesRecord.fromJson(e)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class CustomerCategoryWiseSalesPage extends StatefulWidget {
  const CustomerCategoryWiseSalesPage({super.key});

  @override
  State<CustomerCategoryWiseSalesPage> createState() => _CustomerCategoryWiseSalesPageState();
}

class _CustomerCategoryWiseSalesPageState extends State<CustomerCategoryWiseSalesPage> {
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'SCREEN';
  bool _isLoading = false;

  // Customer search state
  final _customerCtrl = TextEditingController();
  List<_CustomerModel> _customers = [];
  _CustomerModel? _selectedCustomer;
  bool _searchingCustomers = false;

  // Category selection state
  String _category = '';
  List<Map<String, String>> _categories = [];
  bool _isLoadingCategories = false;

  // Report results state
  _CustomerCategoryWiseSalesReport? _report;
  String? _errorMsg;

  // View list search
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Fetch Categories (type:77) ─────────────────────────────────────────────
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
        'device_id': deviceId.isEmpty ? '145' : deviceId,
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

  // ── Search Customers (type:56) ──────────────────────────────────────────────
  Future<void> _searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _customers = [];
        _searchingCustomers = false;
      });
      return;
    }
    setState(() => _searchingCustomers = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'type': '56',
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'search': q,
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          final list = json['data'] as List? ?? [];
          setState(() {
            _customers = list.map((e) => _CustomerModel.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching customers: $e');
    } finally {
      if (mounted) setState(() => _searchingCustomers = false);
    }
  }

  // ── Fetch Report (type:84) ──────────────────────────────────────────────────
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'customer category wise sales',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'cus_id': _selectedCustomer?.id ?? '',
        'category': _category,
      };

      debugPrint('[Customer Category Wise Sales] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Customer Category Wise Sales] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _CustomerCategoryWiseSalesReport.fromJson(json);
            _isLoading = false;
            _showList = true;
            _query = '';
            _searchCtrl.clear();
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
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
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
            color: Colors.white,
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
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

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
              child: Text(
                'Customer Category Wise Sales',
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
      );

  Widget _filterFormBody() => SingleChildScrollView(
        key: const ValueKey('filterForm'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('Date Range'),
            Row(
              children: [
                Expanded(child: _dateTile(_fromDate, false)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '–',
                    style: TextStyle(fontSize: 16, color: _AppColors.textMid),
                  ),
                ),
                Expanded(child: _dateTile(_toDate, true)),
              ],
            ),

            _lbl('Customer Name'),
            TextField(
              controller: _customerCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Search customer name...'),
              onChanged: _searchCustomers,
            ),

            if (_searchingCustomers)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _AppColors.primaryLight),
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
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: _customers.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: _AppColors.border),
                  itemBuilder: (context, index) {
                    final c = _customers[index];
                    return ListTile(
                      dense: true,
                      title: Text(c.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
                      subtitle: c.mobile.isNotEmpty ? Text(c.mobile, style: const TextStyle(fontSize: 11, color: _AppColors.textMid)) : null,
                      onTap: () {
                        setState(() {
                          _selectedCustomer = c;
                          _customerCtrl.text = c.name;
                          _customers = [];
                        });
                      },
                    );
                  },
                ),
              ),

            _lbl('Category'),
            DropdownButtonFormField<String>(
              initialValue: _category,
              onChanged: (v) => setState(() => _category = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Select Option'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Select Option', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                ..._categories.map((c) => DropdownMenuItem(
                      value: c['id'] ?? '',
                      child: Text(c['name'] ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    )),
              ],
            ),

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

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q  = _query.toLowerCase().trim();

    final rawList = _report?.data ?? [];
    final list    = q.isEmpty
        ? rawList
        : rawList
        .where((r) => r.pname.toLowerCase().contains(q))
        .toList();

    // Summary helper
    Widget summaryItem(String label, double val, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: sw * 0.024,
                fontWeight: FontWeight.bold,
                color: _AppColors.textMid)),
        const SizedBox(height: 2),
        Text(_fmtAmt(val),
            style: TextStyle(
                fontSize: sw * 0.028,
                fontWeight: FontWeight.w800,
                color: color)),
      ],
    );

    final columnWidths = const <int, TableColumnWidth>{
      0: FixedColumnWidth(36),  // SNO
      1: FixedColumnWidth(120), // PRODUCT NAME
      2: FixedColumnWidth(50),  // QTY
      3: FixedColumnWidth(65),  // PRICE
      4: FixedColumnWidth(72),  // TAXABLE
      5: FixedColumnWidth(60),  // CGST
      6: FixedColumnWidth(60),  // SGST
      7: FixedColumnWidth(60),  // IGST
      8: FixedColumnWidth(72),  // TOTAL
    };

    return Column(
      key: const ValueKey('viewList'),
      children: [
        // Back bar
        _backBar(),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) =>
                  setState(() { _query = v; }),
              style: TextStyle(fontSize: sw * 0.033, color: _AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Search product name...',
                hintStyle: TextStyle(color: _AppColors.textLight, fontSize: sw * 0.030),
                prefixIcon: Icon(Icons.search_rounded, size: sw * 0.042, color: _AppColors.textLight),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                    onTap: () => setState(() {
                      _searchCtrl.clear();
                      _query       = '';
                    }),
                    child: Icon(Icons.close_rounded, size: sw * 0.038, color: _AppColors.textLight))
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),

        // Record count
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(children: [
            Text('${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: sw * 0.030, color: _AppColors.textLight)),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        // Table
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text('No records found',
                      style: TextStyle(fontSize: sw * 0.034, color: _AppColors.textLight)),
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
                            color: const Color(0x0D000000),
                            blurRadius: 6,
                            offset: const Offset(0, 2))
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 28),
                          child: Column(
                            children: [
                              Table(
                                columnWidths: columnWidths,
                                border: TableBorder(
                                  horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                  verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                ),
                                children: [
                                  // ── HEADER ──────────────────────────────────
                                  TableRow(
                                    decoration: const BoxDecoration(color: _AppColors.primary),
                                    children: [
                                      _buildHeaderCell('SNO'),
                                      _buildHeaderCell('PRODUCT\nNAME'),
                                      _buildHeaderCell('QTY', alignRight: true),
                                      _buildHeaderCell('PRICE', alignRight: true),
                                      _buildHeaderCell('TAXABLE', alignRight: true),
                                      _buildHeaderCell('CGST', alignRight: true),
                                      _buildHeaderCell('SGST', alignRight: true),
                                      _buildHeaderCell('IGST', alignRight: true),
                                      _buildHeaderCell('TOTAL', alignRight: true),
                                    ],
                                  ),
                                ],
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Table(
                                    columnWidths: columnWidths,
                                    border: TableBorder(
                                      horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                      verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                    ),
                                    children: [
                                      // ── DATA ROWS ────────────────────────────────
                                      for (int i = 0; i < list.length; i++)
                                        TableRow(
                                          decoration: BoxDecoration(
                                            color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                          ),
                                          children: [
                                            _buildDataCell(list[i].sno.toString()),
                                            // Product name — multi-line support
                                            Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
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
                                              list[i].qty.toStringAsFixed(list[i].qty % 1 == 0 ? 0 : 2),
                                              alignRight: true,
                                            ),
                                            _buildDataCell(_fmtAmt(list[i].price), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].taxable),
                                                alignRight: true, color: _AppColors.primaryLight),
                                            _buildDataCell(_fmtAmt(list[i].cgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].sgst), alignRight: true),
                                            _buildDataCell(_fmtAmt(list[i].igst), alignRight: true),
                                            _buildDataCell(
                                              _fmtAmt(list[i].total),
                                              alignRight: true,
                                              isBold: true,
                                              color: _AppColors.primary,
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

        // Summary row (moved to the bottom, outside table)
        if (_report != null)
          Container(
            padding: EdgeInsets.fromLTRB(sw * 0.040, sh * 0.010, sw * 0.040, sh * 0.016),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, -2))
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summaryItem('TAXABLE', _report!.totalTaxable, _AppColors.primaryLight),
                summaryItem('CGST', _report!.totalCgst, _AppColors.red),
                summaryItem('SGST', _report!.totalSgst, _AppColors.red),
                summaryItem('IGST', _report!.totalIgst, _AppColors.green),
                summaryItem('TOTAL', _report!.total, _AppColors.primary),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _shareExcel() async {
    final list = _report?.data ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.sno,
        item.pname,
        item.qty,
        item.price,
        item.taxable,
        item.cgst,
        item.sgst,
        item.igst,
        item.total,
      ]);
    }

    final totals = _report;

    await ReportExportService.shareExcel(
      context: context,
      title: 'Customer Category Wise Sales',
      fileName: 'customer_category_wise_sales',
      headers: [
        'SNO', 'PRODUCT NAME', 'QTY', 'PRICE', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '',
        totals.totalTaxable, totals.totalCgst, totals.totalSgst, totals.totalIgst, totals.total,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.data ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.sno.toString(),
        item.pname,
        item.qty.toStringAsFixed(item.qty % 1 == 0 ? 0 : 2),
        _fmtAmt(item.price),
        _fmtAmt(item.taxable),
        _fmtAmt(item.cgst),
        _fmtAmt(item.sgst),
        _fmtAmt(item.igst),
        _fmtAmt(item.total),
      ]);
    }

    final totals = _report;

    await ReportExportService.sharePdf(
      context: context,
      title: 'Customer Category Wise Sales',
      fileName: 'customer_category_wise_sales',
      headers: [
        'SNO', 'PRODUCT NAME', 'QTY', 'PRICE', 'TAXABLE', 'CGST', 'SGST', 'IGST', 'TOTAL'
      ],
      rows: rows,
      totalRow: totals == null ? null : [
        'Total', '', '', '',
        _fmtAmt(totals.totalTaxable), _fmtAmt(totals.totalCgst), _fmtAmt(totals.totalSgst), _fmtAmt(totals.totalIgst), _fmtAmt(totals.total),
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
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _filterFormBody(),
        ),
      ),
    );
  }
}
