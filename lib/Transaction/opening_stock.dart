import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────
//  COLORS  (same as ReceiptTransactionPage)
// ─────────────────────────────────────────────
class _C {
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

// ─────────────────────────────────────────────
//  DATA MODELS
// ─────────────────────────────────────────────

class _StockLocationModel {
  final String id;
  final String name;

  const _StockLocationModel({required this.id, required this.name});

  factory _StockLocationModel.fromJson(Map<String, dynamic> json) =>
      _StockLocationModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
      );
}

class _ProductModel {
  final String id;
  final String name;
  final double price;
  final int stock;

  const _ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
  });

  factory _ProductModel.fromJson(Map<String, dynamic> json) => _ProductModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
        stock: int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
      );
}

class _OpeningStockRecord {
  final int id;
  final String date;
  final String productName;
  final String locationName;
  final double price;
  final double qty;
  final String reference;

  const _OpeningStockRecord({
    required this.id,
    required this.date,
    required this.productName,
    required this.locationName,
    required this.price,
    required this.qty,
    this.reference = '',
  });
}

// ─────────────────────────────────────────────
//  OPENING STOCK PAGE
// ─────────────────────────────────────────────

class OpeningStockPage extends StatefulWidget {
  const OpeningStockPage({super.key});

  @override
  State<OpeningStockPage> createState() => _OpeningStockPageState();
}

class _OpeningStockPageState extends State<OpeningStockPage> {
  // 0 = ADD NEW  |  1 = VIEW LIST
  int _tab = 0;
  bool _isLoading = false;
  bool _isListLoading = false;

  // ── Form state ────────────────────────────────────────────────────────────
  DateTime _date = DateTime.now();
  String _selectedLocationId = '';

  final _priceCtrl     = TextEditingController();
  final _qtyCtrl       = TextEditingController();
  final _refCtrl       = TextEditingController();
  final _productCtrl   = TextEditingController();

  bool _productError   = false;
  bool _priceError     = false;
  bool _qtyError       = false;

  final FocusNode _productFocusNode = FocusNode();

  // ── Product Search ─────────────────────────────────────────────────────────
  List<_ProductModel> _searchedProducts = [];
  bool _searchingProducts = false;
  _ProductModel? _selectedProduct;

  // ── List / search ─────────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  String _query = '';

  // ── Lookups ────────────────────────────────────────────────────────────────
  List<_StockLocationModel> _stockLocations = [];
  final List<_OpeningStockRecord> _records = [];

  List<_OpeningStockRecord> get _filtered {
    if (_query.trim().isEmpty) return _records;
    final q = _query.toLowerCase();
    return _records
        .where(
          (r) =>
              r.productName.toLowerCase().contains(q) ||
              r.locationName.toLowerCase().contains(q) ||
              r.reference.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchStockLocations();
    _fetchRecords();
  }

  @override
  void dispose() {
    _productFocusNode.dispose();
    _priceCtrl.dispose();
    _qtyCtrl.dispose();
    _refCtrl.dispose();
    _productCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.year}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _C.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  // ── Fetch Stock Locations (type 58) ────────────────────────────────────────
  Future<void> _fetchStockLocations() async {
    try {
      final session = await SessionManager.getAll();
      final cid      = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '';
      final lt       = session['lt']?.toString() ?? '';
      final ln       = session['ln']?.toString() ?? '';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '58',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List data = json['data'] ?? [];
          setState(() {
            _stockLocations = data
                .map((e) => _StockLocationModel.fromJson(e))
                .toList();
            if (_stockLocations.isNotEmpty) {
              _selectedLocationId = _stockLocations.first.id;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching stock locations: $e');
    }
  }

  // ── Fetch Opening Stock Records (type 106) ─────────────────────────
  Future<void> _fetchRecords() async {
    setState(() => _isListLoading = true);
    try {
      final session = await SessionManager.getAll();
      final cid      = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '';
      final lt       = session['lt']?.toString() ?? '';
      final ln       = session['ln']?.toString() ?? '';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '106',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List dataList = json['data'] ?? [];
          setState(() {
            _records.clear();
            _records.addAll(dataList.map((e) {
              final dateStr = e['date']?.toString() ?? '';
              String formattedDate = dateStr;
              if (dateStr.contains('-')) {
                final parts = dateStr.split('-');
                if (parts.length == 3) {
                  formattedDate = '${parts[2]}-${parts[1]}-${parts[0]}';
                }
              }
              return _OpeningStockRecord(
                id: int.tryParse(e['id']?.toString() ?? '0') ?? 0,
                date: formattedDate,
                productName: e['name']?.toString() ?? '',
                locationName: e['sto_loc']?.toString() ?? '',
                price: double.tryParse(e['price']?.toString() ?? '0') ?? 0.0,
                qty: double.tryParse(e['qty']?.toString() ?? '0') ?? 0.0,
                reference: e['refr']?.toString() ?? '',
              );
            }).toList());
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching opening stock records: $e');
    } finally {
      setState(() => _isListLoading = false);
    }
  }

  // ── Product Search (type 57) ───────────────────────────────────────────────
  Future<void> _searchProducts(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _searchedProducts = [];
        _searchingProducts = false;
      });
      return;
    }
    setState(() => _searchingProducts = true);

    try {
      final session = await SessionManager.getAll();
      final cid      = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '';
      final lt       = session['lt']?.toString() ?? '';
      final ln       = session['ln']?.toString() ?? '';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '57',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
          'search': q,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List list = json['data'] ?? [];
          setState(() {
            _searchedProducts = list.map((e) => _ProductModel.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching products: $e');
    } finally {
      setState(() => _searchingProducts = false);
    }
  }

  // ── Save Opening Stock ─────────────────────────────────────────────────────
  Future<void> _save() async {
    final productEmpty = _productCtrl.text.trim().isEmpty;
    final priceEmpty   = _priceCtrl.text.trim().isEmpty;
    final qtyEmpty     = _qtyCtrl.text.trim().isEmpty;
    setState(() {
      _productError = productEmpty;
      _priceError   = priceEmpty;
      _qtyError     = qtyEmpty;
    });
    if (productEmpty || priceEmpty || qtyEmpty) return;

    setState(() => _isLoading = true);

    try {
      final session = await SessionManager.getAll();
      final cid      = session['cid']?.toString() ?? '';
      final uid      = session['uid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '';
      final lt       = session['lt']?.toString() ?? '';
      final ln       = session['ln']?.toString() ?? '';

      final body = {
        'type': '76',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_56',
        'uid': uid,
        'date': '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
        'name': _selectedProduct?.id ?? '',
        'qty': _qtyCtrl.text.trim(),
        'sto_loc': _selectedLocationId,
        'price': _priceCtrl.text.trim(),
        'refr': _refCtrl.text.trim(),
      };

      debugPrint('[OpeningStock] Save request: $body');

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          // Add locally
          final locName = _stockLocations
              .where((l) => l.id == _selectedLocationId)
              .map((l) => l.name)
              .firstOrNull ?? _selectedLocationId;

          final newRecord = _OpeningStockRecord(
            id: _records.length + 1,
            date: _fmt(_date),
            productName: _productCtrl.text.trim(),
            locationName: locName,
            price: double.tryParse(_priceCtrl.text) ?? 0,
            qty: double.tryParse(_qtyCtrl.text) ?? 0,
            reference: _refCtrl.text.trim(),
          );

          setState(() {
            _records.insert(0, newRecord);
            _productCtrl.clear();
            _priceCtrl.clear();
            _qtyCtrl.clear();
            _refCtrl.clear();
            _selectedProduct = null;
            _searchedProducts = [];
            _productError = false;
            _priceError = false;
            _qtyError = false;
            _date = DateTime.now();
            _tab = 1;
          });

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Opening Stock Saved Successfully'),
              backgroundColor: _C.green,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          _showErrorSnackBar(resJson['message']?.toString() ?? 'Save failed');
        }
      } else {
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: _C.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  COMMON WIDGETS  (same style as Receipt page)
  // ─────────────────────────────────────────────────────────────────────────

  Widget _lbl(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: _C.textMid,
      ),
    ),
  );

  InputDecoration _dec(String hint, {bool hasError = false}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _C.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: hasError ? const Color(0xFFFFF0F0) : Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? _C.red : _C.border,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? _C.red : _C.border,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? _C.red : _C.primaryLight,
        width: 1.5,
      ),
    ),
  );

  Widget _tf(
    TextEditingController c,
    String hint, {
    TextInputType kb = TextInputType.text,
    bool hasError = false,
    VoidCallback? onChange,
    FocusNode? focusNode,
  }) => TextField(
    controller: c,
    keyboardType: kb,
    focusNode: focusNode,
    onChanged: onChange != null ? (_) => onChange() : null,
    style: TextStyle(
      fontSize: 13.5,
      color: hasError ? _C.red : _C.textDark,
    ),
    decoration: _dec(hint, hasError: hasError),
  );

  Widget _dateFld(DateTime dt) => GestureDetector(
    onTap: _pickDate,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 14,
            color: _C.textMid,
          ),
          const SizedBox(width: 8),
          Text(
            _fmt(dt),
            style: const TextStyle(fontSize: 13.5, color: _C.textDark),
          ),
        ],
      ),
    ),
  );

  Widget _ddDynamic(String val, List<MapEntry<String, String>> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val.isNotEmpty && opts.any((e) => e.key == val) ? val : (opts.isNotEmpty ? opts.first.key : null),
        onChanged: fn,
        isExpanded: true,
        dropdownColor: Colors.white,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: _C.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: _C.textDark),
        decoration: _dec(''),
        items: opts
            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _row2(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  // ─────────────────────────────────────────────────────────────────────────
  //  TAB BAR  (same as Receipt page)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final tabRadius = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.035,
        vertical: sh * 0.005,
      ),
      child: Row(
        children: [
          // VIEW LIST — left
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? _C.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(tabRadius),
                    bottomLeft: Radius.circular(tabRadius),
                  ),
                  border: Border.all(
                    color: _tab == 1 ? _C.primaryLight : _C.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.list_alt_rounded,
                      size: sw * 0.038,
                      color: _tab == 1 ? Colors.white : _C.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'VIEW LIST',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        fontWeight: FontWeight.w700,
                        color: _tab == 1 ? Colors.white : _C.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ADD NEW — right
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 0 ? _C.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(tabRadius),
                    bottomRight: Radius.circular(tabRadius),
                  ),
                  border: Border.all(
                    color: _tab == 0 ? _C.primaryLight : _C.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: sw * 0.038,
                      color: _tab == 0 ? Colors.white : _C.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'ADD NEW',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        fontWeight: FontWeight.w700,
                        color: _tab == 0 ? Colors.white : _C.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  ADD NEW BODY
  // ─────────────────────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.border),
          ),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Date | Stock Location
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Date'), _dateFld(_date)],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Stock Location'),
                    _ddDynamic(
                      _selectedLocationId,
                      _stockLocations
                          .map((e) => MapEntry(e.id, e.name))
                          .toList(),
                      (v) => setState(() => _selectedLocationId = v!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Product Name — full width with autocomplete search
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _lbl('Product Name *'),
                  _tf(
                    _productCtrl,
                    'Search product...',
                    focusNode: _productFocusNode,
                    hasError: _productError,
                    onChange: () {
                      setState(() {
                        _productError = false;
                        _selectedProduct = null;
                      });
                      _searchProducts(_productCtrl.text);
                    },
                  ),
                  if (_searchingProducts)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _C.primaryLight,
                          ),
                        ),
                      ),
                    ),
                  if (_searchedProducts.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _C.border),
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
                        padding: EdgeInsets.zero,
                        itemCount: _searchedProducts.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: _C.border),
                        itemBuilder: (context, index) {
                          final p = _searchedProducts[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _C.textDark,
                              ),
                            ),
                            subtitle: Text(
                              'Price: ${p.price}  •  Stock: ${p.stock}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _C.textMid,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                _selectedProduct = p;
                                _productCtrl.text = p.name;
                                _priceCtrl.text = p.price.toStringAsFixed(2);
                                _searchedProducts = [];
                              });
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Row 2: Price | Quantity
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Price *'),
                    _tf(
                      _priceCtrl,
                      'Price',
                      kb: const TextInputType.numberWithOptions(decimal: true),
                      hasError: _priceError,
                      onChange: () => setState(() => _priceError = false),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Quantity *'),
                    _tf(
                      _qtyCtrl,
                      'Quantity',
                      kb: const TextInputType.numberWithOptions(decimal: true),
                      hasError: _qtyError,
                      onChange: () => setState(() => _qtyError = false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Reference — full width
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _lbl('Reference'),
                  _tf(_refCtrl, 'Reference'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Save button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.primaryLight,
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
                    'Save Opening Stock',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ),
  );

  // ─────────────────────────────────────────────────────────────────────────
  //  VIEW LIST BODY
  // ─────────────────────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final list = _filtered;

    return Column(
      key: const ValueKey('viewList'),
      children: [
        // Search bar
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
            sw * 0.035,
            sh * 0.012,
            sw * 0.035,
            sh * 0.012,
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: sh * 0.045,
                  decoration: BoxDecoration(
                    color: _C.bg,
                    borderRadius: BorderRadius.circular(sw * 0.022),
                    border: Border.all(color: _C.border),
                  ),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(
                      fontSize: sw * 0.033,
                      color: _C.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search product, location, ref...',
                      hintStyle: TextStyle(
                        color: _C.textLight,
                        fontSize: sw * 0.030,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: sw * 0.042,
                        color: _C.textLight,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? GestureDetector(
                              onTap: () => setState(() {
                                _searchCtrl.clear();
                                _query = '';
                              }),
                              child: Icon(
                                Icons.close_rounded,
                                size: sw * 0.038,
                                color: _C.textLight,
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      isDense: true,
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Count row
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            children: [
              Text(
                '${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: sw * 0.030,
                  color: _C.textLight,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _C.border),
        Expanded(
          child: _isListLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: _C.primaryLight,
                  ),
                )
              : list.isEmpty
                  ? Center(
                      child: Text(
                        'No opening stock records found',
                        style: TextStyle(
                          fontSize: sw * 0.034,
                          color: _C.textLight,
                        ),
                      ),
                    )
                  : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    sw * 0.035,
                    sh * 0.015,
                    sw * 0.035,
                    sh * 0.020,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
                  itemBuilder: (_, i) => _OpeningStockCard(record: list[i]),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _toggleTabBar(),
            const Divider(height: 0, thickness: 1, color: _C.border),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...previousChildren, ?currentChild],
                ),
                child: _tab == 0 ? _addNewBody() : _viewListBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
//  OPENING STOCK CARD
// =============================================================================
class _OpeningStockCard extends StatelessWidget {
  final _OpeningStockRecord record;

  const _OpeningStockCard({required this.record});

  Color get _barColor {
    const colors = [
      Color(0xFF185FA5),
      Color(0xFF3B6D11),
      Color(0xFF534AB7),
      Color(0xFFA0522D),
      Color(0xFF17A2B8),
    ];
    return colors[(record.id - 1) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(sw * 0.028),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(sw * 0.028),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left accent bar
              Container(width: sw * 0.012, color: _barColor),
              // Content
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    sw * 0.035,
                    sh * 0.014,
                    sw * 0.035,
                    sh * 0.014,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Product Name | Amount
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              record.productName,
                              style: TextStyle(
                                fontSize: sw * 0.036,
                                fontWeight: FontWeight.w700,
                                color: _C.textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'Rs. ${record.price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: sw * 0.038,
                              fontWeight: FontWeight.w800,
                              color: _C.primary,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: sh * 0.006),
                      // Row 2: Date | Location
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: sw * 0.030, color: _C.textLight),
                          SizedBox(width: sw * 0.010),
                          Text(
                            record.date,
                            style: TextStyle(
                              fontSize: sw * 0.028,
                              color: _C.textMid,
                            ),
                          ),
                          SizedBox(width: sw * 0.035),
                          Icon(Icons.location_on_rounded,
                              size: sw * 0.030, color: _C.textLight),
                          SizedBox(width: sw * 0.010),
                          Expanded(
                            child: Text(
                              record.locationName,
                              style: TextStyle(
                                fontSize: sw * 0.028,
                                color: _C.textMid,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: sh * 0.004),
                      // Row 3: Qty x Price | Reference
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: sw * 0.020,
                              vertical: sh * 0.003,
                            ),
                            decoration: BoxDecoration(
                              color: _barColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(sw * 0.010),
                            ),
                            child: Text(
                              'Qty: ${record.qty.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                fontWeight: FontWeight.w600,
                                color: _barColor,
                              ),
                            ),
                          ),
                          if (record.reference.isNotEmpty) ...[
                            SizedBox(width: sw * 0.020),
                            Expanded(
                              child: Text(
                                'Ref: ${record.reference}',
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  color: _C.textLight,
                                  fontStyle: FontStyle.italic,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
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
    );
  }
}
