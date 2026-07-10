import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class PoTaxTypeModel {
  final int id;
  final String name;
  const PoTaxTypeModel({required this.id, required this.name});

  factory PoTaxTypeModel.fromJson(Map<String, dynamic> json) => PoTaxTypeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class PoTaxModeModel {
  final int id;
  final String name;
  const PoTaxModeModel({required this.id, required this.name});

  factory PoTaxModeModel.fromJson(Map<String, dynamic> json) => PoTaxModeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TCS MODEL  (type 67)
// ─────────────────────────────────────────────────────────────────────────────
class PoTcsModel {
  final String id;
  final String name;
  const PoTcsModel({required this.id, required this.name});

  factory PoTcsModel.fromJson(Map<String, dynamic> json) =>
      PoTcsModel(id: json['id'].toString(), name: json['name'].toString());
}

// ─────────────────────────────────────────────────────────────────────────────
//  BILL TYPE MODEL  (type 48)
// ─────────────────────────────────────────────────────────────────────────────
class PoBillTypeModel {
  final String id;
  final String name;
  const PoBillTypeModel({required this.id, required this.name});

  factory PoBillTypeModel.fromJson(Map<String, dynamic> json) =>
      PoBillTypeModel(
        id: json['id'].toString(),
        name: json['name']?.toString() ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SUPPLIER MODEL  (type 73)
// ─────────────────────────────────────────────────────────────────────────────
class PoSupplierModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const PoSupplierModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory PoSupplierModel.fromJson(Map<String, dynamic> json) =>
      PoSupplierModel(
        id: json['id'].toString(),
        name: json['name']?.toString() ?? '',
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47)
// ─────────────────────────────────────────────────────────────────────────────
class PoProductModel {
  final int id;
  final String name;
  final int tax;
  final double price;
  final int stock;

  const PoProductModel({
    required this.id,
    required this.name,
    required this.tax,
    required this.price,
    required this.stock,
  });

  factory PoProductModel.fromJson(Map<String, dynamic> json) {
    final pStr = [json['pprice'], json['purchase_price'], json['price'], json['sprice'], json['sales_price']]
        .firstWhere((e) => e != null && e.toString().trim().isNotEmpty && e.toString().trim() != '0' && e.toString().trim() != '0.00' && e.toString().trim() != '0.0', orElse: () => '0');
    return PoProductModel(
      id: int.tryParse((json['id'] ?? '').toString()) ?? 0,
      name: (json['name'] ?? json['pname'] ?? '').toString(),
      tax: int.tryParse(json['tax']?.toString() ?? '0') ?? 0,
      price: double.tryParse(pStr.toString()) ?? 0.0,
      stock: int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
    );
  }

  // Required for DropdownButtonFormField to match the selected value
  @override
  bool operator ==(Object other) => other is PoProductModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE PO RESPONSE MODEL  (type 64)
// ─────────────────────────────────────────────────────────────────────────────
class SavePoResponseModel {
  final bool success;
  final String message;
  final int? lastId;

  const SavePoResponseModel({
    required this.success,
    required this.message,
    this.lastId,
  });

  factory SavePoResponseModel.fromJson(Map<String, dynamic> json) =>
      SavePoResponseModel(
        success: json['status']?.toString() == 'success',
        message: json['message']?.toString() ?? '',
        lastId: int.tryParse(json['last_id']?.toString() ?? ''),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PURCHASE ORDER PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class PurchaseOrderProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type State (type 46) ───────────────────────────────────────────────
  List<PoTaxTypeModel> _taxTypes = [];
  bool _taxTypesLoading = false;
  String? _taxTypesError;

  List<PoTaxTypeModel> get taxTypes => _taxTypes;
  bool get taxTypesLoading => _taxTypesLoading;
  String? get taxTypesError => _taxTypesError;
  List<String> get taxTypeNames =>
      _taxTypes.map<String>((t) => t.name).toList();

  // ── Tax Mode State (type 55) ───────────────────────────────────────────────
  List<PoTaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  String? _taxModesError;

  List<PoTaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;
  String? get taxModesError => _taxModesError;
  List<String> get taxModeNames =>
      _taxModes.map<String>((t) => t.name).toList();

  // ── Bill Type State (type 48) ──────────────────────────────────────────────
  List<PoBillTypeModel> _billTypes = [];
  bool _billTypesLoading = false;
  String? _billTypesError;

  List<PoBillTypeModel> get billTypes => _billTypes;
  bool get billTypesLoading => _billTypesLoading;
  String? get billTypesError => _billTypesError;
  List<String> get billTypeNames =>
      _billTypes.map<String>((b) => b.name).toList();

  // ── TCS State (type 67) ───────────────────────────────────────────────────
  List<PoTcsModel> _tcsList = [];
  bool _tcsLoading = false;
  String? _tcsError;

  List<PoTcsModel> get tcsList => _tcsList;
  bool get tcsLoading => _tcsLoading;
  String? get tcsError => _tcsError;
  List<String> get tcsNames => _tcsList.map<String>((t) => t.name).toList();

  // ── Supplier State (type 73) ───────────────────────────────────────────────
  List<PoSupplierModel> _suppliers = [];
  bool _suppliersLoading = false;
  String? _suppliersError;
  Timer? _debounce;

  List<PoSupplierModel> get suppliers => _suppliers;
  bool get suppliersLoading => _suppliersLoading;
  String? get suppliersError => _suppliersError;

  // ── Product State (type 47) ────────────────────────────────────────────────
  List<PoProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;
  Timer? _productDebounce;

  List<PoProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  // ── Product Search State (type 57) ──────────────────────────────────────────
  List<PoProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;
  List<PoProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;

  // ── Save PO State (type 64) ────────────────────────────────────────────────
  bool _savePoLoading = false;
  String? _savePoError;
  SavePoResponseModel? _savePoResponse;

  bool get savePoLoading => _savePoLoading;
  String? get savePoError => _savePoError;
  SavePoResponseModel? get savePoResponse => _savePoResponse;

  // ── Fetch Tax Types (type 46) ──────────────────────────────────────────────
  Future<void> fetchTaxTypes() async {
    if (_taxTypesLoading) return;
    _taxTypesLoading = true;
    _taxTypesError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '46',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] TAX TYPE API REQUEST (type 46)          │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxTypes = data
              .map((e) => PoTaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxTypesError = null;
          debugPrint(
            '✅ [PO] Tax types loaded: ${_taxTypes.map((t) => t.name).toList()}',
          );
        } else {
          _taxTypesError = json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [PO] Tax types API error: $_taxTypesError');
        }
      } else {
        _taxTypesError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _taxTypesError = 'No internet connection';
    } on TimeoutException {
      _taxTypesError = 'Request timed out';
    } catch (e) {
      _taxTypesError = 'Error: $e';
    } finally {
      _taxTypesLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Tax Modes (type 55) ──────────────────────────────────────────────
  Future<void> fetchTaxModes() async {
    if (_taxModesLoading) return;
    _taxModesLoading = true;
    _taxModesError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '55',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] TAX MODE API REQUEST (type 55)          │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] TAX MODE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxModes = data
              .map((e) => PoTaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxModesError = null;
          debugPrint(
            '✅ [PO] Tax modes loaded: ${_taxModes.map((t) => t.name).toList()}',
          );
        } else {
          _taxModesError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _taxModesError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _taxModesError = 'No internet connection';
    } on TimeoutException {
      _taxModesError = 'Request timed out';
    } catch (e) {
      _taxModesError = 'Error: $e';
    } finally {
      _taxModesLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Bill Types (type 48) ─────────────────────────────────────────────
  Future<void> fetchBillTypes() async {
    if (_billTypesLoading) return;
    _billTypesLoading = true;
    _billTypesError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '48',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] BILL TYPE API REQUEST (type 48)         │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] BILL TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _billTypes = data
              .map((e) => PoBillTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _billTypesError = null;
          debugPrint(
            '✅ [PO] Bill types loaded: ${_billTypes.map((b) => b.name).toList()}',
          );
        } else {
          _billTypesError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _billTypesError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _billTypesError = 'No internet connection';
    } on TimeoutException {
      _billTypesError = 'Request timed out';
    } catch (e) {
      _billTypesError = 'Error: $e';
    } finally {
      _billTypesLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch TCS (type 67) ────────────────────────────────────────────────────
  Future<void> fetchTcs() async {
    if (_tcsLoading) return;
    _tcsLoading = true;
    _tcsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '67',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] TCS API REQUEST (type 67)               │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] TCS RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _tcsList = data
              .map((e) => PoTcsModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _tcsError = null;
          debugPrint(
            '✅ [PO] TCS loaded: ${_tcsList.map((t) => t.name).toList()}',
          );
        } else {
          _tcsError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _tcsError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _tcsError = 'No internet connection';
    } on TimeoutException {
      _tcsError = 'Request timed out';
    } catch (e) {
      _tcsError = 'Error: $e';
    } finally {
      _tcsLoading = false;
      notifyListeners();
    }
  }

  // ── Search Suppliers — debounced (type 73) ─────────────────────────────────
  void searchSuppliers(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      clearSuppliers();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _fetchSuppliers(query.trim());
    });
  }

  Future<void> _fetchSuppliers(String query) async {
    _suppliersLoading = true;
    _suppliersError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '73',
        'uid': uid,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'search': query,
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] SUPPLIER SEARCH REQUEST (type 73)       │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] SUPPLIER RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _suppliers = data
              .map((e) => PoSupplierModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _suppliersError = null;
          debugPrint(
            '✅ [PO] Suppliers loaded: ${_suppliers.map((s) => s.name).toList()}',
          );
        } else {
          _suppliersError = json['message']?.toString() ?? 'API returned error';
          _suppliers = [];
        }
      } else {
        _suppliersError = 'Server error: ${response.statusCode}';
        _suppliers = [];
      }
    } on SocketException {
      _suppliersError = 'No internet connection';
      _suppliers = [];
    } on TimeoutException {
      _suppliersError = 'Request timed out';
      _suppliers = [];
    } catch (e) {
      _suppliersError = 'Error: $e';
      _suppliers = [];
    } finally {
      _suppliersLoading = false;
      notifyListeners();
    }
  }

  // ── Clear Suppliers ────────────────────────────────────────────────────────
  void clearSuppliers() {
    _debounce?.cancel();
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    notifyListeners();
  }

  // ── Search Products — debounced (type 47) ─────────────────────────────────
  void searchProducts(String query) {
    _productDebounce?.cancel();
    if (query.trim().isEmpty) {
      clearProducts();
      return;
    }
    _productDebounce = Timer(const Duration(milliseconds: 350), () {
      _fetchProducts(query.trim());
    });
  }

  // ── Fetch ALL Products — no query filter (type 47) ────────────────────────
  Future<void> fetchAllProducts() async {
    _productDebounce?.cancel();
    await _fetchProducts('');
  }

  // ── Internal fetch (type 47) ───────────────────────────────────────────────
  Future<void> _fetchProducts(String query) async {
    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();

      final body = {
        'cid': cid.toString(),
        'type': '47',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] PRODUCT REQUEST (type 47)               │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] PRODUCT RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];

          // Deduplicate by name (keep first occurrence)
          final seen = <String>{};
          final allList = data
              .map((e) => PoProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          final deduped = allList
              .where((p) => seen.add(p.name.trim()))
              .toList();

          // Client-side filter — empty query keeps all products
          if (query.isEmpty) {
            _products = deduped;
          } else {
            final q = query.toLowerCase();
            _products = deduped
                .where((p) => p.name.toLowerCase().contains(q))
                .toList();
          }

          _productsError = null;
          debugPrint(
            '✅ [PO] Products loaded: ${_products.length} items'
            '${query.isEmpty ? '' : ' for "$query"'}',
          );
        } else {
          _productsError = json['message']?.toString() ?? 'API returned error';
          _products = [];
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
        _products = [];
      }
    } on SocketException {
      _productsError = 'No internet connection';
      _products = [];
    } on TimeoutException {
      _productsError = 'Request timed out';
      _products = [];
    } catch (e) {
      _productsError = 'Error: $e';
      _products = [];
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Clear Products ─────────────────────────────────────────────────────────
  void clearProducts() {
    _productDebounce?.cancel();
    _products = [];
    _productsLoading = false;
    _productsError = null;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  ONLINE PRODUCT SEARCH  (type 57)
  // ════════════════════════════════════════════════════════════════════════════
  Future<void> searchProductsOnline({required String query}) async {
    final q = query.trim();
    if (q.isEmpty) {
      _productSearchResults = [];
      _productSearchLoading = false;
      _productSearchError = null;
      notifyListeners();
      return;
    }

    _productSearchLoading = true;
    _productSearchError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '57',
        'device_id': deviceId,
        'search': q,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────┐');
      debugPrint('│ [PO] PRODUCT SEARCH API REQUEST (57) │');
      debugPrint('├──────────────────────────────────────┤');
      debugPrint('│ URL    : $_baseUrl');
      debugPrint('│ Body   : $body');
      debugPrint('└──────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PO] PRODUCT SEARCH RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _productSearchResults = data
              .map((e) => PoProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint(
            '✅ [PO] Product search results: ${_productSearchResults.length}',
          );
        } else {
          _productSearchResults = [];
          _productSearchError = json['message']?.toString() ?? 'No results';
          debugPrint('❌ [PO] Product search API error: $_productSearchError');
        }
      } else {
        _productSearchResults = [];
        _productSearchError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [PO] Product search HTTP error: ${response.statusCode}');
      }
    } on SocketException {
      _productSearchResults = [];
      _productSearchError = 'No internet connection';
    } on TimeoutException {
      _productSearchResults = [];
      _productSearchError = 'Request timed out';
    } catch (e) {
      _productSearchResults = [];
      _productSearchError = 'Error: $e';
      debugPrint('❌ [PO] Product search exception: $e');
    } finally {
      _productSearchLoading = false;
      notifyListeners();
    }
  }

  void clearProductSearch() {
    _productSearchResults = [];
    _productSearchLoading = false;
    _productSearchError = null;
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  SAVE PURCHASE ORDER  (type 64)
  //
  //  Required params:
  //    cid, type:64, cus_id (supplier id), name, mobile, address,
  //    date (dd-mm-yyyy), type1 (bill type id), refr, mtax (tax mode id),
  //    mtax_type (tax type id), round, totalaftertax, taxtotal,
  //    amountpa (amount paid), amountdu (amount due), Discount, pay_type,
  //    pay_acc, sdtype:0, stock_loc, data (JSON array of items)
  //
  //  Each item in data array:
  //    pid, pname, price, qty, disc, tax_per, tax, total
  // ══════════════════════════════════════════════════════════════════════════
  Future<SavePoResponseModel?> savePurchaseOrder({
    required String supplierId,
    required String supplierName,
    required String supplierMobile,
    required String supplierAddress,
    required String date, // dd-mm-yyyy
    required String billTypeId, // type1
    required String refInvoice, // refr
    required String taxModeId, // mtax
    required String taxTypeId, // mtax_type
    required double roundOff, // round
    required double totalAfterTax, // totalaftertax
    required double taxTotal, // taxtotal
    required double amountPaid, // amountpa
    required double amountDue, // amountdu
    required double discount, // Discount
    required double freight, // freight
    required double other, // other
    required String payType, // pay_type
    required String payAcc, // pay_acc
    required String stockLoc, // stock_loc
    required List<Map<String, dynamic>> items, // data JSON array
  }) async {
    _savePoLoading = true;
    _savePoError = null;
    _savePoResponse = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();

      final body = {
        'cid': cid.toString(),
        'type': '64',
        'cus_id': supplierId,
        'name': supplierName,
        'mobile': supplierMobile,
        'address': supplierAddress,
        'date': date,
        'type1': billTypeId,
        'refr': refInvoice,
        'mtax': taxModeId,
        'mtax_type': taxTypeId,
        'round': roundOff.toStringAsFixed(2),
        'totalaftertax': totalAfterTax.toStringAsFixed(2),
        'taxtotal': taxTotal.toStringAsFixed(2),
        'amountpa': amountPaid.toStringAsFixed(2),
        'amountdu': amountDue.toStringAsFixed(2),
        'Discount': discount.toStringAsFixed(2),
        'freight': freight.toStringAsFixed(2),
        'other': other.toStringAsFixed(2),
        'pay_type': payType,
        'pay_acc': payAcc,
        'sdtype': '0',
        'stock_loc': stockLoc,
        'data': jsonEncode(items),
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO] SAVE PURCHASE ORDER REQUEST (type 64)   │');
      debugPrint('├──────────────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 30));

      debugPrint(
        '[PO] SAVE PO RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final result = SavePoResponseModel.fromJson(json);

        if (result.success) {
          _savePoResponse = result;
          _savePoError = null;
          debugPrint('✅ [PO] Purchase order saved. ID: ${result.lastId}');
        } else {
          _savePoError = result.message.isNotEmpty
              ? result.message
              : 'Failed to save purchase order';
          debugPrint('❌ [PO] Save PO failed: $_savePoError');
        }
        return result;
      } else {
        _savePoError = 'Server error: ${response.statusCode}';
        return null;
      }
    } on SocketException {
      _savePoError = 'No internet connection';
      return null;
    } on TimeoutException {
      _savePoError = 'Request timed out';
      return null;
    } catch (e) {
      _savePoError = 'Error: $e';
      return null;
    } finally {
      _savePoLoading = false;
      notifyListeners();
    }
  }

  // ── Clear Save PO state ────────────────────────────────────────────────────
  void clearSavePo() {
    _savePoLoading = false;
    _savePoError = null;
    _savePoResponse = null;
    notifyListeners();
  }

  // ── Lookup Helpers ─────────────────────────────────────────────────────────
  PoTaxTypeModel? getTaxTypeByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;
  PoTaxTypeModel? getTaxTypeById(int id) =>
      _taxTypes.where((t) => t.id == id).firstOrNull;
  PoTaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;
  PoTaxModeModel? getTaxModeById(int id) =>
      _taxModes.where((t) => t.id == id).firstOrNull;
  PoTcsModel? getTcsByName(String name) =>
      _tcsList.where((t) => t.name == name).firstOrNull;
  PoTcsModel? getTcsById(String id) =>
      _tcsList.where((t) => t.id == id).firstOrNull;
  PoSupplierModel? getSupplierByName(String name) =>
      _suppliers.where((s) => s.name == name).firstOrNull;
  PoSupplierModel? getSupplierById(String id) =>
      _suppliers.where((s) => s.id == id).firstOrNull;
  PoBillTypeModel? getBillTypeByName(String name) =>
      _billTypes.where((b) => b.name == name).firstOrNull;
  PoBillTypeModel? getBillTypeById(String id) =>
      _billTypes.where((b) => b.id == id).firstOrNull;
  PoProductModel? getProductById(int id) =>
      _products.where((p) => p.id == id).firstOrNull;

  // ── Full Reset ─────────────────────────────────────────────────────────────
  void reset() {
    _debounce?.cancel();
    _productDebounce?.cancel();
    _taxTypes = [];
    _taxTypesLoading = false;
    _taxTypesError = null;
    _taxModes = [];
    _taxModesLoading = false;
    _taxModesError = null;
    _billTypes = [];
    _billTypesLoading = false;
    _billTypesError = null;
    _tcsList = [];
    _tcsLoading = false;
    _tcsError = null;
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    _products = [];
    _productsLoading = false;
    _productsError = null;
    _savePoLoading = false;
    _savePoError = null;
    _savePoResponse = null;
    notifyListeners();
  }
}
