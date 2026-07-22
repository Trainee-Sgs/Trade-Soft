import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:trade_soft/Provider/sales_order_provider.dart';
import 'package:trade_soft/shared_preference.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const cyan = Color(0xFF17A2B8);
  static const green = Color(0xFF28A745);
  static const blue = Color(0xFF007BFF);
  static const yellow = Color(0xFFFFC107);
  static const red = Color(0xFFDC3545);
  static const stockGreen = Color(0xFF1B5E20);
  static const stockBg = Color(0xFFE8F5E9);
}

// ── Sale Type Model ───────────────────────────────────────────────────────────
class SaleType {
  final String id;
  final String name;
  const SaleType({required this.id, required this.name});
  factory SaleType.fromJson(Map<String, dynamic> json) =>
      SaleType(id: json['id'].toString(), name: json['name'].toString().trim());
}

// ── Payment Mode Model ────────────────────────────────────────────────────────
class PaymentMode {
  final String id;
  final String name;
  const PaymentMode({required this.id, required this.name});
  factory PaymentMode.fromJson(Map<String, dynamic> json) => PaymentMode(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Location Model (type: 58) ─────────────────────────────────────────────────
class LocationData {
  final String id;
  final String name;
  const LocationData({required this.id, required this.name});
  factory LocationData.fromJson(Map<String, dynamic> json) => LocationData(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── TCS Model (type: 67) ─────────────────────────────────────────────────
class SiTcsModel {
  final String id; // percentage value e.g. "0.075", "0", "-0.1"
  final String name; // display name e.g. "TCS 0.075%"
  const SiTcsModel({required this.id, required this.name});
  factory SiTcsModel.fromJson(Map<String, dynamic> json) => SiTcsModel(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Customer Model (API-driven) ───────────────────────────────────────────────
class CustomerData {
  final String id;
  final String name;
  final String phone;
  final String address;

  const CustomerData({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
  });

  factory CustomerData.fromJson(Map<String, dynamic> json) => CustomerData(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
    phone: json['mobile'].toString().trim(),
    address: json['address'].toString().trim(),
  );
}

// ── Product Data ──────────────────────────────────────────────────────────────
class ProductData {
  final String id;
  final String name;
  final String category;
  final double basePrice;
  final int stock;
  final double tax;
  const ProductData({
    required this.id,
    required this.name,
    required this.category,
    required this.basePrice,
    required this.stock,
    required this.tax,
  });

  factory ProductData.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ?? json['pid'] ?? '').toString().trim();
    final pname = json['pname']?.toString().trim() ?? '';
    final prodName = json['product_name']?.toString().trim() ?? '';
    final itemName = json['item_name']?.toString().trim() ?? '';
    final nameField = json['name']?.toString().trim() ?? '';

    String chosenName = '';
    if (pname.isNotEmpty && pname != 'null' && pname != rawId) {
      chosenName = pname;
    } else if (prodName.isNotEmpty && prodName != 'null' && prodName != rawId) {
      chosenName = prodName;
    } else if (itemName.isNotEmpty && itemName != 'null' && itemName != rawId) {
      chosenName = itemName;
    } else if (nameField.isNotEmpty && nameField != 'null' && nameField != rawId) {
      chosenName = nameField;
    } else if (pname.isNotEmpty && pname != 'null') {
      chosenName = pname;
    } else if (nameField.isNotEmpty && nameField != 'null') {
      chosenName = nameField;
    }

    return ProductData(
      id: rawId,
      name: chosenName.isNotEmpty ? chosenName : 'Product #$rawId',
      category: (json['category'] ?? '').toString(),
      basePrice: double.tryParse((json['price'] ?? json['rate'] ?? '0').toString()) ?? 0.0,
      stock: int.tryParse((json['stock'] ?? '0').toString()) ?? 0,
      tax: double.tryParse((json['tax'] ?? json['tax_per'] ?? '0').toString()) ?? 0.0,
    );
  }
}

List<ProductData> kProducts = [];

class SaleItem {
  ProductData? product;
  final priceCtrl = TextEditingController();
  final discCtrl = TextEditingController(text: '0');
  final qtyCtrl = TextEditingController(text: '1');
  String discType = '%';
  String tax = '0';
  bool isIncludeTax = false;
  String taxType = 'CGST/SGST';

  double get price => double.tryParse(priceCtrl.text) ?? 0;
  double get qty => double.tryParse(qtyCtrl.text) ?? 1;
  double get disc => double.tryParse(discCtrl.text) ?? 0;
  double get taxPct => double.tryParse(tax) ?? 0;

  bool get isDiscPercent {
    final t = discType.trim().toLowerCase();
    if (t == '2' || t == '₹' || t == 'rs' || t == 'inr' || t.contains('rupee') || t.contains('amt') || t.contains('amount') || t.contains('flat') || t.contains('fixed')) {
      return false;
    }
    return t == '%' || t == '1' || t.contains('%') || t.contains('percent') || t.contains('per') || t.contains('p');
  }

  double get discAmt {
    if (isDiscPercent) {
      return (price * qty) * (disc / 100);
    }
    return disc;
  }

  double get discPct {
    if (isDiscPercent) return disc;
    final totalVal = price * qty;
    return totalVal > 0 ? (discAmt / totalVal) * 100 : 0.0;
  }

  double get _afterDisc => price * qty - discAmt;

  double get taxableBase {
    if (isIncludeTax) {
      return double.parse((_afterDisc / (1 + taxPct / 100)).toStringAsFixed(2));
    }
    return double.parse(_afterDisc.toStringAsFixed(2));
  }

  bool get _isCgstSgst =>
      taxType.toLowerCase().contains('cgst') ||
      taxType.toLowerCase().contains('local') ||
      taxType == '1';

  double get taxAmt {
    final base = taxableBase;
    if (_isCgstSgst) {
      final half = double.parse((base * (taxPct / 2) / 100).toStringAsFixed(2));
      return half + half;
    } else {
      return double.parse((base * taxPct / 100).toStringAsFixed(2));
    }
  }

  double get total {
    if (isIncludeTax) {
      return double.parse(_afterDisc.toStringAsFixed(2));
    }
    return double.parse((taxableBase + taxAmt).toStringAsFixed(2));
  }

  void dispose() {
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

class InvoiceRecord {
  final int id;
  final String invoiceNo;
  final String customerName;
  final String phone;
  final String date;
  final String dueDate;
  final String payMode;
  final double total;
  final String address;
  final String type;
  final String empCode;
  final String gstin;
  final String reference;
  final String discount;
  final String amtPaid;
  final String amtDue;
  final String round;
  final String adjustAmt;
  final List<Map<String, String>> items;
  final String printUrl;

  /// Raw taxMode from API (e.g. '1' = Include Tax, '2' = Exclude Tax,
  /// or name string like 'Include Tax')
  final String taxMode;
  final String taxType;

  const InvoiceRecord({
    required this.id,
    required this.invoiceNo,
    required this.customerName,
    required this.phone,
    required this.date,
    required this.dueDate,
    required this.payMode,
    required this.total,
    this.address = '',
    this.type = 'SALES',
    this.empCode = '',
    this.gstin = '',
    this.reference = '',
    this.discount = '0',
    this.amtPaid = '0',
    this.amtDue = '0',
    this.round = '0',
    this.adjustAmt = '0',
    this.items = const [],
    this.printUrl = '',
    this.taxMode = '2',
    this.taxType = 'CGST/SGST',
  });

  /// Returns true when this invoice was saved with Include Tax mode
  bool get isIncludeTax =>
      taxMode == '1' || taxMode.toLowerCase().contains('include');

  /// Recompute grand total from item-level data so that
  /// Include-Tax invoices don't double-count the tax amount.
  double get computedTotal {
    if (items.isEmpty) return total; // fallback to API value

    double itemsSum = 0;
    for (final i in items) {
      final double priceVal = double.tryParse(i['price'] ?? '0') ?? 0;
      final double qtyVal = double.tryParse(i['qty'] ?? '1') ?? 1;
      final double discVal = double.tryParse(i['disc']?.toString() ?? i['dis']?.toString() ?? '0') ?? 0;

      if (isIncludeTax) {
        // Include Tax → price already has tax, just price*qty - discount
        itemsSum += (priceVal * qtyVal - discVal);
      } else {
        // Exclude Tax → taxable + cgst + sgst + igst
        final double taxableVal =
            double.tryParse(i['taxable'] ?? '') ??
            (priceVal * qtyVal - discVal);
        final double cgstVal = double.tryParse(i['cgst'] ?? '') ?? 0;
        final double sgstVal = double.tryParse(i['sgst'] ?? '') ?? 0;
        final double igstVal = double.tryParse(i['igst'] ?? '') ?? 0;
        itemsSum += taxableVal + cgstVal + sgstVal + igstVal;
      }
    }

    final roundVal = double.tryParse(round) ?? 0;
    final adjustV = double.tryParse(adjustAmt) ?? 0;
    return itemsSum + roundVal + adjustV;
  }
}

// ── Sales Invoice Page ────────────────────────────────────────────────────────
class SalesInvoicePage extends StatefulWidget {
  const SalesInvoicePage({super.key});
  @override
  State<SalesInvoicePage> createState() => _SalesInvoicePageState();
}

class _SalesInvoicePageState extends State<SalesInvoicePage> {
  // ── API Constants ──────────────────────────────────────────────────────────
  static const int _apiCid = 0;
  static const String _apiDeviceId = '12345';
  static const double _apiLt = 10.1650;
  static const double _apiLn = 77.7600;
  static const String _apiUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Sale Type API (type: 48) ───────────────────────────────────────────────
  static const int _apiSaleTypeType = 48;

  List<SaleType> _saleTypes = [];
  bool _loadingTypes = false;
  String? _selectedTypeId;

  Future<void> _fetchSaleTypes() async {
    if (_loadingTypes) return;
    setState(() => _loadingTypes = true);
    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiSaleTypeType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
      };
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final types = data
              .map((e) => SaleType.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() {
            _saleTypes = types;
            _selectedTypeId = types.isNotEmpty ? types.first.id : null;
          });
        }
      }
    } catch (e) {
      debugPrint('SALE TYPES ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingTypes = false);
    }
  }

  // ── Payment Mode API (type: 49) ────────────────────────────────────────────
  static const int _apiPayModeType = 49;

  List<PaymentMode> _paymentModes = [];
  bool _loadingPayModes = false;
  String? _selectedPayModeId;

  String get _selectedPayModeName {
    if (_paymentModes.isEmpty) return 'CASH';
    if (_selectedPayModeId == null) return _paymentModes.first.name;
    return _paymentModes
        .firstWhere(
          (p) => p.id == _selectedPayModeId,
          orElse: () => _paymentModes.first,
        )
        .name;
  }

  Future<void> _fetchPaymentModes() async {
    if (_loadingPayModes) return;
    setState(() => _loadingPayModes = true);
    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiPayModeType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
      };
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final modes = data
              .map((e) => PaymentMode.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() {
            _paymentModes = modes;
            _selectedPayModeId = modes.isNotEmpty ? modes.first.id : null;
          });
        }
      }
    } catch (e) {
      debugPrint('PAYMENT MODES ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingPayModes = false);
    }
  }

  // ── Payment Method API (type: 59) ──────────────────────────────────────────
  static const int _apiPayMethodType = 59;

  List<PaymentMode> _paymentMethods = [];
  bool _loadingPayMethods = false;
  String? _selectedPayMethodId;

  Future<void> _fetchPaymentMethods() async {
    if (_loadingPayMethods) return;
    setState(() => _loadingPayMethods = true);
    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiPayMethodType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
      };
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final methods = data
              .map((e) => PaymentMode.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() {
            _paymentMethods = methods;
            _selectedPayMethodId = methods.isNotEmpty ? methods.first.id : null;
          });
        }
      }
    } catch (e) {
      debugPrint('PAYMENT METHODS ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingPayMethods = false);
    }
  }

  // ── Main Location API (type: 58) ───────────────────────────────────────────
  static const int _apiLocationApiType = 58;

  List<LocationData> _locations = [];
  bool _loadingLocations = false;
  String? _selectedLocationId;

  String get _selectedLocationName {
    if (_locations.isEmpty) return 'Main Location';
    if (_selectedLocationId == null) return _locations.first.name;
    return _locations
        .firstWhere(
          (l) => l.id == _selectedLocationId,
          orElse: () => _locations.first,
        )
        .name;
  }

  Future<void> _fetchLocations() async {
    if (_loadingLocations) return;
    setState(() => _loadingLocations = true);
    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiLocationApiType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    MAIN LOCATION API REQUEST    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    MAIN LOCATION API RESPONSE   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final locations = data
              .map((e) => LocationData.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() {
            _locations = locations;
            _selectedLocationId = locations.isNotEmpty
                ? locations.first.id
                : null;
          });
        }
      }
    } catch (e) {
      debugPrint('MAIN LOCATION ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  // ── TCS API (type: 67) ───────────────────────────────────────────────────
  static const int _apiTcsType = 67;

  List<SiTcsModel> _tcsList = [];
  bool _loadingTcs = false;
  String? _selectedTcsId; // holds the percentage string e.g. "0.075"

  Future<void> _fetchTcs() async {
    if (_loadingTcs) return;
    setState(() => _loadingTcs = true);
    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiTcsType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
      };
      debugPrint('[SI] TCS REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[SI] TCS RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final list = data
              .map((e) => SiTcsModel.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() {
            _tcsList = list;
            _selectedTcsId = list.isNotEmpty ? list.first.id : '0';
          });
        }
      }
    } catch (e) {
      debugPrint('TCS FETCH ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingTcs = false);
    }
  }

  // ── Discount Options API (type: 71, list_id: 178) ───────────────────────────
  List<Map<String, String>> _discountOptions = [];
  bool _loadingDiscountOptions = false;

  Future<void> _fetchDiscountOptions() async {
    if (_loadingDiscountOptions) return;
    setState(() => _loadingDiscountOptions = true);
    try {
      final cid = (await SessionManager.getCid()).toString();
      final body = {
        'type': '71',
        'cid': cid,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
        'device_id': _apiDeviceId,
        'list_id': '178',
      };
      debugPrint('[SI] DISCOUNT OPTIONS REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[SI] DISCOUNT OPTIONS RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List<dynamic> dropdown = json['dropdown'] as List<dynamic>? ?? [];
          final list = dropdown
              .map((e) => {
                    'value': e['value']?.toString() ?? '',
                    'label': e['label']?.toString() ?? '',
                  })
              .where((m) => m['label']!.isNotEmpty)
              .toList();
          if (mounted) {
            setState(() {
              _discountOptions = list;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('DISCOUNT OPTIONS FETCH ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingDiscountOptions = false);
    }
  }

  // ── Product List API (type: 47) ────────────────────────────────────────────
  static const int _apiProductType = 47;

  bool _loadingProducts = false;

  Future<void> _fetchProducts() async {
    if (_loadingProducts) return;
    setState(() => _loadingProducts = true);
    try {
      final uid = await SessionManager.getUid();
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiProductType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
        'where': 'uid=${uid.isEmpty ? '2' : uid}',
      };
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final seen = <String>{};
          final products = data
              .map((e) => ProductData.fromJson(e as Map<String, dynamic>))
              .where((p) => seen.add(p.name))
              .toList();
          setState(() {
            kProducts = products;
            _inlineDropdownResults = products;
          });
        }
      }
    } catch (e) {
      debugPrint('PRODUCTS ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  // ── Customer Search API (type: 56) ─────────────────────────────────────────
  static const int _apiCustomerSearchType = 56;

  List<CustomerData> _customerResults = [];
  bool _loadingCustomers = false;
  String? _customerSearchError;
  Timer? _customerDebounce;

  void _onCustomerQueryChanged(String query) {
    _customerDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() => _customerResults = []);
      _removeCustomerOverlay();
      return;
    }
    _customerDebounce = Timer(const Duration(milliseconds: 400), () {
      _fetchCustomers(q);
    });
  }

  Future<void> _fetchCustomers(String search) async {
    if (!mounted) return;
    setState(() {
      _loadingCustomers = true;
      _customerSearchError = null;
    });

    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': _apiCustomerSearchType.toString(),
        'device_id': _apiDeviceId,
        'lt': _apiLt.toString(),
        'ln': _apiLn.toString(),
        'search': search,
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final customers = data
              .map((e) => CustomerData.fromJson(e as Map<String, dynamic>))
              .toList();
          setState(() => _customerResults = customers);
          if (_customerFocusNode.hasFocus &&
              _customerSearchCtrl.text.trim().isNotEmpty) {
            _showCustomerOverlay();
          }
        } else {
          setState(() {
            _customerResults = [];
            _customerSearchError =
                json['error_msg']?.toString() ?? 'No results';
          });
          _removeCustomerOverlay();
        }
      }
    } catch (e) {
      debugPrint('CUSTOMER SEARCH ERROR: $e');
      if (mounted) {
        setState(() {
          _customerResults = [];
          _customerSearchError = e.toString();
        });
        _removeCustomerOverlay();
      }
    } finally {
      if (mounted) setState(() => _loadingCustomers = false);
    }
  }

  // ── Page State ─────────────────────────────────────────────────────────────
  int _tab = 1;
  final List<bool> _expanded = [false, true, false, false];

  // ── Inline Item Form State ─────────────────────────────────────────────────
  int _editingItemIndex = -1;
  SaleItem? _pendingItem;

  final _inlineProductSearchCtrl = TextEditingController();
  final _inlineProductFocusNode = FocusNode();
  bool _inlineShowProductDropdown = false;
  List<ProductData> _inlineDropdownResults = kProducts;

  void _openInlineAddItem() {
    Provider.of<TaxTypeProvider>(context, listen: false).clearProductSearch();
    setState(() {
      _editingItemIndex = -1;
      _pendingItem = SaleItem()
        ..isIncludeTax = _isIncludeTax
        ..taxType = _taxType;
      _inlineProductSearchCtrl.clear();
      _inlineDropdownResults = kProducts;
      _inlineShowProductDropdown = false;
    });
  }

  void _openInlineEditItem(int index) {
    final item = _items[index];
    Provider.of<TaxTypeProvider>(context, listen: false).clearProductSearch();
    setState(() {
      _editingItemIndex = index;
      _pendingItem = null;
      _inlineProductSearchCtrl.text = item.product?.name ?? '';
      _inlineDropdownResults = kProducts;
      _inlineShowProductDropdown = false;
    });
  }

  void _cancelInlineForm() {
    _removeCustomerOverlay();
    Provider.of<TaxTypeProvider>(context, listen: false).clearProductSearch();
    setState(() {
      if (_pendingItem != null) {
        _pendingItem!.dispose();
      }
      _editingItemIndex = -2;
      _pendingItem = null;
      _inlineProductSearchCtrl.clear();
      _inlineShowProductDropdown = false;
    });
  }

  void _saveInlineItem() {
    final workItem = _editingItemIndex == -1
        ? (_pendingItem ??= (SaleItem()..isIncludeTax = _isIncludeTax..taxType = _taxType))
        : _items[_editingItemIndex];
    if (workItem.product == null) return;
    Provider.of<TaxTypeProvider>(context, listen: false).clearProductSearch();
    setState(() {
      if (_editingItemIndex == -1) {
        _items.add(workItem);
      }
      _editingItemIndex = -2;
      _pendingItem = null;
      _inlineProductSearchCtrl.clear();
      _inlineShowProductDropdown = false;
    });
  }

  SaleItem get _activeInlineItem =>
      _editingItemIndex == -1
          ? (_pendingItem ??= (SaleItem()..isIncludeTax = _isIncludeTax..taxType = _taxType))
          : _items[_editingItemIndex];

  bool get _isInlineFormOpen =>
      _editingItemIndex == -1 ||
      _pendingItem != null ||
      (_editingItemIndex >= 0 && _editingItemIndex < _items.length);

  // ── Tax Type & Tax Mode ────────────────────────────────────────────────────
  String _taxType = 'CGST/SGST';
  String _taxMode = 'Exclude Tax';
  bool get _isIncludeTax {
    final mode = _taxMode.toLowerCase().trim();
    return mode.contains('include') || mode == '1';
  }

  void _syncItemsTaxMode() {
    for (final item in _items) {
      item.isIncludeTax = _isIncludeTax;
      item.taxType = _taxType;
    }
    if (_pendingItem != null) {
      _pendingItem!.isIncludeTax = _isIncludeTax;
      _pendingItem!.taxType = _taxType;
    }
  }

  String _payMode = 'CASH';

  final _empCode = TextEditingController();

  CustomerData? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _customerFieldKey = GlobalKey();
  OverlayEntry? _customerOverlay;

  final _custPhone = TextEditingController();
  final _custAddress = TextEditingController();
  final _custGstin = TextEditingController();
  final _reference = TextEditingController();
  final _mechinWt = TextEditingController();
  DateTime _date = DateTime.now();
  DateTime _dueDate = DateTime.now();

  // ── GSTIN Validation ───────────────────────────────────────────────────────
  bool _gstinError = false;

  bool _isValidGstin(String gstin) {
    if (gstin.trim().isEmpty) return true;
    final regex = RegExp(
      r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
    );
    return regex.hasMatch(gstin.trim().toUpperCase());
  }

  final List<SaleItem> _items = [];
  final _discount = TextEditingController();
  final _amtPaid = TextEditingController();

  // ── Extra Payment Details fields ───────────────────────────────────────────
  final _adjustment = TextEditingController();
  final _addLess = TextEditingController();
  final _freight = TextEditingController();
  final _freightCharges = TextEditingController();
  final _round = TextEditingController();
  final _roundValue = TextEditingController();

  String _itemsDeliveryOn = 'Immediate Delivery On';
  DateTime _listFromDate = DateTime.now();
  DateTime _listToDate = DateTime.now();

  final _searchCtrl = TextEditingController();
  String _query = '';

  bool _isDateInRange(String? dateStr, DateTime fromDate, DateTime toDate) {
    if (dateStr == null || dateStr.isEmpty || dateStr == 'null') return true;
    try {
      DateTime parsed;
      if (dateStr.contains('-')) {
        final parts = dateStr.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            parsed = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
          } else {
            parsed = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          }
        } else {
          parsed = DateTime.parse(dateStr);
        }
      } else if (dateStr.contains('/')) {
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          if (parts[2].length == 4) {
            parsed = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          } else {
            parsed = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
          }
        } else {
          parsed = DateTime.parse(dateStr);
        }
      } else {
        parsed = DateTime.parse(dateStr);
      }
      final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
      final end = DateTime(toDate.year, toDate.month, toDate.day);
      final target = DateTime(parsed.year, parsed.month, parsed.day);
      return !target.isBefore(start) && !target.isAfter(end);
    } catch (_) {
      return true;
    }
  }

  List<InvoiceRecord> get _filtered {
    final provider = Provider.of<TaxTypeProvider>(context);
    final invoices = provider.salesInvoices
        .map(
          (inv) => InvoiceRecord(
            id: inv.id,
            invoiceNo: inv.invoiceNo.isNotEmpty
                ? inv.invoiceNo
                : 'INV-${inv.id.toString().padLeft(4, '0')}',
            customerName: inv.cusName.isNotEmpty ? inv.cusName : 'Unknown',
            phone: inv.cusPhone,
            date: inv.date,
            dueDate: inv.dueDate,
            payMode: inv.payMode,
            total: inv.totalAfterTax,
            address: inv.cusAddress,
            type: (() {
              final match = _saleTypes.where((st) => st.id == inv.type);
              return match.isNotEmpty ? match.first.name : inv.type;
            })(),
            reference: inv.reference,
            discount: inv.discount.toString(),
            amtPaid: inv.amountPaid.toString(),
            amtDue: inv.amountDue.toString(),
            round: inv.round.toString(),
            adjustAmt: inv.adjustAmt.toString(),
            items: inv.items,
            printUrl: inv.printUrl,
            taxMode: inv.taxMode,
            taxType: inv.taxType,
          ),
        )
        .toList();

    List<InvoiceRecord> list = invoices
        .where((r) => _isDateInRange(r.date, _listFromDate, _listToDate))
        .toList();

    if (_query.trim().isEmpty) return list;
    final q = _query.toLowerCase();
    return list
        .where(
          (o) =>
              o.customerName.toLowerCase().contains(q) ||
              o.invoiceNo.toLowerCase().contains(q) ||
              o.phone.contains(q) ||
              o.payMode.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _editingItemIndex = -1;
    _pendingItem = SaleItem()
      ..isIncludeTax = _isIncludeTax
      ..taxType = _taxType;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchSaleTypes();
      _fetchPaymentModes();
      _fetchPaymentMethods();
      _fetchLocations(); // ↑ type:58
      _fetchTcs(); // ↑ type:67
      _fetchDiscountOptions(); // ↑ type:71, list_id:178
      final p = Provider.of<TaxTypeProvider>(context, listen: false);
      p.fetchSalesInvoices(
        fromDate:
            "${_listFromDate.year}-${_listFromDate.month.toString().padLeft(2, '0')}-${_listFromDate.day.toString().padLeft(2, '0')}",
        toDate:
            "${_listToDate.year}-${_listToDate.month.toString().padLeft(2, '0')}-${_listToDate.day.toString().padLeft(2, '0')}",
      );
      if (p.taxTypes.isEmpty) p.fetchTaxTypes();
      if (p.taxModes.isEmpty) p.fetchTaxModes();
    });

    _customerFocusNode.addListener(() {
      if (!_customerFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 150), () {
          _removeCustomerOverlay();
          if (_selectedCustomer != null &&
              _customerSearchCtrl.text != _selectedCustomer!.name) {
            _customerSearchCtrl.text = _selectedCustomer!.name;
          }
        });
      }
    });
  }

  @override
  void deactivate() {
    _removeCustomerOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    _customerDebounce?.cancel();
    _removeCustomerOverlay();
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _empCode.dispose();
    _custPhone.dispose();
    _custAddress.dispose();
    _custGstin.dispose();
    _reference.dispose();
    _mechinWt.dispose();
    _discount.dispose();
    _amtPaid.dispose();
    _searchCtrl.dispose();
    _inlineProductSearchCtrl.dispose();
    _inlineProductFocusNode.dispose();
    _adjustment.dispose();
    _addLess.dispose();
    _freight.dispose();
    _freightCharges.dispose();
    _round.dispose();
    _roundValue.dispose();
    for (final i in _items) {
      i.dispose();
    }
    _pendingItem?.dispose();
    super.dispose();
  }

  // ── Customer Overlay ───────────────────────────────────────────────────────
  void _removeCustomerOverlay() {
    _customerOverlay?.remove();
    _customerOverlay = null;
  }

  void _showCustomerOverlay() {
    _removeCustomerOverlay();

    if (!_loadingCustomers && _customerResults.isEmpty) return;

    _customerOverlay = OverlayEntry(
      builder: (ctx) {
        final renderBox =
            _customerFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox == null) return const SizedBox.shrink();
        final fieldSize = renderBox.size;
        final fieldOffset = renderBox.localToGlobal(Offset.zero);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  _removeCustomerOverlay();
                  _customerFocusNode.unfocus();
                },
                behavior: HitTestBehavior.translucent,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: fieldOffset.dx,
              top: fieldOffset.dy + fieldSize.height + 4,
              width: fieldSize.width,
              child: Material(
                elevation: 12,
                borderRadius: BorderRadius.circular(10),
                shadowColor: Colors.black26,
                color: const Color(0xFFEEF0F3),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _loadingCustomers
                          ? const Padding(
                              padding: EdgeInsets.all(18),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryLight,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    'Searching customers...',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textMid,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _customerResults.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No customers found',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textLight,
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: _customerResults.length,
                              separatorBuilder: (_, _) => const Divider(
                                height: 1,
                                color: AppColors.border,
                              ),
                              itemBuilder: (_, i) {
                                final c = _customerResults[i];
                                final isSelected =
                                    _selectedCustomer?.id == c.id;
                                return InkWell(
                                  onTap: () {
                                    _onCustomerSelected(c);
                                    _customerSearchCtrl.text = c.name;
                                    _removeCustomerOverlay();
                                    _customerFocusNode.unfocus();
                                  },
                                  child: Container(
                                    color: isSelected
                                        ? AppColors.primaryLight.withOpacity(
                                            0.15,
                                          )
                                        : const Color(0xFFEEF0F3),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.name,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? AppColors.primaryLight
                                                : AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          c.phone,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMid,
                                          ),
                                        ),
                                        if (c.address.isNotEmpty) ...[
                                          const SizedBox(height: 1),
                                          Text(
                                            c.address
                                                .replaceAll(RegExp(r'\s+'), ' ')
                                                .trim(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textLight,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context).insert(_customerOverlay!);
  }

  void _onCustomerSelected(CustomerData c) {
    _selectedCustomer = c;
    _custPhone.text = c.phone;
    _custAddress.text = c.address
        .replaceAll(RegExp(r'\r\n|\r|\n'), ', ')
        .trim();
    setState(() {});
  }

  // ── Product Helpers ────────────────────────────────────────────────────────
  void _onProductSelected(SaleItem item, ProductData product) {
    item.product = product;
    item.priceCtrl.text = product.basePrice > 0
        ? product.basePrice.toStringAsFixed(0)
        : '';
    item.qtyCtrl.text = '1';
    item.tax = product.tax.toStringAsFixed(0);
    setState(() {});
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  double get _grandTotal {
    final itemsSum = _items.fold(0.0, (s, i) => s + i.total);
    return itemsSum;
  }

  double get _finalTotal {
    final adjustmentVal = double.tryParse(_adjustment.text) ?? 0.0;
    final addLessVal = double.tryParse(_addLess.text) ?? 0.0;
    final freightVal =
        (double.tryParse(_freightCharges.text) ?? 0.0) +
        (double.tryParse(_freight.text) ?? 0.0);
    final roundVal =
        (double.tryParse(_round.text) ?? 0.0) +
        (double.tryParse(_roundValue.text) ?? 0.0);
    return _grandTotal + adjustmentVal + addLessVal + freightVal + roundVal;
  }

  double get _amountDue =>
      _finalTotal -
      (double.tryParse(_discount.text) ?? 0) -
      (double.tryParse(_amtPaid.text) ?? 0);

  void _openDetail(InvoiceRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InvoiceDetailSheet(record: record),
    );
  }

  void _clearForm() {
    _removeCustomerOverlay();
    _empCode.clear();
    _selectedCustomer = null;
    _customerSearchCtrl.clear();
    _custPhone.clear();
    _custAddress.clear();
    _custGstin.clear();
    _reference.clear();
    _mechinWt.clear();
    _date = DateTime.now();
    _dueDate = DateTime.now();
    for (final i in _items) {
      i.dispose();
    }
    _items.clear();
    _pendingItem?.dispose();
    _pendingItem = null;
    _editingItemIndex = -2;
    _inlineProductSearchCtrl.clear();
    _inlineShowProductDropdown = false;
    _discount.clear();
    _amtPaid.clear();
    _adjustment.clear();
    _addLess.clear();
    _freight.clear();
    _freightCharges.clear();
    _round.clear();
    _roundValue.clear();
    _taxType = 'CGST/SGST';
    _taxMode = 'Exclude Tax';
    if (_tcsList.isNotEmpty) _selectedTcsId = _tcsList.first.id;
    _itemsDeliveryOn = 'Immediate Delivery On';
    _gstinError = false;
    if (_saleTypes.isNotEmpty) _selectedTypeId = _saleTypes.first.id;
    if (_paymentModes.isNotEmpty) _selectedPayModeId = _paymentModes.first.id;
    if (_paymentMethods.isNotEmpty)
      _selectedPayMethodId = _paymentMethods.first.id;
    if (_locations.isNotEmpty)
      _selectedLocationId = _locations.first.id; // â† reset type:58
  }

  Future<void> _saveInvoice() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a customer')));
      return;
    }

    if (_custGstin.text.trim().isNotEmpty && !_isValidGstin(_custGstin.text)) {
      setState(() => _gstinError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid GSTIN number (e.g. 33AABCU9603R1ZX)',
          ),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    if (_items.where((i) => i.product != null).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one item')),
      );
      return;
    }

    final provider = Provider.of<TaxTypeProvider>(context, listen: false);

    // ── Tax Type & Mode resolution ───────────────────────────────────────────
    final bool isCgstSgst =
        _taxType.toLowerCase().contains('cgst') ||
        _taxType.toLowerCase().contains('local') ||
        _taxType == '1';

    // Resolve mtax id from provider; fallback to 1=Include / 2=Exclude
    final taxModeModel = provider.taxModes
        .where((t) => t.name == _taxMode)
        .firstOrNull;
    final mtaxId = taxModeModel != null
        ? taxModeModel.id.toString()
        : (_isIncludeTax ? '1' : '2');

    final taxTypeModel = provider.taxTypes
        .where((t) => t.name == _taxType)
        .firstOrNull;
    final cgstId = (taxTypeModel?.id ?? (isCgstSgst ? 1 : 2)).toString();
    final igstId = (taxTypeModel?.id ?? (isCgstSgst ? 2 : 1)).toString();
    final sgstId = (taxTypeModel?.id ?? (isCgstSgst ? 1 : 2)).toString();

    final taxTotal = _items
        .where((i) => i.product != null)
        .fold(0.0, (s, i) => s + i.taxAmt)
        .toStringAsFixed(2);

    final totalAfterTax = _finalTotal.toStringAsFixed(2);

    final mappedItems = _items.where((i) => i.product != null).map((i) {
      final base = i.taxableBase;
      final cAmt = isCgstSgst
          ? double.parse((base * (i.taxPct / 2) / 100).toStringAsFixed(2))
          : 0.0;
      final sAmt = isCgstSgst
          ? double.parse((base * (i.taxPct / 2) / 100).toStringAsFixed(2))
          : 0.0;
      final iAmt = !isCgstSgst
          ? double.parse((base * i.taxPct / 100).toStringAsFixed(2))
          : 0.0;
      return {
        "pid": i.product!.id.replaceAll(RegExp(r'[^0-9]'), '').isEmpty
            ? '1'
            : i.product!.id.replaceAll(RegExp(r'[^0-9]'), ''),
        "pname": i.product!.name,
        "name": i.product!.name,
        "batch": "A1",
        "batchid": "1",
        "price": i.price.toStringAsFixed(2),
        "qty": i.qty.toStringAsFixed(2),
        "dis": i.disc.toStringAsFixed(2),
        "disc": i.discAmt.toStringAsFixed(2),
        "tax": i.taxAmt.toStringAsFixed(2),
        "tax_per": i.taxPct.toStringAsFixed(2),
        "total": i.total.toStringAsFixed(2),
        "taxable": base.toStringAsFixed(2),
        "cgst": cAmt.toStringAsFixed(2),
        "sgst": sAmt.toStringAsFixed(2),
        "igst": iAmt.toStringAsFixed(2),
      };
    }).toList();

    final freightVal =
        (double.tryParse(_freightCharges.text) ?? 0.0) +
        (double.tryParse(_freight.text) ?? 0.0);
    final adjustmentVal = double.tryParse(_adjustment.text) ?? 0.0;
    final addLessVal = double.tryParse(_addLess.text) ?? 0.0;
    final addLessStr = _addLess.text.trim();

    final result = await provider.saveSalesInvoice(
      cusId: _selectedCustomer!.id,
      date:
          "${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}",
      dueDate:
          "${_dueDate.year}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.day.toString().padLeft(2, '0')}",
      reference: _reference.text,
      discount: _discount.text.isEmpty ? '0' : _discount.text,
      totalAfterTax: totalAfterTax,
      taxTotal: taxTotal,
      type1: _selectedTypeId ?? '1',
      amountPaid: _amtPaid.text.isEmpty ? '0' : _amtPaid.text,
      amountDue: _amountDue.toStringAsFixed(2),
      payType: _selectedPayModeId ?? '1',
      payAcc: _selectedPayMethodId ?? '3',
      vNo: _mechinWt.text,
      location: _selectedLocationId ?? '1',
      round: _round.text.isEmpty ? '0' : _round.text,
      mtax: mtaxId,
      cgst: cgstId,
      igst: igstId,
      sgst: sgstId,
      tcs: _selectedTcsId ?? '0',
      items: mappedItems,
      freight: freightVal.toStringAsFixed(2),
      adjust: addLessStr,
      adjustAmt: (adjustmentVal + freightVal + addLessVal).toStringAsFixed(2),
      name: _selectedCustomer!.name,
      mobile: _custPhone.text,
      address: _custAddress.text,
      sType: _selectedTypeId ?? '1',
      msType: _payMode,
      mtaxType: cgstId,
    );

    if (mounted) {
      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invoice saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _removeCustomerOverlay();
        setState(() {
          _clearForm();

          _tab = 1;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ── UI Helpers ─────────────────────────────────────────────────────────────
  Widget _lbl(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Text(
          t,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMid,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 6),
          Flexible(child: trailing),
        ],
      ],
    ),
  );

  Future<void> _pickDate(bool isDue) async {
    final initial = isDue ? _dueDate : _date;
    final p = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (p != null) {
      setState(() {
        if (isDue) {
          _dueDate = p;
        } else {
          _date = p;
        }
      });
    }
  }

  Widget _datePicker(bool isDue) => GestureDetector(
    onTap: () => _pickDate(isDue),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 14,
            color: AppColors.textMid,
          ),
          const SizedBox(width: 8),
          Text(
            _fmt(isDue ? _dueDate : _date),
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          ),
        ],
      ),
    ),
  );

  InputDecoration _dec(String hint, {String? suffix}) => InputDecoration(
    hintText: hint,
    suffixText: suffix,
    suffixStyle: const TextStyle(
      color: AppColors.textMid,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.5),
    ),
  );

  Widget _tf(
    TextEditingController c,
    String hint, {
    TextInputType kb = TextInputType.text,
    int lines = 1,
    VoidCallback? onChange,
    String? suffix,
  }) => TextField(
    controller: c,
    keyboardType: kb,
    maxLines: lines,
    onChanged: onChange != null ? (_) => onChange() : null,
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec(hint, suffix: suffix),
  );

  Widget _dd(
    String val,
    List<String> opts,
    ValueChanged<String?> fn, {
    List<String>? labels,
  }) {
    // If labels provided: opts=ids (values), labels=display names
    final useLabels = labels != null && labels.length == opts.length;
    return DropdownButtonFormField<String>(
      initialValue: opts.contains(val)
          ? val
          : (opts.isNotEmpty ? opts.first : null),
      onChanged: fn,
      isExpanded: true,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 18,
        color: AppColors.textMid,
      ),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: opts.asMap().entries.map((entry) {
        final idx = entry.key;
        final idVal = entry.value;
        final label = useLabels ? labels[idx] : idVal;
        return DropdownMenuItem<String>(
          value: idVal,
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            softWrap: false,
          ),
        );
      }).toList(),
    );
  }

  Widget _loadingBox() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: const Row(
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primaryLight,
          ),
        ),
        SizedBox(width: 10),
        Text(
          'Loading...',
          style: TextStyle(fontSize: 13, color: AppColors.textLight),
        ),
      ],
    ),
  );

  Widget _row2(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 10),
      Expanded(child: b),
    ],
  );

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) => Row(
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          color: AppColors.textMid,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      const Spacer(),
      Text(
        value,
        style: TextStyle(
          fontSize: bold ? 15 : 12.5,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color ?? AppColors.textDark,
        ),
      ),
    ],
  );

  // ── Sale Type Dropdown ─────────────────────────────────────────────────────
  Widget _saleTypeDropdown() {
    if (_loadingTypes) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Loading...',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
          ],
        ),
      );
    }
    if (_saleTypes.isEmpty) {
      return _dd('SALES', ['SALES', 'RETURN'], (_) {});
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedTypeId,
      isExpanded: true,
      onChanged: (id) => setState(() => _selectedTypeId = id),
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 18,
        color: AppColors.textMid,
      ),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _saleTypes
          .map(
            (t) => DropdownMenuItem(
              value: t.id,
              child: Text(t.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
    );
  }

  // ── Payment Mode Dropdown (type: 49) ───────────────────────────────────────
  Widget _paymentModeDropdown() {
    if (_loadingPayModes) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Loading...',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
          ],
        ),
      );
    }
    if (_paymentModes.isEmpty) {
      return _dd(_payMode, [
        'CASH',
        'CARD',
        'UPI',
        'CREDIT',
      ], (v) => setState(() => _payMode = v!));
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedPayModeId,
      isExpanded: true,
      onChanged: (id) {
        if (id == null) return;
        final selected = _paymentModes.firstWhere(
          (p) => p.id == id,
          orElse: () => _paymentModes.first,
        );
        setState(() {
          _selectedPayModeId = id;
          _payMode = selected.name;
        });
      },
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 18,
        color: AppColors.textMid,
      ),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _paymentModes
          .map(
            (p) => DropdownMenuItem(
              value: p.id,
              child: Text(p.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
    );
  }

  // ── Payment Method Dropdown (type: 59) ─────────────────────────────────────
  Widget _paymentMethodDropdown() {
    if (_loadingPayMethods) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Loading...',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
          ],
        ),
      );
    }
    if (_paymentMethods.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'No options available',
          style: TextStyle(fontSize: 13, color: AppColors.textLight),
        ),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedPayMethodId,
      isExpanded: true,
      onChanged: (id) => setState(() => _selectedPayMethodId = id),
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 18,
        color: AppColors.textMid,
      ),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _paymentMethods
          .map(
            (p) => DropdownMenuItem(
              value: p.id,
              child: Text(p.name.trim(), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
    );
  }

  // ── Main Location Dropdown (type: 58) ──────────────────────────────────────
  Widget _mainLocationDropdown() {
    if (_loadingLocations) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryLight,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Loading...',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
          ],
        ),
      );
    }
    if (_locations.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'No locations available',
          style: TextStyle(fontSize: 13, color: AppColors.textLight),
        ),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: _selectedLocationId,
      isExpanded: true,
      onChanged: (id) => setState(() => _selectedLocationId = id),
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 18,
        color: AppColors.textMid,
      ),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _locations
          .map(
            (l) => DropdownMenuItem(
              value: l.id,
              child: Text(l.name.trim(), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
    );
  }

  // ── Customer Search Field ──────────────────────────────────────────────────
  Widget _customerSearchField() {
    return TextField(
      key: _customerFieldKey,
      controller: _customerSearchCtrl,
      focusNode: _customerFocusNode,
      style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
      decoration: _dec('Search by name, phone...').copyWith(
        prefixIcon: _loadingCustomers
            ? const Padding(
                padding: EdgeInsets.only(left: 12, right: 8),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryLight,
                  ),
                ),
              )
            : const Padding(
                padding: EdgeInsets.only(left: 12, right: 6),
                child: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: AppColors.textMid,
                ),
              ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: _customerSearchCtrl.text.isNotEmpty
            ? GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCustomer = null;
                    _customerResults = [];
                    _customerSearchCtrl.clear();
                    _custPhone.clear();
                    _custAddress.clear();
                  });
                  _removeCustomerOverlay();
                  _customerFocusNode.unfocus();
                },
                child: const Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: AppColors.textLight,
                ),
              )
            : const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textMid,
              ),
      ),
      onChanged: (v) {
        setState(() {});
        _onCustomerQueryChanged(v);
        if (v.trim().isNotEmpty) _showCustomerOverlay();
      },
    );
  }

  // ── Stock Badge ────────────────────────────────────────────────────────────
  Widget _stockBadge(int stock) {
    final isLow = stock <= 3;
    final color = isLow ? AppColors.red : AppColors.stockGreen;
    final bgColor = isLow ? const Color(0xFFFFEBEE) : AppColors.stockBg;
    final icon = isLow
        ? Icons.warning_amber_rounded
        : Icons.inventory_2_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            'Stock: $stock',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ── Item Preview Card ──────────────────────────────────────────────────────
  Widget _itemPreviewCard(int i) {
    final item = _items[i];
    if (item.product == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.product!.name,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  item.product!.id,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _previewCell(
                    'Price',
                    '\u20B9 ${item.price.toStringAsFixed(2)}',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _previewCell('Qty', item.qty.toStringAsFixed(0)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _previewCell(
                    'Discount',
                    item.discAmt > 0
                        ? '\u20B9 ${item.discAmt.toStringAsFixed(2)}'
                        : '–',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(child: _previewCell('Tax', '${item.tax}%')),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tax Amt',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMid,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\u20B9 ${item.taxAmt.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMid,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMid,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '\u20B9 ${item.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() {
                    item.dispose();
                    _items.removeAt(i);
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.red.withOpacity(0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: AppColors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          GestureDetector(
            onTap: () => _openInlineEditItem(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: AppColors.primaryLight,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textMid),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ],
    ),
  );

  // ── INLINE Item Form ───────────────────────────────────────────────────────
  Widget _inlineItemForm() {
    final workItem = _activeInlineItem;
    final isEdit = _editingItemIndex >= 0;

    InputDecoration inlineDec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.5),
      ),
    );

    Widget inlineTf(
      TextEditingController c,
      String hint, {
      TextInputType kb = TextInputType.text,
    }) => TextField(
      controller: c,
      keyboardType: kb,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
      decoration: inlineDec(hint),
    );

    Widget productSearchField() {
      return Consumer<TaxTypeProvider>(
        builder: (context, provider, child) {
          final results = provider.productSearchResults;
          final isLoading = provider.productSearchLoading;
          final error = provider.productSearchError;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: _inlineShowProductDropdown
                      ? const BorderRadius.vertical(top: Radius.circular(8))
                      : BorderRadius.circular(8),
                  border: Border.all(
                    color: _inlineShowProductDropdown
                        ? AppColors.primaryLight
                        : AppColors.border,
                    width: _inlineShowProductDropdown ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 12, right: 8),
                      child: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.textMid,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inlineProductSearchCtrl,
                        focusNode: _inlineProductFocusNode,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textDark,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Search product...',
                          hintStyle: TextStyle(
                            color: AppColors.textLight,
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                          filled: false,
                        ),
                        onTap: () {
                          final q = _inlineProductSearchCtrl.text;
                          provider.searchProductsOnline(query: q);
                          setState(() => _inlineShowProductDropdown = true);
                        },
                        onChanged: (v) {
                          provider.searchProductsOnline(query: v);
                          setState(() => _inlineShowProductDropdown = true);
                        },
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (workItem.product != null ||
                            _inlineProductSearchCtrl.text.isNotEmpty) {
                          workItem.product = null;
                          workItem.priceCtrl.clear();
                          workItem.qtyCtrl.text = '1';
                          _inlineProductSearchCtrl.clear();
                          provider.clearProductSearch();
                          setState(() => _inlineShowProductDropdown = false);
                        } else {
                          provider.clearProductSearch();
                          setState(
                            () => _inlineShowProductDropdown =
                                !_inlineShowProductDropdown,
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12, left: 6),
                        child:
                            workItem.product != null ||
                                _inlineProductSearchCtrl.text.isNotEmpty
                            ? const Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: AppColors.textLight,
                              )
                            : AnimatedRotation(
                                turns: _inlineShowProductDropdown ? 0.5 : 0,
                                duration: const Duration(milliseconds: 200),
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: AppColors.textMid,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_inlineShowProductDropdown)
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF0F3),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(8),
                    ),
                    border: Border.all(
                      color: AppColors.primaryLight,
                      width: 1.5,
                    ),
                  ),
                  child: isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primaryLight,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Searching products...',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textLight,
                                ),
                              ),
                            ],
                          ),
                        )
                      : error != null
                      ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            error,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.red,
                            ),
                          ),
                        )
                      : results.isEmpty
                      ? const SizedBox.shrink()
                      : ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(8),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            physics: const ClampingScrollPhysics(),
                            itemCount: results.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: AppColors.border,
                            ),
                            itemBuilder: (_, idx) {
                              final pm = results[idx];
                              final p = ProductData(
                                id: pm.id,
                                name: pm.name,
                                category: pm.category,
                                basePrice: pm.basePrice,
                                stock: pm.stock,
                                tax: pm.tax,
                              );
                              final isSelected = workItem.product?.id == p.id;
                              return InkWell(
                                onTap: () {
                                  _onProductSelected(workItem, p);
                                  _inlineProductSearchCtrl.text = p.name;
                                  _inlineProductFocusNode.unfocus();
                                  provider.clearProductSearch();
                                  setState(
                                    () => _inlineShowProductDropdown = false,
                                  );
                                },
                                child: Container(
                                  color: isSelected
                                      ? AppColors.primaryLight.withOpacity(0.15)
                                      : const Color(0xFFEEF0F3),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? AppColors.primaryLight
                                                    : AppColors.textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${p.category}  •  \u20B9 ${p.basePrice.toStringAsFixed(0)}  •  Stock: ${p.stock}',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.textMid,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: AppColors.primaryLight,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
            ],
          );
        },
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryLight.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withOpacity(0.10),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.add_box_outlined,
                  size: 16,
                  color: AppColors.primaryLight,
                ),
                const SizedBox(width: 8),
                Text(
                  isEdit ? 'Edit Item' : 'New Item',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _cancelInlineForm,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.red.withOpacity(0.2)),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: AppColors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _lbl('Product *'),
                productSearchField(),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _lbl('Price (\u20B9)'),
                          inlineTf(
                            workItem.priceCtrl,
                            '0.00',
                            kb: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _lbl(
                            'Qty',
                            trailing: workItem.product != null
                                ? _stockBadge(workItem.product!.stock)
                                : null,
                          ),
                          inlineTf(
                            workItem.qtyCtrl,
                            '1',
                            kb: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _lbl('Discount'),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 72,
                                  child: DropdownButtonFormField<String>(
                                    value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == workItem.discType || o['value'] == workItem.discType))
                                        ? workItem.discType
                                        : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : workItem.discType),
                                    isExpanded: true,
                                    onChanged: (v) {
                                      if (v != null) {
                                        workItem.discType = v;
                                        setState(() {});
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.arrow_drop_down_rounded,
                                      size: 16,
                                      color: AppColors.textMid,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textDark,
                                    ),
                                    decoration: const InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 12,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                    ),
                                    items: (_discountOptions.isNotEmpty
                                            ? _discountOptions.map((e) => e['label']!).toList()
                                            : ['%', '\u20B9'])
                                        .map(
                                          (e) => DropdownMenuItem(
                                            value: e,
                                            child: Text(
                                              e,
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                              softWrap: false,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 38,
                                  color: AppColors.border,
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: workItem.discCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textDark,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      hintStyle: TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 13,
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 12,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _lbl('Tax (%)'),
                          DropdownButtonFormField<String>(
                            initialValue: workItem.tax,
                            isExpanded: true,
                            onChanged: (v) {
                              workItem.tax = v!;
                              setState(() {});
                            },
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppColors.textMid,
                            ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textDark,
                            ),
                            decoration: inlineDec(''),
                            items: ['0', '5', '12', '18', '28']
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      '$e%',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F6F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tax Amt',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textMid,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '\u20B9 ${workItem.taxAmt.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMid,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.18),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textMid,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '\u20B9 ${workItem.total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: workItem.product == null
                        ? null
                        : _saveInlineItem,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      isEdit ? 'Update Item' : 'Save Item',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primaryLight
                          .withOpacity(0.4),
                      disabledForegroundColor: Colors.white70,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Accordion ──────────────────────────────────────────────────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 6, bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              final willOpen = !_expanded[index];
              setState(() {
                for (int k = 0; k < _expanded.length; k++) {
                  _expanded[k] = false;
                }
                _expanded[index] = willOpen;
              });
              if (index == 1 && willOpen) {
                Future.delayed(const Duration(milliseconds: 50), () {
                  if (mounted) _customerFocusNode.requestFocus();
                });
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textMid,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: body,
            ),
        ],
      ),
    );
  }

  // ── Toggle Tab Bar ─────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final r = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.035,
        vertical: sh * 0.005,
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                _removeCustomerOverlay();
                setState(() => _tab = 1);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(r),
                    bottomLeft: Radius.circular(r),
                  ),
                  border: Border.all(
                    color: _tab == 1
                        ? AppColors.primaryLight
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.list_alt_rounded,
                      size: sw * 0.038,
                      color: _tab == 1 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'VIEW LIST',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        fontWeight: FontWeight.w700,
                        color: _tab == 1 ? Colors.white : AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                _removeCustomerOverlay();
                setState(() => _tab = 0);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 0 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(r),
                    bottomRight: Radius.circular(r),
                  ),
                  border: Border.all(
                    color: _tab == 0
                        ? AppColors.primaryLight
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: sw * 0.038,
                      color: _tab == 0 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'ADD NEW',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        fontWeight: FontWeight.w700,
                        color: _tab == 0 ? Colors.white : AppColors.textMid,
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

  // ── ADD NEW Body ───────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _accordion(
          'Sale Info',
          0,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Type'), _saleTypeDropdown()],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Payment Mode'), _paymentModeDropdown()],
                ),
              ),
              const SizedBox(height: 10),
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Date'), _datePicker(false)],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Due Date'), _datePicker(true)],
                ),
              ),
              const SizedBox(height: 10),
              // ── Tax Type (CGST/SGST vs IGST) ─────────────────────────────────
              _lbl('Tax Type'),
              Consumer<TaxTypeProvider>(
                builder: (context, p, _) {
                  final names = p.taxTypeNames.isNotEmpty
                      ? p.taxTypeNames
                      : ['CGST/SGST', 'IGST', 'None'];
                  final current = names.contains(_taxType)
                      ? _taxType
                      : names.first;
                  return p.isLoading
                      ? _loadingBox()
                      : _dd(current, names, (v) {
                          if (v == null) return;
                          setState(() {
                            _taxType = v;
                            _syncItemsTaxMode();
                          });
                        });
                },
              ),
              const SizedBox(height: 10),
              // ── Tax Mode (Include / Exclude) ──────────────────────────────────
              _lbl('Tax Mode'),
              Consumer<TaxTypeProvider>(
                builder: (context, p, _) {
                  final names = p.taxModeNames.isNotEmpty
                      ? p.taxModeNames
                      : ['Include Tax', 'Exclude Tax'];
                  final current = names.contains(_taxMode)
                      ? _taxMode
                      : names.first;
                  return p.taxModesLoading
                      ? _loadingBox()
                      : _dd(current, names, (v) {
                          if (v == null) return;
                          setState(() {
                            _taxMode = v;
                            _syncItemsTaxMode();
                          });
                        });
                },
              ),
              const SizedBox(height: 10),
              // ── TCS (type:67) ────────────────────────────────────────────────────
              _lbl('TCS'),
              _loadingTcs
                  ? _loadingBox()
                  : _dd(
                      _tcsList.isNotEmpty
                          ? (_tcsList.any((t) => t.id == _selectedTcsId)
                                ? _selectedTcsId!
                                : _tcsList.first.id)
                          : '0',
                      _tcsList.isNotEmpty
                          ? _tcsList.map((t) => t.id).toList()
                          : ['0'],
                      (v) {
                        if (v == null) return;
                        setState(() => _selectedTcsId = v);
                      },
                      labels: _tcsList.isNotEmpty
                          ? _tcsList.map((t) => t.name).toList()
                          : ['NO TCS'],
                    ),
            ],
          ),
        ),

        _accordion(
          'Customer Details',
          1,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Name *'),
              _customerSearchField(),
              const SizedBox(height: 10),
              _lbl('Phone *'),
              _tf(_custPhone, 'Phone number', kb: TextInputType.phone),
              const SizedBox(height: 10),
              _lbl('Address'),
              _tf(_custAddress, 'Address', lines: 2),
              const SizedBox(height: 10),

              _lbl('Reference'),
              _tf(_reference, 'Reference no'),
              const SizedBox(height: 10),
            ],
          ),
        ),

        _accordion(
          'Add Items',
          2,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._items
                  .asMap()
                  .entries
                  .where((e) => e.value.product != null)
                  .map((e) => _itemPreviewCard(e.key)),

              if (_items.any((i) => i.product != null)) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Grand Total',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMid,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '\u20B9 ${_grandTotal.toStringAsFixed(2)}',
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              if (_isInlineFormOpen) _inlineItemForm(),

              if (!_isInlineFormOpen)
                GestureDetector(
                  onTap: _openInlineAddItem,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.06),
                      border: Border.all(color: AppColors.primaryLight),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 17,
                          color: AppColors.primaryLight,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Add Item',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        // ── Payment Details ──────────────────────────────────────────────────
        _accordion(
          'Payment Details',
          3,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Adjustment'),
                    _tf(
                      _adjustment,
                      'Adjustment',
                      kb: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Add / Less'),
                    _tf(
                      _addLess,
                      'Add / Less',
                      kb: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Freight Charges'),
                    _tf(
                      _freightCharges,
                      'Freight Charges',
                      kb: const TextInputType.numberWithOptions(decimal: true),
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Items Delivery'),
                    DropdownButtonFormField<String>(
                      initialValue: _itemsDeliveryOn,
                      isExpanded: true,
                      onChanged: (v) => setState(() => _itemsDeliveryOn = v!),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.textMid,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textDark,
                      ),
                      decoration: _dec(''),
                      items: ['Immediate Delivery On', 'Immediate Delivery Off']
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(
                                e,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── Main Location (type:58) ──────────────────────────────────────
              _lbl('Main Location'),
              _mainLocationDropdown(),

              // const SizedBox(height: 10),
              //
              //
              // _lbl('Cash / NEFT'),
              // _paymentMethodDropdown(),
              const SizedBox(height: 10),

              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Round'),
                    _tf(
                      _round,
                      'Round',
                      kb: TextInputType.number,
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Amount Paid'),
                    _tf(
                      _amtPaid,
                      '0.00',
                      kb: TextInputType.number,
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // _lbl('Discount (\u20B9)'),
              // _tf(_discount, '0.00',
              //     kb: TextInputType.number, onChange: () => setState(() {})),
              // const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _summaryRow(
                      'Grand Total',
                      '\u20B9 ${_finalTotal.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 8),
                    _summaryRow(
                      'Discount',
                      '- \u20B9 ${(double.tryParse(_discount.text) ?? 0).toStringAsFixed(2)}',
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 8),
                    _summaryRow(
                      'Amount Paid',
                      '\u20B9 ${(double.tryParse(_amtPaid.text) ?? 0).toStringAsFixed(2)}',
                      color: AppColors.textMid,
                    ),
                    const Divider(height: 16, color: AppColors.border),
                    _summaryRow(
                      'Amount Due',
                      '\u20B9 ${_amountDue.toStringAsFixed(2)}',
                      bold: true,
                      color: _amountDue > 0 ? Colors.redAccent : Colors.green,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),
        _row2(
          OutlinedButton(
            onPressed: _saveInvoice,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
              side: const BorderSide(color: AppColors.primaryLight),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Save & Print',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          ElevatedButton(
            onPressed: _saveInvoice,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: Consumer<TaxTypeProvider>(
              builder: (context, provider, child) {
                if (provider.isSaving) {
                  return const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  );
                }
                return const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ),
  );

  // ── VIEW LIST ──────────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final provider = Provider.of<TaxTypeProvider>(context);
    final isLoading = provider.salesInvoicesLoading;
    final list = _filtered;

    return Column(
      key: const ValueKey('viewList'),
      children: [
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
            sw * 0.035,
            sh * 0.012,
            sw * 0.035,
            sh * 0.006,
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: sh * 0.045,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(sw * 0.022),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: TextField(
                    textAlignVertical: TextAlignVertical.center,
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(
                      fontSize: sw * 0.033,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search name, invoice no, phone...',
                      hintStyle: TextStyle(
                        color: AppColors.textLight,
                        fontSize: sw * 0.030,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: sw * 0.042,
                        color: AppColors.textLight,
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
                                color: AppColors.textLight,
                              ),
                            )
                          : null,
                      isDense: true,
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 0,
                      ),
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 0,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 0,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => provider.fetchSalesInvoices(
                  fromDate:
                      "${_listFromDate.year}-${_listFromDate.month.toString().padLeft(2, '0')}-${_listFromDate.day.toString().padLeft(2, '0')}",
                  toDate:
                      "${_listToDate.year}-${_listToDate.month.toString().padLeft(2, '0')}-${_listToDate.day.toString().padLeft(2, '0')}",
                ),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 20,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
            sw * 0.035,
            sh * 0.006,
            sw * 0.035,
            sh * 0.012,
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _listFromDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primaryLight,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() {
                        _listFromDate = picked;
                      });
                      provider.fetchSalesInvoices(
                        fromDate:
                            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}",
                        toDate:
                            "${_listToDate.year}-${_listToDate.month.toString().padLeft(2, '0')}-${_listToDate.day.toString().padLeft(2, '0')}",
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.primaryLight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "From: ${_listFromDate.day.toString().padLeft(2, '0')}/${_listFromDate.month.toString().padLeft(2, '0')}/${_listFromDate.year}",
                          style: const TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _listToDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primaryLight,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() {
                        _listToDate = picked;
                      });
                      provider.fetchSalesInvoices(
                        fromDate:
                            "${_listFromDate.year}-${_listFromDate.month.toString().padLeft(2, '0')}-${_listFromDate.day.toString().padLeft(2, '0')}",
                        toDate:
                            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}",
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.primaryLight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "To: ${_listToDate.day.toString().padLeft(2, '0')}/${_listToDate.month.toString().padLeft(2, '0')}/${_listToDate.year}",
                          style: const TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            children: [
              Text(
                '${list.length} invoice${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: sw * 0.030,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Expanded(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryLight,
                  ),
                )
              : provider.salesInvoicesError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      provider.salesInvoicesError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: sw * 0.034,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                )
              : list.isEmpty
              ? Center(
                  child: Text(
                    'No invoices found',
                    style: TextStyle(
                      fontSize: sw * 0.034,
                      color: AppColors.textLight,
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
                  itemBuilder: (_, i) => _InvoiceCard(
                    record: list[i],
                    onTap: () => _openDetail(list[i]),
                    onViewDetails: () => _openDetail(list[i]),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _toggleTabBar(),

            const Divider(height: 0, thickness: 1, color: AppColors.border),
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
//  INVOICE CARD
// =============================================================================
class _InvoiceCard extends StatelessWidget {
  final InvoiceRecord record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;
  const _InvoiceCard({
    required this.record,
    required this.onTap,
    required this.onViewDetails,
  });

  Color get _barColor {
    switch (record.payMode) {
      case 'UPI':
        return const Color(0xFF0F6E56);
      case 'CREDIT':
        return const Color(0xFFA32D2D);
      case 'CARD':
        return const Color(0xFF185FA5);
      default:
        return const Color(0xFF3B6D11);
    }
  }

  String _fmtAmt(double amt) {
    final intPart = amt.toStringAsFixed(0);
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0))
        result = ',$result';
      result = intPart[i] + result;
      count++;
    }
    return '\u20B9 $result';
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final radius = sw * 0.030;

    final roundVal = double.tryParse(record.round) ?? 0.0;
    final adjustVal = double.tryParse(record.adjustAmt) ?? 0.0;

    final calcItemsTotal = record.items.fold(0.0, (s, i) {
      final double priceVal = double.tryParse(i['price'] ?? '0') ?? 0;
      final double qtyVal = double.tryParse(i['qty'] ?? '1') ?? 1;
      final double discVal = double.tryParse(i['disc']?.toString() ?? i['dis']?.toString() ?? '0') ?? 0;
      final double cgstVal = double.tryParse(i['cgst'] ?? '') ?? 0;
      final double sgstVal = double.tryParse(i['sgst'] ?? '') ?? 0;
      final double igstVal = double.tryParse(i['igst'] ?? '') ?? 0;
      final double taxAmtVal = cgstVal + sgstVal + igstVal;
      final double afterDisc = priceVal * qtyVal - discVal;
      return s + (record.isIncludeTax ? afterDisc : (afterDisc + taxAmtVal));
    });

    final double computedGrandTotal = (calcItemsTotal > 0 || record.items.isNotEmpty) ? (calcItemsTotal + adjustVal + roundVal) : record.total;
    final double amtPaidVal = double.tryParse(record.amtPaid) ?? 0.0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accent bar
                Container(width: sw * 0.012, color: _barColor),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: sw * 0.030),
                    child: Row(
                      children: [
                        // Main content
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Customer name
                                Text(
                                  record.customerName,
                                  style: TextStyle(
                                    fontSize: sw * 0.034,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: sh * 0.005),
                                // Invoice No + Phone
                                Wrap(
                                  spacing: sw * 0.012,
                                  runSpacing: sh * 0.004,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: sw * 0.012,
                                        vertical: sw * 0.007,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(
                                          0.07,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          sw * 0.012,
                                        ),
                                        border: Border.all(
                                          color: AppColors.primary.withOpacity(
                                            0.18,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        record.invoiceNo,
                                        style: TextStyle(
                                          fontSize: sw * 0.028,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryLight,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                    if (record.phone.isNotEmpty &&
                                        record.phone != 'null')
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: sw * 0.012,
                                          vertical: sw * 0.007,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.cyan.withOpacity(
                                            0.08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            sw * 0.012,
                                          ),
                                        ),
                                        child: Text(
                                          record.phone,
                                          style: TextStyle(
                                            fontSize: sw * 0.027,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.cyan,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                SizedBox(height: sh * 0.004),
                                // Ref + Date
                                Wrap(
                                  spacing: sw * 0.012,
                                  children: [
                                    if (record.reference.isNotEmpty &&
                                        record.reference != 'null')
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: sw * 0.012,
                                          vertical: sw * 0.005,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withOpacity(
                                            0.04,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            sw * 0.012,
                                          ),
                                        ),
                                        child: Text(
                                          'Ref: ${record.reference}',
                                          style: TextStyle(
                                            fontSize: sw * 0.025,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMid,
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: sw * 0.012,
                                        vertical: sw * 0.005,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.green.withOpacity(
                                          0.07,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          sw * 0.012,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            size: sw * 0.026,
                                            color: AppColors.green,
                                          ),
                                          SizedBox(width: sw * 0.006),
                                          Text(
                                            record.date,
                                            style: TextStyle(
                                              fontSize: sw * 0.025,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Right side — total + payment mode badge + chevron
                        Padding(
                          padding: EdgeInsets.only(right: sw * 0.030),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Paid: \u20B9 ${amtPaidVal.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: sw * 0.036,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(height: sh * 0.002),
                              Text(
                                'Total: ${_fmtAmt(computedGrandTotal)}',
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid,
                                ),
                              ),
                              SizedBox(height: sh * 0.002),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: sw * 0.014,
                                  vertical: sw * 0.004,
                                ),
                                decoration: BoxDecoration(
                                  color: _barColor.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(
                                    sw * 0.012,
                                  ),
                                  border: Border.all(
                                    color: _barColor.withOpacity(0.25),
                                  ),
                                ),
                                child: Text(
                                  record.payMode,
                                  style: TextStyle(
                                    fontSize: sw * 0.026,
                                    fontWeight: FontWeight.w700,
                                    color: _barColor,
                                  ),
                                ),
                              ),
                              SizedBox(height: sh * 0.004),
                              GestureDetector(
                                onTap: onViewDetails,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'View Details',
                                      style: TextStyle(
                                        fontSize: sw * 0.025,
                                        color: AppColors.primaryLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(width: sw * 0.010),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: sw * 0.038,
                                      color: AppColors.primaryLight,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}

// =============================================================================
//  INVOICE DETAIL SHEET
// =============================================================================
class _InvoiceDetailSheet extends StatelessWidget {
  final InvoiceRecord record;
  const _InvoiceDetailSheet({required this.record});

  Color get _modeColor {
    switch (record.payMode) {
      case 'UPI':
        return const Color(0xFF0F6E56);
      case 'CREDIT':
        return const Color(0xFFA32D2D);
      case 'CARD':
        return const Color(0xFF185FA5);
      default:
        return const Color(0xFF3B6D11);
    }
  }

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textMid,
        letterSpacing: 0.8,
      ),
    ),
  );

  Widget _infoRow(String label, String value, {bool accent = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMid),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: accent ? AppColors.primaryLight : AppColors.textDark,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) _divider(),
          rows[i],
        ],
      ],
    ),
  );

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0))
        result = ',$result';
      result = intPart[i] + result;
      count++;
    }
    return '$result.${parts[1]}';
  }

  Widget _actionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final sw = MediaQuery.of(context).size.width;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: sw * 0.030),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.30)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: sw * 0.042, color: color),
              SizedBox(width: sw * 0.018),
              Text(
                label,
                style: TextStyle(
                  fontSize: sw * 0.031,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemDetailCard(Map<String, String> item, int index) {
    final pid = item['pid'] ?? '';
    final nameFromMap = (item['pname'] ?? item['product_name'] ?? item['item_name'] ?? item['name'] ?? '').trim();
    final productName = (nameFromMap.isNotEmpty && nameFromMap != 'null' && nameFromMap != pid)
        ? nameFromMap
        : kProducts
              .firstWhere(
                (p) =>
                    p.id.replaceAll(RegExp(r'[^0-9]'), '') == pid ||
                    p.id == pid,
                orElse: () => ProductData(
                  id: pid,
                  name: 'Product #$pid',
                  category: '',
                  basePrice: 0,
                  stock: 0,
                  tax: 0,
                ),
              )
              .name;

    final price = item['price'] ?? '0';
    final qty = item['qty'] ?? '1';
    final disc = item['disc'] ?? '0';
    final dis = item['dis'] ?? '0';
    final taxPer = item['tax_per'] ?? item['tax'] ?? '0';
    final total = item['total'] ?? '0';
    final taxable = item['taxable'] ?? '';
    final cgst = item['cgst'] ?? '';
    final sgst = item['sgst'] ?? '';
    final igst = item['igst'] ?? '';

    final cgstVal = double.tryParse(cgst) ?? 0;
    final sgstVal = double.tryParse(sgst) ?? 0;
    final igstVal = double.tryParse(igst) ?? 0;
    final double priceVal = double.tryParse(price) ?? 0;
    final double qtyVal = double.tryParse(qty) ?? 1;
    final double subtotal = priceVal * qtyVal;
    final double taxableVal = double.tryParse(taxable) ?? 0;

    double discVal =
        double.tryParse(disc.isNotEmpty && disc != '0' ? disc : dis) ?? 0;

    final taxAmt = cgstVal + sgstVal + igstVal;
    final isCgst = cgstVal > 0 || sgstVal > 0;

    final double afterDisc = subtotal - discVal;
    final double taxPctVal = double.tryParse(taxPer) ?? 0;
    final double baseTaxable = record.isIncludeTax
        ? (taxPctVal > 0 ? double.parse((afterDisc / (1 + taxPctVal / 100)).toStringAsFixed(2)) : afterDisc)
        : afterDisc;

    double calculatedTotal = record.isIncludeTax
        ? double.parse(afterDisc.toStringAsFixed(2))
        : double.parse((afterDisc + taxAmt).toStringAsFixed(2));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                if (pid.isNotEmpty)
                  Text(
                    '#$pid',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textLight,
                    ),
                  ),
              ],
            ),
          ),

          // Price / Qty / Tax%
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _itemCell('Price', '\u20B9 $price')),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(child: _itemCell('Qty', qty)),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(child: _itemCell('Tax %', '$taxPer%')),
              ],
            ),
          ),

          // Taxable / Tax Amount
          if (taxable.isNotEmpty) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: _itemCell('Taxable Amt', '\u20B9 ${baseTaxable.toStringAsFixed(2)}')),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: _itemCell(
                      'Tax Amt',
                      '\u20B9 ${taxAmt.toStringAsFixed(2)}',
                    ),
                  ),
                ],
              ),
            ),
          ],

          // CGST + SGST or IGST
          if (isCgst) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _itemCell(
                      'CGST',
                      '\u20B9 ${cgstVal.toStringAsFixed(2)}',
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: _itemCell(
                      'SGST',
                      '\u20B9 ${sgstVal.toStringAsFixed(2)}',
                    ),
                  ),
                ],
              ),
            ),
          ] else if (!isCgst && igstVal > 0) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _itemCell('IGST', '\u20B9 ${igstVal.toStringAsFixed(2)}'),
          ],

          // Discount
          if (discVal > 0) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  const Icon(
                    Icons.discount_outlined,
                    size: 13,
                    color: AppColors.textMid,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Discount: \u20B9 ${discVal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMid,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Line Total
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                const Text(
                  'Line Total',
                  style: TextStyle(fontSize: 11, color: AppColors.textMid),
                ),
                const Spacer(),
                Text(
                  '\u20B9 ${calculatedTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemCell(String label, String value, {bool accent = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.textLight),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent ? AppColors.primary : AppColors.textDark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final roundVal = double.tryParse(record.round) ?? 0.0;
    final adjustVal = double.tryParse(record.adjustAmt) ?? 0.0;
    final discount = double.tryParse(record.discount) ?? 0.0;
    final amtPaid = double.tryParse(record.amtPaid) ?? 0.0;

    final calcItemsTotal = record.items.fold(0.0, (s, i) {
      final double priceVal = double.tryParse(i['price'] ?? '0') ?? 0;
      final double qtyVal = double.tryParse(i['qty'] ?? '1') ?? 1;
      final double discVal = double.tryParse(i['disc']?.toString() ?? i['dis']?.toString() ?? '0') ?? 0;
      final double cgstVal = double.tryParse(i['cgst'] ?? '') ?? 0;
      final double sgstVal = double.tryParse(i['sgst'] ?? '') ?? 0;
      final double igstVal = double.tryParse(i['igst'] ?? '') ?? 0;
      final double taxAmtVal = cgstVal + sgstVal + igstVal;
      final double afterDisc = priceVal * qtyVal - discVal;
      return s + (record.isIncludeTax ? afterDisc : (afterDisc + taxAmtVal));
    });
    final grandTotal = (calcItemsTotal > 0 || record.items.isNotEmpty) ? (calcItemsTotal + adjustVal + roundVal) : record.total;
    final calcAmtDue = grandTotal - discount - amtPaid;
    final amtDue = calcAmtDue > 0 ? calcAmtDue : 0.0;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#${record.id}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.invoiceNo,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\u20B9 ${_fmtAmt(grandTotal)}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _modeColor.withOpacity(0.30),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                record.payMode,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),

            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children: [
                  _sectionLabel('SALE INFO'),
                  _infoBox([
                    _infoRow('Invoice No', record.invoiceNo, accent: true),
                    _infoRow('Type', record.type),
                    _infoRow('Date', record.date),
                    _infoRow('Due Date', record.dueDate),
                    _infoRow('Payment Mode', record.payMode),
                    // if (record.empCode.isNotEmpty)
                    //   _infoRow('Employee Code', record.empCode),
                  ]),

                  _sectionLabel('CUSTOMER DETAILS'),
                  _infoBox([
                    _infoRow('Customer ID', '#${record.id}', accent: true),
                    _infoRow('Customer Name', record.customerName),
                    _infoRow('Phone Number', record.phone, accent: true),
                    if (record.address.isNotEmpty)
                      _infoRow('Address', record.address),
                    if (record.gstin.isNotEmpty)
                      _infoRow('GSTIN', record.gstin),
                    if (record.reference.isNotEmpty)
                      _infoRow('Reference', record.reference),
                  ]),

                  _sectionLabel(
                    record.items.isNotEmpty
                        ? 'ITEMS (${record.items.length})'
                        : 'ITEMS',
                  ),
                  if (record.items.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 18,
                            color: AppColors.textLight,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'No items recorded for this invoice',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...record.items.asMap().entries.map(
                      (e) => _itemDetailCard(e.value, e.key),
                    ),

                  if (record.items.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.12),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Text(
                            'Items Total',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMid,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '\u20B9 ${_fmtAmt(record.items.fold(0.0, (s, i) {
                              final double priceVal = double.tryParse(i['price'] ?? '0') ?? 0;
                              final double qtyVal = double.tryParse(i['qty'] ?? '1') ?? 1;
                              final double discVal = double.tryParse(i['disc']?.toString() ?? i['dis']?.toString() ?? '0') ?? 0;
                              final double cgstVal = double.tryParse(i['cgst'] ?? '') ?? 0;
                              final double sgstVal = double.tryParse(i['sgst'] ?? '') ?? 0;
                              final double igstVal = double.tryParse(i['igst'] ?? '') ?? 0;
                              final double taxAmtVal = cgstVal + sgstVal + igstVal;
                              final double afterDisc = priceVal * qtyVal - discVal;
                              if (record.isIncludeTax) {
                                return s + afterDisc;
                              } else {
                                return s + afterDisc + taxAmtVal;
                              }
                            }))}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  _sectionLabel('PAYMENT SUMMARY'),
                  _infoBox([
                    _infoRow('Grand Total', '\u20B9 ${_fmtAmt(grandTotal)}'),
                    if (discount > 0)
                      _infoRow(
                        'Discount',
                        '- \u20B9 ${discount.toStringAsFixed(2)}',
                        accent: true,
                      ),
                    if (adjustVal != 0)
                      _infoRow(
                        'Adjustment/Freight',
                        '\u20B9 ${adjustVal.toStringAsFixed(2)}',
                      ),
                    if (roundVal != 0)
                      _infoRow(
                        'Round Off',
                        '\u20B9 ${roundVal.toStringAsFixed(2)}',
                      ),
                    _infoRow(
                      'Amount Paid',
                      '\u20B9 ${amtPaid.toStringAsFixed(2)}',
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: amtDue > 0
                          ? const Color(0xFFFFEBEE)
                          : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: amtDue > 0
                            ? Colors.redAccent.withOpacity(0.3)
                            : AppColors.green.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          amtDue > 0
                              ? Icons.pending_actions_rounded
                              : Icons.check_circle_rounded,
                          size: 20,
                          color: amtDue > 0
                              ? Colors.redAccent
                              : AppColors.green,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Amount Due',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMid,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '\u20B9 ${_fmtAmt(amtDue.abs())}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: amtDue > 0
                                ? Colors.redAccent
                                : AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _actionButton(
                        context: context,
                        icon: Icons.download_rounded,
                        label: 'Download',
                        color: AppColors.primaryLight,
                        bgColor: const Color(0xFFE3F2FD),
                        onTap: () => _downloadAndOpenInvoice(context, record),
                      ),
                      const SizedBox(width: 12),
                      _actionButton(
                        context: context,
                        icon: Icons.share_rounded,
                        label: 'Share',
                        color: Colors.white,
                        bgColor: AppColors.primaryLight,
                        onTap: () => _shareInvoice(context, record),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _shareInvoice(BuildContext context, InvoiceRecord record) {
    if (record.printUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Print URL not available'),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Share.share(
      'Sales Invoice No: ${record.invoiceNo}\nView details here: ${record.printUrl}',
      subject: 'Sales Invoice ${record.invoiceNo}',
    );
  }

  void _downloadAndOpenInvoice(BuildContext context, InvoiceRecord record) {
    if (record.printUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Print URL not available'),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PDFViewerScreen(url: record.printUrl, title: record.invoiceNo),
      ),
    );
  }
}
