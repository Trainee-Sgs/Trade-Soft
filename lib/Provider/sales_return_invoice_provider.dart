import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnTaxTypeModel {
  final int    id;
  final String value;
  final String name;

  const SalesReturnTaxTypeModel({
    required this.id,
    required this.value,
    required this.name,
  });

  factory SalesReturnTaxTypeModel.fromJson(Map<String, dynamic> json) =>
      SalesReturnTaxTypeModel(
        id:    int.tryParse(json['id'].toString()) ?? 0,
        value: json['value']?.toString() ?? '',
        name:  json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnTaxModeModel {
  final int    id;
  final String name;

  const SalesReturnTaxModeModel({required this.id, required this.name});

  factory SalesReturnTaxModeModel.fromJson(Map<String, dynamic> json) =>
      SalesReturnTaxModeModel(
        id:   int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE SALES RETURN RESULT
// ─────────────────────────────────────────────────────────────────────────────
class SaveSalesReturnResult {
  final bool   success;
  final int?   lastId;
  final String message;

  const SaveSalesReturnResult({
    required this.success,
    this.lastId,
    required this.message,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES RETURN INVOICE PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnInvoiceProvider extends ChangeNotifier {
  static const String _baseUrl =
      'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type State (type 46) ───────────────────────────────────────────────
  List<SalesReturnTaxTypeModel> _taxTypes = [];
  bool    _taxTypesLoading = false;
  String? _taxTypesError;

  // ── Tax Mode State (type 55) ───────────────────────────────────────────────
  List<SalesReturnTaxModeModel> _taxModes = [];
  bool    _taxModesLoading = false;
  String? _taxModesError;

  // ── Save State ─────────────────────────────────────────────────────────────
  bool    _saving = false;
  String? _saveError;

  // ── Getters — Tax Types ────────────────────────────────────────────────────
  List<SalesReturnTaxTypeModel> get taxTypes       => _taxTypes;
  bool                          get taxTypesLoading => _taxTypesLoading;
  String?                       get taxTypesError   => _taxTypesError;
  List<String> get taxTypeNames => _taxTypes.map((t) => t.name).toList();

  // ── Getters — Tax Modes ────────────────────────────────────────────────────
  List<SalesReturnTaxModeModel> get taxModes       => _taxModes;
  bool                          get taxModesLoading => _taxModesLoading;
  String?                       get taxModesError   => _taxModesError;
  List<String> get taxModeNames => _taxModes.map((t) => t.name).toList();

  // ── Getters — Save ─────────────────────────────────────────────────────────
  bool    get saving    => _saving;
  String? get saveError => _saveError;

  // ── Fetch Tax Types (type 46) ──────────────────────────────────────────────
  Future<void> fetchTaxTypes() async {
    if (_taxTypesLoading) return;
    _taxTypesLoading = true;
    _taxTypesError   = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       cid.toString(),
        'type':      '46',
        'device_id': deviceId,
        'lt':        lt.toString(),
        'ln':        ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│  SALES RETURN — TAX TYPE API REQUEST (46) │');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────┘');

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      debugPrint('TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _taxTypes = data
              .map((e) => SalesReturnTaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxTypesError = null;
        } else {
          _taxTypesError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _taxTypesError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _taxTypesError = 'Network error: $e';
    } finally {
      _taxTypesLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Tax Modes (type 55) ──────────────────────────────────────────────
  Future<void> fetchTaxModes() async {
    if (_taxModesLoading) return;
    _taxModesLoading = true;
    _taxModesError   = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       cid.toString(),
        'type':      '55',
        'device_id': deviceId,
        'lt':        lt.toString(),
        'ln':        ln.toString(),
      };

      debugPrint('┌───────────────────────────────────────────â”');
      debugPrint('│  SALES RETURN — TAX MODE API REQUEST (55)  │');
      debugPrint('│ Body : $body');
      debugPrint('└───────────────────────────────────────────┘');

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      debugPrint('TAX MODE RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _taxModes = data
              .map((e) => SalesReturnTaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxModesError = null;
        } else {
          _taxModesError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _taxModesError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _taxModesError = 'Network error: $e';
    } finally {
      _taxModesLoading = false;
      notifyListeners();
    }
  }

  // ── Customer Search State (type 56) ───────────────────────────────────────
  List<SalesReturnCustomerModel> _customerResults       = [];
  bool                           _customerSearchLoading = false;
  String?                        _customerSearchError;

  List<SalesReturnCustomerModel> get customerResults       => _customerResults;
  bool                           get customerSearchLoading => _customerSearchLoading;
  String?                        get customerSearchError   => _customerSearchError;

  Future<void> searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      _customerResults       = [];
      _customerSearchLoading = false;
      _customerSearchError   = null;
      notifyListeners();
      return;
    }

    _customerSearchLoading = true;
    _customerSearchError   = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       cid.toString(),
        'type':      '56',
        'device_id': deviceId,
        'lt':        lt.toString(),
        'ln':        ln.toString(),
        'search':    q,
      };

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _customerResults     = data
              .map((e) => SalesReturnCustomerModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _customerSearchError = null;
        } else {
          _customerResults     = [];
          _customerSearchError = json['message']?.toString() ?? 'No results';
        }
      } else {
        _customerResults     = [];
        _customerSearchError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _customerResults     = [];
      _customerSearchError = 'Network error: $e';
    } finally {
      _customerSearchLoading = false;
      notifyListeners();
    }
  }

  void clearCustomerSearch() {
    _customerResults       = [];
    _customerSearchLoading = false;
    _customerSearchError   = null;
    notifyListeners();
  }

  // ── Product Search State ───────────────────────────────────────────────────
  List<SalesReturnProductModel> _productResults       = [];
  List<SalesReturnProductModel> _productSearchResults = [];
  bool                          _productSearchLoading = false;
  String?                       _productSearchError;

  List<SalesReturnProductModel> get productResults       => _productResults;
  List<SalesReturnProductModel> get productSearchResults => _productSearchResults;
  bool                          get productSearchLoading => _productSearchLoading;
  String?                       get productSearchError   => _productSearchError;

  Future<void> searchProducts(String query) async {
    final q = query.trim();
    _productSearchLoading = true;
    _productSearchError   = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       cid.toString(),
        'type':      '47',
        'device_id': deviceId,
        'lt':        lt.toString(),
        'ln':        ln.toString(),
      };

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          final allProducts = data
              .map((e) => SalesReturnProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          if (q.isEmpty) {
            _productResults = allProducts;
          } else {
            final lower = q.toLowerCase();
            _productResults = allProducts
                .where((p) => p.name.toLowerCase().contains(lower))
                .toList();
          }
          _productSearchError = null;
        } else {
          _productResults     = [];
          _productSearchError = json['message']?.toString() ?? 'No results';
        }
      } else {
        _productResults     = [];
        _productSearchError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _productResults     = [];
      _productSearchError = 'Network error: $e';
    } finally {
      _productSearchLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchProductsOnline({required String query}) async {
    final q = query.trim();
    if (q.isEmpty) {
      _productSearchResults = [];
      _productSearchLoading = false;
      _productSearchError   = null;
      notifyListeners();
      return;
    }

    _productSearchLoading = true;
    _productSearchError   = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       cid.toString(),
        'type':      '57',
        'device_id': deviceId,
        'lt':        lt.toString(),
        'ln':        ln.toString(),
        'search':    q,
      };

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _productSearchResults = data
              .map((e) => SalesReturnProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
        } else {
          _productSearchResults = [];
          _productSearchError   = json['message']?.toString() ?? 'No results';
        }
      } else {
        _productSearchResults = [];
        _productSearchError   = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _productSearchResults = [];
      _productSearchError   = 'Network error: $e';
    } finally {
      _productSearchLoading = false;
      notifyListeners();
    }
  }

  void clearProductSearch() {
    _productResults       = [];
    _productSearchResults = [];
    _productSearchLoading = false;
    _productSearchError   = null;
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  FETCH SALES RETURN LIST  (type 70)
  // ══════════════════════════════════════════════════════════════════════════
  Future<List<Map<String, dynamic>>> fetchSalesReturnList() async {
    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();

      final body = {
        'cid':       (cid.toString() == '0' || cid.toString().isEmpty) ? '' : cid.toString(),
        'type':      '70',
        'device_id': (deviceId.toString().isEmpty) ? '123' : deviceId.toString(),
        'lt':        (lt.toString() == '0' || lt.toString().isEmpty) ? '123' : lt.toString(),
        'ln':        (ln.toString() == '0' || ln.toString().isEmpty) ? '123' : ln.toString(),
        'form':      'sm_main_form_60',
        'select':    'sm_main_form_60.,sm_main_form_60_1.',
        'join':      'INNER JOIN sm_main_form_60_1 ON sm_main_form_60.id=sm_main_form_5_1.mid',
      };

      debugPrint('┌─────────────────────────────────────────────────────────â”');
      debugPrint('│  SALES RETURN — FETCH LIST (type 70)                     │');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────────────────────────────┘');

      final response = await http
          .post(Uri.parse(_baseUrl),
              headers: {'Content-Type': 'application/x-www-form-urlencoded'},
              body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('SALES RETURN LIST RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        if (json['error'] == false) {
          final List<dynamic> rawData = json['data'] as List<dynamic>? ?? [];
          final rows = rawData.map((e) => e as Map<String, dynamic>).toList();

          debugPrint('âœ… Sales Return List: ${rows.length} records fetched');
          return rows;
        } else {
          final msg = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ Sales Return List API error: $msg');
          throw Exception(msg);
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('âŒ Sales Return List exception: $e');
      rethrow;
    }
  }

  // ── Save Sales Return (type 53) ────────────────────────────────────────────
  Future<SaveSalesReturnResult> saveSalesReturn({
    required String   customerId,
    required String   customerName,
    required String   customerPhone,
    required String   customerAddress,
    required DateTime date,
    required String   referenceNo,
    required String   saleType,
    required String   taxTypeName,
    required String   taxModeName,
    required double   discount,
    required double   round,
    required String   msType,
    required List<SalesReturnItemPayload> items,
  }) async {
    if (_saving) {
      return const SaveSalesReturnResult(
        success: false,
        message: 'Save already in progress',
      );
    }

    _saving    = true;
    _saveError = null;
    notifyListeners();

    try {
      final cid      = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final uid      = await SessionManager.getUid();

      final String sType;
      switch (saleType) {
        case 'Wholesale': sType = '2'; break;
        case 'Export':    sType = '3'; break;
        default:          sType = '1';
      }

      final taxTypeModel = getTaxTypeByName(taxTypeName);
      final String mtaxType = taxTypeModel != null ? taxTypeModel.id.toString() : '1';

      final taxModeModel = getTaxModeByName(taxModeName);
      final String mtax = taxModeModel != null ? taxModeModel.id.toString() : '1';

      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      // ── FIXED: data array matches exactly what the API expects ────────────
      // Based on working payload:
      // {"pid","pname","batch","batchid","price","qty","dis","disc","tax_per"}
      // NO tax, total, totalaftertax in data array
      final itemsJson = jsonEncode(items.map((i) => i.toJson()).toList());

      final body = {
        'cid':        cid.toString(),
        'type':       '53',
        'device_id':  deviceId,
        'uid':        uid.toString(),
        'lt':         lt.toString(),
        'ln':         ln.toString(),
        'cus_id':     customerId,
        'name':       customerName,
        'mobile':     customerPhone,
        'address':    customerAddress,
        'date':       dateStr,
        'refr':       referenceNo,
        's_type':     sType,
        'ms_type':    msType,
        'mtax':       mtax,
        'mtax_type':  mtaxType,
        'discount':   discount.toStringAsFixed(2),
        'round':      round.toStringAsFixed(2),
        'data':       itemsJson,
      };

      debugPrint('┌───────────────────────────────────────────────â”');
      debugPrint('│  SALES RETURN — SAVE API REQUEST (type 53)     │');
      debugPrint('│ Body : $body');
      debugPrint('└───────────────────────────────────────────────┘');

      final response = await http
          .post(Uri.parse(_baseUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('SAVE SALES RETURN RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final isSuccess = json['error'] == false ||
            json['error']?.toString() == 'false' ||
            json['status']?.toString().toLowerCase() == 'success';

        if (isSuccess) {
          int? lastId = int.tryParse(json['last_id']?.toString() ?? '');
          if (lastId == null &&
              json['bills'] is List &&
              (json['bills'] as List).isNotEmpty) {
            lastId = int.tryParse(json['bills'][0]['id']?.toString() ?? '');
          }
          final message =
              json['message']?.toString() ?? 'Sales return saved successfully';
          debugPrint('âœ… Save Sales Return success. last_id=$lastId');
          return SaveSalesReturnResult(success: true, lastId: lastId, message: message);
        } else {
          final msg = json['message']?.toString() ?? 'Save failed';
          _saveError = msg;
          debugPrint('âŒ Save Sales Return API error: $msg');
          return SaveSalesReturnResult(success: false, message: msg);
        }
      } else {
        final msg = 'Server error: ${response.statusCode}';
        _saveError = msg;
        return SaveSalesReturnResult(success: false, message: msg);
      }
    } catch (e) {
      final msg = 'Network error: $e';
      _saveError = msg;
      debugPrint('âŒ Save Sales Return exception: $e');
      return SaveSalesReturnResult(success: false, message: msg);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  SalesReturnTaxTypeModel? getTaxTypeByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;

  SalesReturnTaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;

  void reset() {
    _taxTypes              = [];
    _taxTypesLoading       = false;
    _taxTypesError         = null;
    _taxModes              = [];
    _taxModesLoading       = false;
    _taxModesError         = null;
    _customerResults       = [];
    _customerSearchLoading = false;
    _customerSearchError   = null;
    _productResults        = [];
    _productSearchLoading  = false;
    _productSearchError    = null;
    _saving                = false;
    _saveError             = null;
    notifyListeners();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CUSTOMER MODEL  (type 56)
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnCustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const SalesReturnCustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory SalesReturnCustomerModel.fromJson(Map<String, dynamic> json) =>
      SalesReturnCustomerModel(
        id:      json['id'].toString(),
        name:    json['name']?.toString().trim() ?? '',
        mobile:  json['mobile']?.toString() ?? '',
        address: json['address']?.toString().trim() ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47 / 57)
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnProductModel {
  final String id;
  final String name;
  final double tax;

  const SalesReturnProductModel({
    required this.id,
    required this.name,
    required this.tax,
  });

  factory SalesReturnProductModel.fromJson(Map<String, dynamic> json) =>
      SalesReturnProductModel(
        id:   (json['id'] ?? '').toString(),
        name: (json['name'] ?? json['pname'] ?? '').toString().trim(),
        tax:  double.tryParse((json['tax'] ?? '0').toString()) ?? 0.0,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES RETURN ITEM PAYLOAD  (type 53 — data array)
//
//  EXACTLY matches the working payload format:
//  {"pid","pname","batch","batchid","price","qty","dis","disc","tax_per"}
//  No tax, total, or totalaftertax — API calculates those server-side.
// ─────────────────────────────────────────────────────────────────────────────
class SalesReturnItemPayload {
  final String pid;
  final String pname;
  final String batch;
  final String batchid;
  final double price;
  final double qty;
  final double dis;    // item-level discount amount
  final double disc;   // same as dis (API expects both)
  final double taxPer; // tax percentage only — API calculates tax amount

  const SalesReturnItemPayload({
    required this.pid,
    required this.pname,
    required this.batch,
    this.batchid = '1',
    required this.price,
    required this.qty,
    required this.dis,
    required this.disc,
    required this.taxPer,
    // removed: tax, total — not needed in payload
  });

  Map<String, dynamic> toJson() => {
    'pid':     pid,
    'pname':   pname,
    'batch':   batch,
    'batchid': batchid,
    'price':   price.toStringAsFixed(2),
    'qty':     qty.toStringAsFixed(0),
    'dis':     dis.toStringAsFixed(2),
    'disc':    disc.toStringAsFixed(2),
    'tax_per': taxPer.toStringAsFixed(0),
    // API calculates tax, total, totalaftertax server-side
  };
}
