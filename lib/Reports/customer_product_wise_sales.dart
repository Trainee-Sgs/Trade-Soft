import 'dart:convert';
import 'package:flutter/material.dart';
import '../Services/http_service.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  CUSTOMER PRODUCT WISE SALES PAGE
// ══════════════════════════════════════════════════════════════════════════════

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

class _ProductModel {
  final String id;
  final String name;

  const _ProductModel({required this.id, required this.name});

  factory _ProductModel.fromJson(Map<String, dynamic> json) => _ProductModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
      );
}

class _ReportRecord {
  final int sno;
  final String pid;
  final String pname;
  final String hsn;
  final double salesQty;
  final double salesAmt;
  final double returnQty;
  final double returnAmt;

  const _ReportRecord({
    required this.sno,
    required this.pid,
    required this.pname,
    required this.hsn,
    required this.salesQty,
    required this.salesAmt,
    required this.returnQty,
    required this.returnAmt,
  });

  factory _ReportRecord.fromJson(Map<String, dynamic> json) => _ReportRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        pid: json['pid']?.toString() ?? '',
        pname: json['pname']?.toString() ?? '',
        hsn: json['hsn']?.toString() ?? '',
        salesQty: double.tryParse(json['sales_qty']?.toString() ?? '') ?? 0,
        salesAmt: double.tryParse(json['sales_amt']?.toString() ?? '') ?? 0,
        returnQty: double.tryParse(json['return_qty']?.toString() ?? '') ?? 0,
        returnAmt: double.tryParse(json['return_amt']?.toString() ?? '') ?? 0,
      );
}

class _CustomerProductWiseSalesReport {
  final int totalRows;
  final double totalSalesQty;
  final double totalSalesAmt;
  final double totalReturnQty;
  final double totalReturnAmt;
  final List<_ReportRecord> data;

  const _CustomerProductWiseSalesReport({
    required this.totalRows,
    required this.totalSalesQty,
    required this.totalSalesAmt,
    required this.totalReturnQty,
    required this.totalReturnAmt,
    required this.data,
  });

  factory _CustomerProductWiseSalesReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerProductWiseSalesReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalSalesQty: double.tryParse(json['total_sales_qty']?.toString() ?? '') ?? 0,
      totalSalesAmt: double.tryParse(json['total_sales_amt']?.toString() ?? '') ?? 0,
      totalReturnQty: double.tryParse(json['total_return_qty']?.toString() ?? '') ?? 0,
      totalReturnAmt: double.tryParse(json['total_return_amt']?.toString() ?? '') ?? 0,
      data: list.map((e) => _ReportRecord.fromJson(e)).toList(),
    );
  }
}

class CustomerProductWiseSalesPage extends StatefulWidget {
  const CustomerProductWiseSalesPage({super.key});

  @override
  State<CustomerProductWiseSalesPage> createState() => _CustomerProductWiseSalesPageState();
}

class _CustomerProductWiseSalesPageState extends State<CustomerProductWiseSalesPage> {
  bool _showList = false;

  // Form fields
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';
  bool _isLoading = false;

  // Customer search state
  final _customerCtrl = TextEditingController();
  List<_CustomerModel> _customers = [];
  _CustomerModel? _selectedCustomer;
  bool _searchingCustomers = false;

  // Product search state
  final _productCtrl = TextEditingController();
  final List<_ProductModel> _allProducts = [];
  List<_ProductModel> _matchingProducts = [];
  _ProductModel? _selectedProduct;
  bool _loadingProducts = false;

  // Report results state
  _CustomerProductWiseSalesReport? _report;
  String? _errorMsg;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _searchProducts(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _matchingProducts = [];
        _loadingProducts = false;
      });
      return;
    }
    setState(() => _loadingProducts = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'type': '57',
        'device_id': (deviceId.isEmpty) ? '12345' : deviceId,
        'lt': (lt == 0.0) ? '10.1650' : lt.toString(),
        'ln': (ln == 0.0) ? '77.7600' : ln.toString(),
        'search': q,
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
            _matchingProducts = list.map((e) => _ProductModel.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching products: $e');
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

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
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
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

  void _onProductTextChanged(String text) {
    _searchProducts(text);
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'customer product wise sales',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'cus_id': _selectedCustomer?.id ?? '',
        'product': _selectedProduct?.id ?? '',
      };

      debugPrint('[Customer Product Wise Sales] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Customer Product Wise Sales] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _CustomerProductWiseSalesReport.fromJson(json);
            _isLoading = false;
            _showList = true;
            _query = '';
            _currentPage = 0;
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

  @override
  void dispose() {
    _customerCtrl.dispose();
    _productCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _shareExcel() async {
    if (_report == null) return;
    await ReportExportService.shareExcel(
      context: context,
      title: 'Customer Product Wise Sales Report',
      fileName: 'customer_product_wise_sales_report',
      headers: ['PRODUCT', 'HSN', 'SALES QTY', 'SALES AMT', 'RET QTY', 'RET AMT'],
      rows: _report!.data.map((i) => [
        i.pname, i.hsn, i.salesQty, i.salesAmt, i.returnQty, i.returnAmt
      ]).toList(),
      totalRow: ['TOTAL', '', _report!.totalSalesQty, _report!.totalSalesAmt, _report!.totalReturnQty, _report!.totalReturnAmt],
    );
  }

  Future<void> _sharePdf() async {
    if (_report == null) return;
    await ReportExportService.sharePdf(
      context: context,
      title: 'Customer Product Wise Sales Report',
      fileName: 'customer_product_wise_sales_report',
      headers: ['PRODUCT', 'HSN', 'SALES QTY', 'SALES AMT', 'RET QTY', 'RET AMT'],
      rows: _report!.data.map((i) => [
        i.pname, i.hsn, i.salesQty.toStringAsFixed(2), _fmtAmt(i.salesAmt), i.returnQty.toStringAsFixed(2), _fmtAmt(i.returnAmt)
      ]).toList(),
      totalRow: ['TOTAL', '', _report!.totalSalesQty.toStringAsFixed(2), _fmtAmt(_report!.totalSalesAmt), _report!.totalReturnQty.toStringAsFixed(2), _fmtAmt(_report!.totalReturnAmt)],
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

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

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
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

            _lbl('Product'),
            TextField(
              controller: _productCtrl,
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec('Search product...'),
              onChanged: _onProductTextChanged,
            ),

            if (_loadingProducts)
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

            if (_matchingProducts.isNotEmpty)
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
                  itemCount: _matchingProducts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: _AppColors.border),
                  itemBuilder: (context, index) {
                    final p = _matchingProducts[index];
                    return ListTile(
                      dense: true,
                      title: Text(p.name, style: const TextStyle(fontSize: 13, color: _AppColors.textDark)),
                      onTap: () {
                        setState(() {
                          _selectedProduct = p;
                          _productCtrl.text = p.name;
                          _matchingProducts = [];
                        });
                      },
                    );
                  },
                ),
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

  Widget _buildTotalRow() {
    final double netTotal = _report?.totalSalesAmt ?? 0.0;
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
                  'TOTAL SALES :  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.textMid,
                  ),
                ),
                Text(
                  _fmtAmt(netTotal),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _AppColors.green,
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
            'Showing ${totalItems == 0 ? 0 : _currentPage * _pageSize + 1}'
                ' - ${(_currentPage * _pageSize + _pageSize) < totalItems
                ? (_currentPage * _pageSize + _pageSize)
                : totalItems}'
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
                onPressed: _currentPage > 0
                    ? () => setState(() => _currentPage--)
                    : null,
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
                'Customer Product Wise Sales',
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

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double val, Color color, {bool isQty = false}) {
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
            isQty ? val.toStringAsFixed(0) : _fmtAmt(val),
            style: TextStyle(
              fontSize: sw * 0.028,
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
            .where((r) => r.pname.toLowerCase().contains(q) || r.hsn.toLowerCase().contains(q))
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length
        ? (startIndex + _pageSize)
        : list.length;
    final pageList = list.isEmpty ? <_ReportRecord>[] : list;

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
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
                onChanged: (v) => setState(() {
                  _query = v;
                  _currentPage = 0;
                }),
                style: TextStyle(
                  fontSize: sw * 0.033,
                  color: _AppColors.textDark,
                ),
                decoration: InputDecoration(
                  hintText: 'Search product...',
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: sw * 0.030, color: _AppColors.textLight),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          if (_report != null)
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  summaryItem('SALES QTY', _report!.totalSalesQty, _AppColors.primaryLight, isQty: true),
                  summaryItem('SALES AMT', _report!.totalSalesAmt, _AppColors.green),
                  summaryItem('RET QTY', _report!.totalReturnQty, _AppColors.primary, isQty: true),
                  summaryItem('RET AMT', _report!.totalReturnAmt, _AppColors.red),
                ],
              ),
            ),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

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
                    Padding(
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
                            columnWidths: const {
                              0: FlexColumnWidth(0.8), // S.No
                              1: FlexColumnWidth(2.0), // Product Name
                              2: FlexColumnWidth(1.2), // HSN
                              3: FlexColumnWidth(1.0), // Sales Qty
                              4: FlexColumnWidth(1.5), // Sales Amt
                              5: FlexColumnWidth(1.0), // Return Qty
                              6: FlexColumnWidth(1.5), // Return Amt
                            },
                            border: TableBorder(
                              horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                              verticalInside: BorderSide(color: _AppColors.border, width: 1),
                            ),
                            children: [
                              TableRow(
                                decoration: const BoxDecoration(
                                  color: _AppColors.primary,
                                ),
                                children: [
                                  _buildHeaderCell('S.No'),
                                  _buildHeaderCell('Product'),
                                  _buildHeaderCell('HSN'),
                                  _buildHeaderCell('S.Qty', alignRight: true),
                                  _buildHeaderCell('S.Amt', alignRight: true),
                                  _buildHeaderCell('R.Qty', alignRight: true),
                                  _buildHeaderCell('R.Amt', alignRight: true),
                                ],
                              ),
                              for (int i = 0; i < pageList.length; i++)
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                  ),
                                  children: [
                                    _buildDataCell(pageList[i].sno.toString()),
                                    _buildDataCell(pageList[i].pname, isBold: true),
                                    _buildDataCell(pageList[i].hsn.isNotEmpty ? pageList[i].hsn : '-'),
                                    _buildDataCell(pageList[i].salesQty.toStringAsFixed(0), alignRight: true),
                                    _buildDataCell(_fmtAmt(pageList[i].salesAmt), alignRight: true),
                                    _buildDataCell(pageList[i].returnQty.toStringAsFixed(0), alignRight: true),
                                    _buildDataCell(
                                      _fmtAmt(pageList[i].returnAmt),
                                      alignRight: true,
                                      color: _AppColors.red,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildTotalRow(),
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
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}
