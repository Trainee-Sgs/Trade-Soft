import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class SqTaxTypeModel {
  final int id;
  final String name;

  const SqTaxTypeModel({required this.id, required this.name});

  factory SqTaxTypeModel.fromJson(Map<String, dynamic> json) => SqTaxTypeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class SqTaxModeModel {
  final int id;
  final String name;

  const SqTaxModeModel({required this.id, required this.name});

  factory SqTaxModeModel.fromJson(Map<String, dynamic> json) => SqTaxModeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  CUSTOMER MODEL  (type 56 search)
// ─────────────────────────────────────────────────────────────────────────────
class SqCustomerModel {
  final String id;
  final String name;
  final String phone;
  final String address;

  const SqCustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
  });

  factory SqCustomerModel.fromJson(Map<String, dynamic> json) =>
      SqCustomerModel(
        id: json['id'].toString(),
        name: json['name'].toString(),
        phone: (json['mobile'] ?? json['phone'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47)
// ─────────────────────────────────────────────────────────────────────────────
class SqProductModel {
  final int id;
  final String name;
  final int tax;
  final double price;
  final int stock;

  const SqProductModel({
    required this.id,
    required this.name,
    required this.tax,
    required this.price,
    required this.stock,
  });

  factory SqProductModel.fromJson(Map<String, dynamic> json) {
    final pStr = [json['sprice'], json['sales_price'], json['price'], json['pprice'], json['purchase_price']]
        .firstWhere((e) => e != null && e.toString().trim().isNotEmpty && e.toString().trim() != '0' && e.toString().trim() != '0.00' && e.toString().trim() != '0.0', orElse: () => '0');
    return SqProductModel(
      id: int.tryParse((json['id'] ?? '').toString()) ?? 0,
      name: (json['name'] ?? json['pname'] ?? '').toString(),
      tax: int.tryParse(json['tax']?.toString() ?? '0') ?? 0,
      price: double.tryParse(pStr.toString()) ?? 0.0,
      stock: int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  STOCK LOCATION MODEL  (type 58)
// ─────────────────────────────────────────────────────────────────────────────
class SqStockLocationModel {
  final int id;
  final String name;

  const SqStockLocationModel({required this.id, required this.name});

  factory SqStockLocationModel.fromJson(Map<String, dynamic> json) =>
      SqStockLocationModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PAY ACCOUNT MODEL  (type 59)
// ─────────────────────────────────────────────────────────────────────────────
class SqPayAccModel {
  final int id;
  final String name;

  const SqPayAccModel({required this.id, required this.name});

  factory SqPayAccModel.fromJson(Map<String, dynamic> json) => SqPayAccModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  QUOTATION SUB ITEM MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SqQuotationSubItem {
  final String pid;
  final String pname;
  double price;
  final double qty;
  double disc;
  double taxPer;
  double tax;
  double total;
  double cgst;
  double sgst;
  double igst;
  double taxable;

  SqQuotationSubItem({
    required this.pid,
    required this.pname,
    required this.price,
    required this.qty,
    required this.disc,
    required this.taxPer,
    required this.tax,
    required this.total,
    this.cgst = 0,
    this.sgst = 0,
    this.igst = 0,
    this.taxable = 0.0,
  });

  factory SqQuotationSubItem.fromJson(Map<String, dynamic> json) =>
      SqQuotationSubItem(
        pid: json['pid']?.toString() ?? '',
        pname: json['pname']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
        qty: double.tryParse(json['qty']?.toString() ?? '0') ?? 0,
        disc:
            double.tryParse(
              json['disc']?.toString() ?? json['dis']?.toString() ?? '0',
            ) ??
            0,
        taxPer: double.tryParse(json['tax_per']?.toString() ?? '0') ?? 0,
        tax: double.tryParse(json['tax']?.toString() ?? '0') ?? 0,
        total:
            double.tryParse(
              json['totalaftertax']?.toString() ??
                  json['total']?.toString() ??
                  '0',
            ) ??
            0,
        cgst: double.tryParse(json['cgst']?.toString() ?? '0') ?? 0,
        sgst: double.tryParse(json['sgst']?.toString() ?? '0') ?? 0,
        igst: double.tryParse(json['igst']?.toString() ?? '0') ?? 0,
        taxable: double.tryParse(json['taxable']?.toString() ?? '0') ?? 0.0,
      );

  // ── Correct on-the-fly recalculation (same logic as SalesOrderItemModel) ──
  double get _subtotal => price * qty;

  /// Taxable base — correct for both Include Tax and Exclude Tax
  double calcTaxableBase({required bool isIncludeTax}) {
    final afterDisc = _subtotal - disc;
    if (isIncludeTax) {
      return double.parse((afterDisc / (1 + taxPer / 100)).toStringAsFixed(2));
    } else {
      return double.parse(afterDisc.toStringAsFixed(2));
    }
  }

  /// Tax amount — CGST/SGST split or IGST depending on taxType
  double calcTaxAmt({required bool isIncludeTax, required bool isCgstSgst}) {
    final base = calcTaxableBase(isIncludeTax: isIncludeTax);
    if (isCgstSgst) {
      final half = double.parse((base * (taxPer / 2) / 100).toStringAsFixed(2));
      return half + half;
    } else {
      return double.parse((base * taxPer / 100).toStringAsFixed(2));
    }
  }

  /// Line total — flat for Include Tax, base+tax for Exclude Tax
  double calcTotal({required bool isIncludeTax, required bool isCgstSgst}) {
    final afterDisc = _subtotal - disc;
    if (isIncludeTax) {
      return double.parse(afterDisc.toStringAsFixed(2));
    } else {
      return double.parse(
        (calcTaxableBase(isIncludeTax: false) +
                calcTaxAmt(isIncludeTax: false, isCgstSgst: isCgstSgst))
            .toStringAsFixed(2),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  QUOTATION LIST MODEL  (type 70)
// ─────────────────────────────────────────────────────────────────────────────
class SqQuotationRecord {
  final String id;
  final String uid;
  final String cid;
  final String mtax;
  final String mtaxType;
  final String name;
  final String mobile;
  final String address;
  final String cusId;
  final String date;
  final String refr;
  final String dueDate;
  final String dis;
  String discount;
  final String sdType;
  final String stockLoc;
  final String payType;
  final String payAcc;
  final String amountPaid;
  String amountDue;
  final String round;
  String taxTotal;
  String totalAfterTax;
  final String status;
  final String dtime;
  final List<SqQuotationSubItem> items;
  final String printUrl;

  SqQuotationRecord({
    required this.id,
    required this.uid,
    required this.cid,
    required this.mtax,
    required this.mtaxType,
    required this.name,
    required this.mobile,
    required this.address,
    required this.cusId,
    required this.date,
    required this.refr,
    required this.dueDate,
    required this.dis,
    required this.discount,
    required this.sdType,
    required this.stockLoc,
    required this.payType,
    required this.payAcc,
    required this.amountPaid,
    required this.amountDue,
    required this.round,
    required this.taxTotal,
    required this.totalAfterTax,
    required this.status,
    required this.dtime,
    required this.items,
    required this.printUrl,
  });

  factory SqQuotationRecord.fromJson(Map<String, dynamic> json) {
    List<SqQuotationSubItem> parsedItems = [];
    final rawSub = json['items'] ?? json['subdata'];
    if (rawSub is List) {
      parsedItems = rawSub
          .map((e) => SqQuotationSubItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (rawSub is String && rawSub.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSub);
        if (decoded is List) {
          parsedItems = decoded
              .map(
                (e) => SqQuotationSubItem.fromJson(e as Map<String, dynamic>),
              )
              .toList();
        }
      } catch (_) {}
    }

    return SqQuotationRecord(
      id: json['id']?.toString() ?? '',
      uid: json['uid']?.toString() ?? '',
      cid: json['cid']?.toString() ?? '',
      mtax: json['mtax_name']?.toString() ?? json['mtax']?.toString() ?? '1',
      mtaxType:
          json['mtax_type_name']?.toString() ??
          json['mtax_type']?.toString() ??
          '',
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      cusId: json['cus_id']?.toString() ?? '0',
      date: json['date']?.toString() ?? '',
      refr: json['refr']?.toString() ?? '',
      dueDate: json['due_date']?.toString() ?? '',
      dis: json['dis']?.toString() ?? '0',
      discount: json['Discount']?.toString() ?? '0',
      sdType: json['sdtype']?.toString() ?? '',
      stockLoc: json['stock_loc']?.toString() ?? '0',
      payType: json['pay_type']?.toString() ?? '',
      payAcc: json['pay_acc']?.toString() ?? '',
      amountPaid: json['amountpaid']?.toString() ?? '0',
      amountDue: json['amountdue']?.toString() ?? '0',
      round: json['round']?.toString() ?? '0',
      taxTotal: json['taxtotal']?.toString() ?? '0',
      totalAfterTax: json['totalaftertax']?.toString() ?? '0',
      status: json['status']?.toString() ?? '',
      dtime: json['dtime']?.toString() ?? '',
      items: parsedItems,
      printUrl: json['print_url']?.toString() ?? '',
    );
  }

  double get totalAmount => double.tryParse(totalAfterTax) ?? 0;
  double get paidAmount => double.tryParse(amountPaid) ?? 0;
  double get dueAmount => double.tryParse(amountDue) ?? 0;

  // ── Recalculated totals from items (same logic as Sales Order) ───────────
  bool get _isIncTax => mtax == '1' || mtax.toLowerCase().contains('include');
  bool get _isCgstSgst =>
      mtaxType == '1' ||
      mtaxType.toLowerCase().contains('cgst') ||
      mtaxType.toLowerCase().contains('local');

  double get calcGrandTotal {
    return paidAmount + dueAmount;
  }

  double get calcTaxTotal {
    if (items.isEmpty) return double.tryParse(taxTotal) ?? 0;
    double t = 0;
    for (final it in items) {
      t += it.calcTaxAmt(isIncludeTax: _isIncTax, isCgstSgst: _isCgstSgst);
    }
    return double.parse(t.toStringAsFixed(2));
  }

  double get calcDiscountTotal {
    double overall = double.tryParse(discount) ?? 0;
    if (items.isEmpty) return overall;
    double d = 0;
    for (final it in items) {
      d += it.disc;
    }
    return double.parse((d + overall).toStringAsFixed(2));
  }

  /// Format date from "yyyy-MM-dd" → "dd-MM-yyyy" for display
  String get formattedDate {
    try {
      final parts = date.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return date;
  }

  String get formattedDueDate {
    try {
      final parts = dueDate.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return dueDate;
  }

  /// Quotation number formatted as SQ-XXXX using id
  String get quotationNo => 'SQ-${id.padLeft(4, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE QUOTATION RESULT
// ─────────────────────────────────────────────────────────────────────────────
class SaveQuotationResult {
  final bool success;
  final int? lastId;
  final String message;

  const SaveQuotationResult({
    required this.success,
    required this.message,
    this.lastId,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE ITEM MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SqSaveItem {
  final String pid;
  final String pname;
  final String price;
  final String qty;
  final String disc;
  final String taxPer;
  final String tax;
  final String total;

  const SqSaveItem({
    required this.pid,
    required this.pname,
    required this.price,
    required this.qty,
    required this.disc,
    required this.taxPer,
    required this.tax,
    required this.total,
  });

  Map<String, dynamic> toJson() => {
    'pid': pid,
    'pname': pname,
    'price': price,
    'qty': qty,
    'disc': disc,
    'tax_per': taxPer,
    'tax': tax,
    'total': total,
    'totalaftertax': total,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES QUOTATION PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class SalesQuotationProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type State (type 46) ───────────────────────────────────────────────
  List<SqTaxTypeModel> _taxTypes = [];
  bool _taxTypesLoading = false;
  String? _taxTypesError;

  // ── Tax Mode State (type 55) ───────────────────────────────────────────────
  List<SqTaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  String? _taxModesError;

  // ── Customer Search State (type 56) ───────────────────────────────────────
  List<SqCustomerModel> _customerSearchResults = [];
  bool _customerSearchLoading = false;
  String? _customerSearchError;

  // ── Product State (type 47) ────────────────────────────────────────────────
  List<SqProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;

  // ── Product Search State (type 57) ──────────────────────────────────────────
  List<SqProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;

  // ── Stock Location State (type 58) ────────────────────────────────────────
  List<SqStockLocationModel> _stockLocations = [];
  bool _stockLocationsLoading = false;
  String? _stockLocationsError;

  // ── Pay Account State (type 59) ───────────────────────────────────────────
  List<SqPayAccModel> _payAccounts = [];
  bool _payAccountsLoading = false;
  String? _payAccountsError;

  // ── Quotation List State (type 70) ────────────────────────────────────────
  List<SqQuotationRecord> _quotationList = [];
  bool _quotationListLoading = false;
  String? _quotationListError;

  // ── Save Quotation State ───────────────────────────────────────────────────
  bool _isSaving = false;
  String? _saveError;

  // ── Getters ────────────────────────────────────────────────────────────────
  List<SqTaxTypeModel> get taxTypes => _taxTypes;
  bool get taxTypesLoading => _taxTypesLoading;
  String? get taxTypesError => _taxTypesError;
  List<String> get taxTypeNames =>
      _taxTypes.map<String>((t) => t.name).toList();

  List<SqTaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;
  String? get taxModesError => _taxModesError;
  List<String> get taxModeNames =>
      _taxModes.map<String>((t) => t.name).toList();

  List<SqCustomerModel> get customerSearchResults => _customerSearchResults;
  bool get customerSearchLoading => _customerSearchLoading;
  String? get customerSearchError => _customerSearchError;

  List<SqProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  List<SqProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;

  List<SqStockLocationModel> get stockLocations => _stockLocations;
  bool get stockLocationsLoading => _stockLocationsLoading;
  String? get stockLocationsError => _stockLocationsError;
  List<String> get stockLocationNames =>
      _stockLocations.map<String>((s) => s.name).toList();

  List<SqPayAccModel> get payAccounts => _payAccounts;
  bool get payAccountsLoading => _payAccountsLoading;
  String? get payAccountsError => _payAccountsError;

  List<SqQuotationRecord> get quotationList => _quotationList;
  bool get quotationListLoading => _quotationListLoading;
  String? get quotationListError => _quotationListError;

  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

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

      debugPrint('┌─────────────────────────────────┐');
      debugPrint('│  [SQ] TAX TYPE API REQUEST (46) │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _taxTypes = data
              .map((e) => SqTaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxTypesError = null;
          debugPrint(
            '✅ [SQ] Tax types loaded: ${_taxTypes.map((t) => t.name).toList()}',
          );
        } else {
          _taxTypesError = json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [SQ] Tax types API error: $_taxTypesError');
        }
      } else {
        _taxTypesError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Tax types HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _taxTypesError = 'No internet connection';
      debugPrint('❌ [SQ] Tax types SocketException: $e');
    } on TimeoutException catch (e) {
      _taxTypesError = 'Request timed out';
      debugPrint('❌ [SQ] Tax types TimeoutException: $e');
    } catch (e) {
      _taxTypesError = 'Error: $e';
      debugPrint('❌ [SQ] Tax types exception: $e');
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

      debugPrint('┌─────────────────────────────────┐');
      debugPrint('│  [SQ] TAX MODE API REQUEST (55) │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'TAX MODE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _taxModes = data
              .map((e) => SqTaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxModesError = null;
          debugPrint(
            '✅ [SQ] Tax modes loaded: ${_taxModes.map((t) => t.name).toList()}',
          );
        } else {
          _taxModesError = json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [SQ] Tax modes API error: $_taxModesError');
        }
      } else {
        _taxModesError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Tax modes HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _taxModesError = 'No internet connection';
      debugPrint('❌ [SQ] Tax modes SocketException: $e');
    } on TimeoutException catch (e) {
      _taxModesError = 'Request timed out';
      debugPrint('❌ [SQ] Tax modes TimeoutException: $e');
    } catch (e) {
      _taxModesError = 'Error: $e';
      debugPrint('❌ [SQ] Tax modes exception: $e');
    } finally {
      _taxModesLoading = false;
      notifyListeners();
    }
  }

  // ── Search Customers (type 56) ─────────────────────────────────────────────
  Future<void> searchCustomers({required String query}) async {
    final q = query.trim();

    if (q.isEmpty) {
      _customerSearchResults = [];
      _customerSearchLoading = false;
      _customerSearchError = null;
      notifyListeners();
      return;
    }

    _customerSearchLoading = true;
    _customerSearchError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '56',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'search': q,
      };

      debugPrint('┌──────────────────────────────────────┐');
      debugPrint('│ [SQ] CUSTOMER SEARCH API REQUEST (56)│');
      debugPrint('├──────────────────────────────────────┤');
      debugPrint('│ URL    : $_baseUrl');
      debugPrint('│ search : $q');
      debugPrint('└──────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'CUSTOMER SEARCH RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _customerSearchResults = data
              .map((e) => SqCustomerModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _customerSearchError = null;
          debugPrint(
            '✅ [SQ] Customer search results: ${_customerSearchResults.length}',
          );
        } else {
          _customerSearchResults = [];
          _customerSearchError = json['message']?.toString() ?? 'No results';
          debugPrint('❌ [SQ] Customer search API error: $_customerSearchError');
        }
      } else {
        _customerSearchResults = [];
        _customerSearchError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Customer search HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _customerSearchResults = [];
      _customerSearchError = 'No internet connection';
      debugPrint('❌ [SQ] Customer search SocketException: $e');
    } on TimeoutException catch (e) {
      _customerSearchResults = [];
      _customerSearchError = 'Request timed out';
      debugPrint('❌ [SQ] Customer search TimeoutException: $e');
    } catch (e) {
      _customerSearchResults = [];
      _customerSearchError = 'Error: $e';
      debugPrint('❌ [SQ] Customer search exception: $e');
    } finally {
      _customerSearchLoading = false;
      notifyListeners();
    }
  }

  void clearCustomerSearch() {
    _customerSearchResults = [];
    _customerSearchLoading = false;
    _customerSearchError = null;
    notifyListeners();
  }

  // ── Fetch Products (type 47) ───────────────────────────────────────────────
  Future<void> fetchProducts() async {
    if (_productsLoading) return;
    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '47',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────┐');
      debugPrint('│  [SQ] PRODUCTS API REQUEST (47)  │');
      debugPrint('├──────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'PRODUCTS RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];

          final seen = <String>{};
          final unique = <SqProductModel>[];
          for (final e in data) {
            final p = SqProductModel.fromJson(e as Map<String, dynamic>);
            if (seen.add(p.name)) unique.add(p);
          }

          _products = unique;
          _productsError = null;
          debugPrint('✅ [SQ] Products loaded: ${_products.length} unique');
        } else {
          _productsError = json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [SQ] Products API error: $_productsError');
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Products HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _productsError = 'No internet connection';
      debugPrint('❌ [SQ] Products SocketException: $e');
    } on TimeoutException catch (e) {
      _productsError = 'Request timed out';
      debugPrint('❌ [SQ] Products TimeoutException: $e');
    } catch (e) {
      _productsError = 'Error: $e';
      debugPrint('❌ [SQ] Products exception: $e');
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Search Products Online (type 57) ───────────────────────────────────────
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
      debugPrint('│ [SQ] PRODUCT SEARCH API REQUEST (57) │');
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
        'PRODUCT SEARCH RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _productSearchResults = data
              .map((e) => SqProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint(
            '✅ [SQ] Product search results: ${_productSearchResults.length}',
          );
        } else {
          _productSearchResults = [];
          _productSearchError = json['message']?.toString() ?? 'No results';
          debugPrint('❌ [SQ] Product search API error: $_productSearchError');
        }
      } else {
        _productSearchResults = [];
        _productSearchError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Product search HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _productSearchResults = [];
      _productSearchError = 'No internet connection';
      debugPrint('❌ [SQ] Product search SocketException: $e');
    } on TimeoutException catch (e) {
      _productSearchResults = [];
      _productSearchError = 'Request timed out';
      debugPrint('❌ [SQ] Product search TimeoutException: $e');
    } catch (e) {
      _productSearchResults = [];
      _productSearchError = 'Error: $e';
      debugPrint('❌ [SQ] Product search exception: $e');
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

  // ── Fetch Stock Locations (type 58) ───────────────────────────────────────
  Future<void> fetchStockLocations() async {
    if (_stockLocationsLoading) return;
    _stockLocationsLoading = true;
    _stockLocationsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '58',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────┐');
      debugPrint('│ [SQ] STOCK LOCATIONS API REQUEST (58)│');
      debugPrint('├──────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'STOCK LOCATIONS RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _stockLocations = data
              .map(
                (e) => SqStockLocationModel.fromJson(e as Map<String, dynamic>),
              )
              .toList();
          _stockLocationsError = null;
          debugPrint(
            '✅ [SQ] Stock locations loaded: ${_stockLocations.map((s) => s.name).toList()}',
          );
        } else {
          _stockLocationsError =
              json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [SQ] Stock locations API error: $_stockLocationsError');
        }
      } else {
        _stockLocationsError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Stock locations HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _stockLocationsError = 'No internet connection';
      debugPrint('❌ [SQ] Stock locations SocketException: $e');
    } on TimeoutException catch (e) {
      _stockLocationsError = 'Request timed out';
      debugPrint('❌ [SQ] Stock locations TimeoutException: $e');
    } catch (e) {
      _stockLocationsError = 'Error: $e';
      debugPrint('❌ [SQ] Stock locations exception: $e');
    } finally {
      _stockLocationsLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Pay Accounts (type 59) ──────────────────────────────────────────
  Future<void> fetchPayAccounts() async {
    if (_payAccountsLoading) return;
    _payAccountsLoading = true;
    _payAccountsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '59',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      debugPrint('┌──────────────────────────────────────┐');
      debugPrint('│  [SQ] PAY ACCOUNTS API REQUEST (59)  │');
      debugPrint('├──────────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'PAY ACCOUNTS RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _payAccounts = data
              .map((e) => SqPayAccModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _payAccountsError = null;
          debugPrint(
            '✅ [SQ] Pay accounts loaded: ${_payAccounts.map((p) => p.name).toList()}',
          );
        } else {
          _payAccountsError =
              json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [SQ] Pay accounts API error: $_payAccountsError');
        }
      } else {
        _payAccountsError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SQ] Pay accounts HTTP error: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      _payAccountsError = 'No internet connection';
      debugPrint('❌ [SQ] Pay accounts SocketException: $e');
    } on TimeoutException catch (e) {
      _payAccountsError = 'Request timed out';
      debugPrint('❌ [SQ] Pay accounts TimeoutException: $e');
    } catch (e) {
      _payAccountsError = 'Error: $e';
      debugPrint('❌ [SQ] Pay accounts exception: $e');
    } finally {
      _payAccountsLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Quotation List (type 70) ────────────────────────────────────────
  Future<void> fetchQuotations() async {
    if (_quotationListLoading) return;
    _quotationListLoading = true;
    _quotationListError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();

      final body = {
        'cid': cid.toString(),
        'type': '70',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'form': 'sm_main_form_58',
        'select': 'sm_main_form_58.,sm_main_form_58_1.',
        'join':
            'INNER JOIN sm_main_form_58_1 ON sm_main_form_58.id = sm_main_form_58_1.mid',
      };

      debugPrint('┌──────────────────────────────────────────┐');
      debugPrint('│  [SQ] QUOTATION LIST API REQUEST (type 70) │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ URL       : $_baseUrl');
      debugPrint('│ cid       : $cid');
      debugPrint('│ uid       : $uid');
      debugPrint('│ device_id : $deviceId');
      debugPrint('│ lt        : $lt');
      debugPrint('│ ln        : $ln');
      debugPrint('│ form      : sm_main_form_58');
      debugPrint('│ select    : sm_main_form_58.,sm_main_form_58_1.');
      debugPrint(
        '│ join      : INNER JOIN sm_main_form_58_1 ON sm_main_form_58.id = sm_main_form_58_1.mid',
      );
      debugPrint('│ Full Body : $body');
      debugPrint('└──────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌──────────────────────────────────────────┐');
      debugPrint('│       [SQ] QUOTATION LIST RESPONSE       │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ Status Code : ${response.statusCode}');
      debugPrint('│ Body        : ${response.body}');
      debugPrint('└──────────────────────────────────────────┘');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        debugPrint('[SQ-70] Parsed JSON keys: ${json.keys.toList()}');
        debugPrint('[SQ-70] error field      : ${json['error']}');
        debugPrint('[SQ-70] message field    : ${json['message']}');
        debugPrint('[SQ-70] count field      : ${json['count']}');

        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];

          debugPrint('[SQ-70] Records received : ${data.length}');

          _quotationList = data
              .map((e) => SqQuotationRecord.fromJson(e as Map<String, dynamic>))
              .toList();

          // Sort newest first by id (descending)
          _quotationList.sort(
            (a, b) => int.parse(
              b.id.isEmpty ? '0' : b.id,
            ).compareTo(int.parse(a.id.isEmpty ? '0' : a.id)),
          );

          _quotationListError = null;

          debugPrint('✅ [SQ-70] Quotations loaded: ${_quotationList.length}');
          for (int i = 0; i < _quotationList.length; i++) {
            final q = _quotationList[i];
            debugPrint(
              '   [$i] id=${q.id} | name=${q.name} | mobile=${q.mobile} '
              '| date=${q.date} | total=${q.totalAfterTax} '
              '| refr=${q.refr} | dueDate=${q.dueDate}',
            );
          }
        } else {
          _quotationListError =
              json['message']?.toString() ?? 'API returned error';
          debugPrint(
            '❌ [SQ-70] Quotation list API error: $_quotationListError',
          );
        }
      } else {
        _quotationListError = 'Server error: ${response.statusCode}';
        debugPrint(
          '❌ [SQ-70] Quotation list HTTP error: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      _quotationListError = 'No internet connection';
      debugPrint('❌ [SQ-70] SocketException: $e');
    } on TimeoutException catch (e) {
      _quotationListError = 'Request timed out';
      debugPrint('❌ [SQ-70] TimeoutException: $e');
    } catch (e) {
      _quotationListError = 'Unexpected error: $e';
      debugPrint('❌ [SQ-70] Exception: $e');
    } finally {
      _quotationListLoading = false;
      notifyListeners();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  SqTaxTypeModel? getTaxTypeByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;

  SqTaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;

  SqStockLocationModel? getStockLocationByName(String name) =>
      _stockLocations.where((s) => s.name == name).firstOrNull;

  SqPayAccModel? getPayAccById(int id) =>
      _payAccounts.where((p) => p.id == id).firstOrNull;

  SqPayAccModel? getPayAccByName(String name) =>
      _payAccounts.where((p) => p.name == name).firstOrNull;

  List<SqProductModel> searchProducts(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return _products;
    return _products.where((p) => p.name.toLowerCase().contains(q)).toList();
  }

  // ── ID Mapping Helpers ─────────────────────────────────────────────────────
  static int payTypeId(String payType) {
    switch (payType.toUpperCase()) {
      case 'CASH':
        return 1;
      case 'UPI':
        return 2;
      case 'BANK TRANSFER':
        return 3;
      case 'CHEQUE':
        return 4;
      case 'CARD':
        return 5;
      default:
        return 1;
    }
  }

  static int sdTypeId(String sdType) => 1;

  // ── Save Quotation (type 61) ───────────────────────────────────────────────
  Future<SaveQuotationResult> saveQuotation({
    required String uid,
    required String cusId,
    required String name,
    required String mobile,
    required String address,
    required String date,
    required String dueDate,
    required String sType,
    required String reference,
    required int mtax,
    required int mtaxType,
    required double round,
    required double totalaftertax,
    required double taxtotal,
    required double amountpaid,
    required double amountdue,
    required double discount,
    required int payType,
    required int payAcc,
    required int sdtype,
    required int stockLoc,
    required String adjust,
    required double adjustAmt,
    required List<SqSaveItem> items,
  }) async {
    if (_isSaving) {
      return const SaveQuotationResult(
        success: false,
        message: 'Already saving',
      );
    }
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final Map<String, String> body = {
        'cid': cid.toString(),
        'type': '61',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'uid': uid,
        'cus_id': cusId,
        'name': name,
        'mobile': mobile,
        's_type': sType,
        'address': address,
        'date': date,
        'due_date': dueDate,
        'refr': reference,
        'mtax': mtax.toString(),
        'mtax_type': mtaxType.toString(),
        'round': round.toString(),
        'totalaftertax': totalaftertax.toString(),
        'taxtotal': taxtotal.toString(),
        'amountpaid': amountpaid.toString(),
        'amountdue': amountdue.toString(),
        'discount': discount.toString(),
        'pay_type': payType.toString(),
        'pay_acc': payAcc.toString(),
        'sdtype': sdtype.toString(),
        'stock_loc': stockLoc.toString(),
        'adjust': adjust,
        'adjust_amt': adjustAmt.toString(),
        'data': jsonEncode(items.map((item) => item.toJson()).toList()),
      };

      debugPrint('┌─────────────────────────────────┐');
      debugPrint('│   [SQ] SAVE QUOTATION REQUEST   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_baseUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        'SAVE QUOTATION RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final isSuccess =
            json['error'] == false ||
            json['status']?.toString().toLowerCase() == 'success';
        if (isSuccess) {
          final lastId = json['last_id'] ?? json['id'];
          // Refresh quotation list after successful save
          fetchQuotations();
          return SaveQuotationResult(
            success: true,
            message: json['message']?.toString() ?? 'Saved successfully',
            lastId: lastId is int
                ? lastId
                : int.tryParse(lastId?.toString() ?? ''),
          );
        } else {
          return SaveQuotationResult(
            success: false,
            message: json['message']?.toString() ?? 'API error',
          );
        }
      } else {
        return SaveQuotationResult(
          success: false,
          message: 'Server error: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      debugPrint('❌ [SQ] Save quotation SocketException: $e');
      return const SaveQuotationResult(
        success: false,
        message: 'No internet connection',
      );
    } on TimeoutException catch (e) {
      debugPrint('❌ [SQ] Save quotation TimeoutException: $e');
      return const SaveQuotationResult(
        success: false,
        message: 'Request timed out',
      );
    } catch (e) {
      debugPrint('❌ [SQ] Save quotation exception: $e');
      return SaveQuotationResult(success: false, message: 'Exception: $e');
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void deleteQuotationSubItem(String recordId, int itemIndex) {
    final idx = _quotationList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _quotationList[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        double oldGrandTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.total,
        );
        record.items.removeAt(itemIndex);
        double newGrandTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.total,
        );
        double diff = newGrandTotal - oldGrandTotal;

        double currentTotal = double.tryParse(record.totalAfterTax) ?? 0;
        record.totalAfterTax = (currentTotal + diff).toStringAsFixed(2);

        double newTaxTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.tax,
        );
        record.taxTotal = newTaxTotal.toStringAsFixed(2);

        double newDiscount = record.items.fold(
          0.0,
          (sum, item) => sum + item.disc,
        );
        record.discount = newDiscount.toStringAsFixed(2);

        double paid = double.tryParse(record.amountPaid) ?? 0;
        double totalAmt = double.tryParse(record.totalAfterTax) ?? 0;
        record.amountDue = (totalAmt - paid).toStringAsFixed(2);

        notifyListeners();
      }
    }
  }

  void editQuotationSubItem(
    String recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    final idx = _quotationList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _quotationList[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        final item = record.items[itemIndex];
        double oldGrandTotal = record.items.fold(
          0.0,
          (sum, i) => sum + i.total,
        );

        // Update item values
        item.price = price;
        item.disc = disc;
        item.taxPer = taxPer;

        // Recalculate item tax & total
        double qty = item.qty;
        double subtotal = price * qty;
        double discAmt = disc; // Discount in Rs
        bool isIncludeTax =
            record.mtax == '1' || record.mtax.toLowerCase().contains('include');

        double taxable = 0;
        if (isIncludeTax) {
          taxable = double.parse(
            ((subtotal - discAmt) / (1 + taxPer / 100)).toStringAsFixed(2),
          );
        } else {
          taxable = double.parse((subtotal - discAmt).toStringAsFixed(2));
        }

        double cgst = 0;
        double sgst = 0;
        double igst = 0;
        double taxAmt = 0;

        bool isCgstSgst =
            record.mtaxType == '1' ||
            record.mtaxType.toLowerCase().contains('cgst') ||
            record.mtaxType.toLowerCase().contains('local');
        if (isCgstSgst) {
          cgst = double.parse(
            (taxable * (taxPer / 2) / 100).toStringAsFixed(2),
          );
          sgst = double.parse(
            (taxable * (taxPer / 2) / 100).toStringAsFixed(2),
          );
          taxAmt = cgst + sgst;
        } else {
          igst = double.parse((taxable * taxPer / 100).toStringAsFixed(2));
          taxAmt = igst;
        }

        double total = 0;
        if (isIncludeTax) {
          total = double.parse((subtotal - discAmt).toStringAsFixed(2));
        } else {
          total = double.parse((taxable + taxAmt).toStringAsFixed(2));
        }

        item.taxable = taxable;
        item.tax = taxAmt;
        item.total = total;
        item.cgst = cgst;
        item.sgst = sgst;
        item.igst = igst;

        double newGrandTotal = record.items.fold(
          0.0,
          (sum, i) => sum + i.total,
        );
        double diff = newGrandTotal - oldGrandTotal;

        double currentTotal = double.tryParse(record.totalAfterTax) ?? 0;
        record.totalAfterTax = (currentTotal + diff).toStringAsFixed(2);

        double newTaxTotal = record.items.fold(0.0, (sum, i) => sum + i.tax);
        record.taxTotal = newTaxTotal.toStringAsFixed(2);

        double newDiscount = record.items.fold(0.0, (sum, i) => sum + i.disc);
        record.discount = newDiscount.toStringAsFixed(2);

        double paid = double.tryParse(record.amountPaid) ?? 0;
        double totalAmt = double.tryParse(record.totalAfterTax) ?? 0;
        record.amountDue = (totalAmt - paid).toStringAsFixed(2);

        notifyListeners();
      }
    }
  }

  // ── Reset ──────────────────────────────────────────────────────────────────
  void reset() {
    _taxTypes = [];
    _taxTypesLoading = false;
    _taxTypesError = null;
    _taxModes = [];
    _taxModesLoading = false;
    _taxModesError = null;
    _customerSearchResults = [];
    _customerSearchLoading = false;
    _customerSearchError = null;
    _products = [];
    _productsLoading = false;
    _productsError = null;
    _productSearchResults = [];
    _productSearchLoading = false;
    _productSearchError = null;
    _stockLocations = [];
    _stockLocationsLoading = false;
    _stockLocationsError = null;
    _payAccounts = [];
    _payAccountsLoading = false;
    _payAccountsError = null;
    _quotationList = [];
    _quotationListLoading = false;
    _quotationListError = null;
    _isSaving = false;
    _saveError = null;
    notifyListeners();
  }
}
