import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL
// ─────────────────────────────────────────────────────────────────────────────
class TaxTypeModel {
  final int id;
  final String value;
  final String name;

  const TaxTypeModel({
    required this.id,
    required this.value,
    required this.name,
  });

  factory TaxTypeModel.fromJson(Map<String, dynamic> json) => TaxTypeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    value: json['value']?.toString() ?? '',
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class TaxModeModel {
  final int id;
  final String name;

  const TaxModeModel({required this.id, required this.name});

  factory TaxModeModel.fromJson(Map<String, dynamic> json) => TaxModeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL
// ─────────────────────────────────────────────────────────────────────────────
class ProductModel {
  final String id;
  final String name;
  final String category;
  final double basePrice;
  final int stock;
  final double tax;

  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.basePrice,
    required this.stock,
    this.tax = 0.0,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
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

    return ProductModel(
      id: rawId,
      name: chosenName.isNotEmpty ? chosenName : 'Product #$rawId',
      category: (json['category'] ?? '').toString(),
      basePrice: double.tryParse((json['price'] ?? json['rate'] ?? '0').toString()) ?? 0,
      stock: int.tryParse((json['stock'] ?? '0').toString()) ?? 0,
      tax: double.tryParse((json['tax'] ?? json['tax_per'] ?? '0').toString()) ?? 0,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CUSTOMER MODEL
// ─────────────────────────────────────────────────────────────────────────────
class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String address;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) => CustomerModel(
    id: json['id'].toString(),
    name: json['name'].toString(),
    phone: (json['mobile'] ?? json['phone'] ?? '').toString(),
    address: (json['address'] ?? '').toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE ORDER RESULT
// ─────────────────────────────────────────────────────────────────────────────
class SaveOrderResult {
  final bool success;
  final int? lastId;
  final String message;

  const SaveOrderResult({
    required this.success,
    required this.message,
    this.lastId,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES ORDER ITEM MODEL  (from view-list API)
// ─────────────────────────────────────────────────────────────────────────────
class SalesOrderItemModel {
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
  final int subId;
  double taxable;

  SalesOrderItemModel({
    required this.pid,
    required this.pname,
    required this.price,
    required this.qty,
    required this.disc,
    required this.taxPer,
    required this.tax,
    required this.total,
    this.cgst = 0.0,
    this.sgst = 0.0,
    this.igst = 0.0,
    this.subId = 0,
    this.taxable = 0.0,
  });

  factory SalesOrderItemModel.fromJson(Map<String, dynamic> json) =>
      SalesOrderItemModel(
        pid: json['pid']?.toString() ?? '',
        pname: json['pname']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
        qty: double.tryParse(json['qty']?.toString() ?? '0') ?? 0,
        disc: double.tryParse(json['disc']?.toString() ?? '0') ?? 0,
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
        subId: int.tryParse(json['sub_id']?.toString() ?? '0') ?? 0,
        taxable: double.tryParse(json['taxable']?.toString() ?? '0') ?? 0.0,
      );

  // ── Correct on-the-fly recalculation (used for display) ────────────────────
  // price, qty, disc, taxPer are always stored correctly in DB.
  // tax & total stored in DB may be wrong (old orders) — so we recalculate.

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
//  SALES ORDER LIST MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SalesOrderListModel {
  final int id;
  final String date;
  final String dueDate;
  final String reference;
  final String vNo;
  final String taxMode;
  final String taxType;
  double discount;
  double taxTotal;
  double totalAfterTax;
  double round;
  final List<SalesOrderItemModel> items;
  final String cusId;
  final String cusName;
  final String cusPhone;
  final String cusAddress;
  final String printUrl;

  SalesOrderListModel({
    required this.id,
    required this.date,
    required this.dueDate,
    required this.reference,
    required this.vNo,
    required this.taxMode,
    required this.taxType,
    required this.discount,
    required this.taxTotal,
    required this.totalAfterTax,
    this.round = 0.0,
    required this.items,
    this.cusId = '',
    this.cusName = '',
    this.cusPhone = '',
    this.cusAddress = '',
    this.printUrl = '',
  });

  factory SalesOrderListModel.fromJson(
    Map<String, dynamic> json, {
    String customerName = '',
    String customerPhone = '',
    String customerAddress = '',
  }) {
    List<SalesOrderItemModel> itemList = [];
    final rawItems = json['items'] ?? json['subdata'];
    if (rawItems is List) {
      itemList = rawItems
          .map((e) => SalesOrderItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (rawItems is String && rawItems.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawItems);
        if (decoded is List) {
          itemList = decoded
              .map(
                (e) => SalesOrderItemModel.fromJson(e as Map<String, dynamic>),
              )
              .toList();
        }
      } catch (_) {}
    }

    return SalesOrderListModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      date: json['date']?.toString() ?? '',
      dueDate: json['due_date']?.toString() ?? '',
      reference: json['refr']?.toString() ?? '',
      vNo: json['v_no']?.toString() ?? '',
      taxMode: json['mtax_name']?.toString() ?? json['mtax']?.toString() ?? '1',
      taxType:
          json['mtax_type_name']?.toString() ??
          json['mtax_type']?.toString() ??
          '',
      discount: double.tryParse(json['Discount']?.toString() ?? '0') ?? 0,
      taxTotal: double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0,
      totalAfterTax:
          double.tryParse(json['totalaftertax']?.toString() ?? '0') ?? 0,
      round: double.tryParse(json['round']?.toString() ?? '0') ?? 0.0,
      items: itemList,
      cusId: json['cus_id']?.toString() ?? '',
      cusName: customerName,
      cusPhone: customerPhone,
      cusAddress: customerAddress,
      printUrl: json['print_url']?.toString() ?? '',
    );
  }

  SalesOrderListModel copyWithCustomer({
    required String name,
    required String phone,
    required String address,
  }) {
    return SalesOrderListModel(
      id: id,
      date: date,
      dueDate: dueDate,
      reference: reference,
      vNo: vNo,
      taxMode: taxMode,
      taxType: taxType,
      discount: discount,
      taxTotal: taxTotal,
      totalAfterTax: totalAfterTax,
      items: items,
      cusId: cusId,
      cusName: name,
      cusPhone: phone,
      cusAddress: address,
      printUrl: printUrl,
    );
  }

  String get customerName => cusName;
  String get phone => cusPhone;
  String get address => cusAddress;
  String get orderNo => 'SO-${id.toString().padLeft(4, '0')}';
  double get total => totalAfterTax;
  String get vehicleNo => vNo;
  String get vehicleType => '';
  String get dispatchLoc => '';
  String get shipLoc => '';
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES INVOICE LIST MODEL  (type 70)
// ─────────────────────────────────────────────────────────────────────────────
class SalesInvoiceListModel {
  final int id;
  final String date;
  final String dueDate;
  final String reference;
  final String vNo;
  final String payMode;
  final double discount;
  double taxTotal;
  double amountPaid;
  double amountDue;
  double totalAfterTax;
  final double round;
  final double adjustAmt;
  final String invoiceNo;
  final String cusId;
  final String cusName;
  final String cusPhone;
  final String cusAddress;
  final String type;
  final String taxType;
  final String taxMode;
  List<Map<String, String>> items;
  final String printUrl;

  SalesInvoiceListModel({
    required this.id,
    required this.date,
    required this.dueDate,
    required this.reference,
    required this.vNo,
    required this.payMode,
    required this.discount,
    required this.taxTotal,
    required this.amountPaid,
    required this.amountDue,
    required this.totalAfterTax,
    required this.round,
    required this.adjustAmt,
    required this.invoiceNo,
    required this.cusId,
    required this.cusName,
    required this.cusPhone,
    required this.cusAddress,
    this.type = 'SALES',
    this.taxType = '',
    this.taxMode = '',
    this.items = const [],
    this.printUrl = '',
  });

  factory SalesInvoiceListModel.fromJson(Map<String, dynamic> json) {
    String payModeStr = 'CASH';
    final tMode = json['t_mode']?.toString() ?? '1';
    if (tMode == '2') {
      payModeStr = 'CARD';
    } else if (tMode == '3') {
      payModeStr = 'UPI';
    } else if (tMode == '4') {
      payModeStr = 'CREDIT';
    }

    final rawItems = json['items'];
    List<Map<String, String>> parsedItems = [];
    if (rawItems is List) {
      for (var item in rawItems) {
        if (item is Map) {
          // ✅ FIX: 'pname' key சேர்க்கப்பட்டது + அனைத்து fields சேர்க்கப்பட்டன
          parsedItems.add({
            'pname':
                item['pname']?.toString() ?? item['name']?.toString() ?? 'Item',
            'name':
                item['pname']?.toString() ?? item['name']?.toString() ?? 'Item',
            'pid': item['pid']?.toString() ?? '',
            'qty': item['qty']?.toString() ?? '1',
            'price':
                item['price']?.toString() ?? item['pprice']?.toString() ?? '0',
            'tax_per': item['tax_per']?.toString() ?? '0',
            'tax':
                item['tax']?.toString() ??
                item['taxamt']?.toString() ??
                item['tax_amt']?.toString() ??
                '0',
            'taxable': item['taxable']?.toString() ?? '0',
            'totalaftertax':
                item['totalaftertax']?.toString() ??
                item['total']?.toString() ??
                '0',
            'total':
                item['totalaftertax']?.toString() ??
                item['total']?.toString() ??
                '0',
            'cgst': item['cgst']?.toString() ?? '0',
            'sgst': item['sgst']?.toString() ?? '0',
            'igst': item['igst']?.toString() ?? '0',
            'dis': item['dis']?.toString() ?? '0',
            'disc': item['disc']?.toString() ?? '0',
            'sub_id': item['sub_id']?.toString() ?? '',
            'batch': item['batch']?.toString() ?? '',
          });
        }
      }
    }

    return SalesInvoiceListModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      invoiceNo: (() {
        final invNo = json['invoice_no']?.toString() ?? '';
        if (invNo.isNotEmpty) return invNo;
        final sno = json['sno']?.toString() ?? '';
        if (sno.isNotEmpty) return '26-27/R-${sno.padLeft(4, '0')}';
        return '';
      })(),
      date: json['date']?.toString() ?? '',
      dueDate: json['due_date']?.toString() ?? '',
      reference: json['refr']?.toString() ?? '',
      vNo: json['v_no']?.toString() ?? '',
      payMode: payModeStr,
      discount: double.tryParse(json['Discount']?.toString() ?? '0') ?? 0,
      taxTotal: double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0,
      amountPaid: double.tryParse(json['amountpaid']?.toString() ?? '0') ?? 0,
      amountDue: double.tryParse(json['amountdue']?.toString() ?? '0') ?? 0,
      totalAfterTax:
          double.tryParse(json['totalaftertax']?.toString() ?? '0') ?? 0,
      round: double.tryParse(json['round']?.toString() ?? '0') ?? 0,
      adjustAmt: double.tryParse(json['adjust_amt']?.toString() ?? '0') ?? 0,
      cusId: json['cus_id']?.toString() ?? '',
      cusName: json['name']?.toString() ?? '',
      cusPhone: json['mobile']?.toString() ?? '',
      cusAddress: json['address']?.toString() ?? '',
      type: json['s_type']?.toString() ?? '1',
      taxType:
          json['mtax_type_name']?.toString() ??
          json['mtax_type']?.toString() ??
          '',
      taxMode: json['tax_mode']?.toString() ?? json['mtax_name']?.toString() ?? json['mtax']?.toString() ?? '1',
      items: parsedItems,
      printUrl: json['print_url']?.toString() ?? '',
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class TaxTypeProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type State ─────────────────────────────────────────────────────────
  List<TaxTypeModel> _taxTypes = [];
  bool _isLoading = false;
  String? _error;

  // ── Tax Mode State (type 55) ───────────────────────────────────────────────
  List<TaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  String? _taxModesError;

  // ── Save Order State ───────────────────────────────────────────────────────
  bool _isSaving = false;
  String? _saveError;

  // ── Product State (type 47 — full list) ───────────────────────────────────
  List<ProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;

  // ── Product Search State (type 57 — live search) ──────────────────────────
  List<ProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;

  // ── Customer State (full list — type 48) ──────────────────────────────────
  List<CustomerModel> _customers = [];
  bool _customersLoading = false;
  String? _customersError;

  // ── Customer Search State (live search — type 56) ─────────────────────────
  List<CustomerModel> _customerSearchResults = [];
  bool _customerSearchLoading = false;
  String? _customerSearchError;

  // ── Sales Order List State ─────────────────────────────────────────────────
  List<SalesOrderListModel> _salesOrders = [];
  bool _salesOrdersLoading = false;
  String? _salesOrdersError;
  int _soTotalOrders = 0;

  // ── Sales Invoice List State (type 70) ────────────────────────────────────
  List<SalesInvoiceListModel> _salesInvoices = [];
  bool _salesInvoicesLoading = false;
  String? _salesInvoicesError;

  // ── Per-customer Sales Orders Map ─────────────────────────────────────────
  final Map<String, List<SalesOrderListModel>> _customerOrdersMap = {};
  final Map<String, bool> _customerOrdersLoadingMap = {};

  // ── Customer cache ─────────────────────────────────────────────────────────
  final Map<String, CustomerModel> _customerCache = {};

  // ── Getters ────────────────────────────────────────────────────────────────
  List<TaxTypeModel> get taxTypes => _taxTypes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<TaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;
  String? get taxModesError => _taxModesError;
  List<String> get taxModeNames => _taxModes.map((t) => t.name).toList();

  bool get isSaving => _isSaving;
  String? get saveError => _saveError;
  List<ProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  List<ProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;
  List<CustomerModel> get customers => _customers;
  bool get customersLoading => _customersLoading;
  String? get customersError => _customersError;

  List<CustomerModel> get customerSearchResults => _customerSearchResults;
  bool get customerSearchLoading => _customerSearchLoading;
  String? get customerSearchError => _customerSearchError;

  List<SalesOrderListModel> get salesOrders => _salesOrders;
  bool get salesOrdersLoading => _salesOrdersLoading;
  String? get salesOrdersError => _salesOrdersError;
  int get soTotalOrders => _soTotalOrders;

  List<SalesInvoiceListModel> get salesInvoices => _salesInvoices;
  bool get salesInvoicesLoading => _salesInvoicesLoading;
  String? get salesInvoicesError => _salesInvoicesError;

  Map<String, List<SalesOrderListModel>> get customerOrdersMap =>
      _customerOrdersMap;
  Map<String, bool> get customerOrdersLoadingMap => _customerOrdersLoadingMap;

  List<String> get taxTypeNames => _taxTypes.map((t) => t.name).toList();

  // ── Fetch Tax Types ────────────────────────────────────────────────────────
  Future<void> fetchTaxTypes() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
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

      debugPrint('[SO] TAX TYPE REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _taxTypes = (json['data'] as List<dynamic>? ?? [])
              .map((e) => TaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _error = null;
        } else {
          _error = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _error = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Network error: $e';
    } finally {
      _isLoading = false;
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

      debugPrint('[SO] TAX MODE REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] TAX MODE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _taxModes = (json['data'] as List<dynamic>? ?? [])
              .map((e) => TaxModeModel.fromJson(e as Map<String, dynamic>))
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

  // ── Fetch Products ─────────────────────────────────────────────────────────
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

      debugPrint('[SO] PRODUCTS REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      // Printing only the last 10 items in debugPrint as requested
      // debugPrint('[SO] PRODUCTS RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _products = (json['data'] as List<dynamic>? ?? [])
              .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productsError = null;
          final last10 = _products.reversed.take(10).map((p) => p.name).toList();
          debugPrint('✅ [SO] PRODUCTS (Last 10 Added): $last10');
        } else {
          _productsError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _productsError = 'Network error: $e';
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Customers (full list — type 48) ──────────────────────────────────
  Future<void> fetchCustomers() async {
    if (_customersLoading) return;
    _customersLoading = true;
    _customersError = null;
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

      debugPrint('[SO] CUSTOMERS REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] CUSTOMERS RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _customers = (json['data'] as List<dynamic>? ?? [])
              .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
              .toList();
          for (final c in _customers) {
            _customerCache[c.id] = c;
          }
          _customersError = null;
        } else {
          _customersError = json['message']?.toString() ?? 'API returned error';
        }
      } else {
        _customersError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _customersError = 'Network error: $e';
    } finally {
      _customersLoading = false;
      notifyListeners();
    }
  }

  // ── Search Customers (live search — type 56) ───────────────────────────────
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

      debugPrint('[SO] CUSTOMER SEARCH REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] CUSTOMER SEARCH RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _customerSearchResults = (json['data'] as List<dynamic>? ?? [])
              .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
              .toList();
          for (final c in _customerSearchResults) {
            _customerCache[c.id] = c;
          }
          _customerSearchError = null;
        } else {
          _customerSearchResults = [];
          _customerSearchError = json['message']?.toString() ?? 'No results';
        }
      } else {
        _customerSearchResults = [];
        _customerSearchError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _customerSearchResults = [];
      _customerSearchError = 'Network error: $e';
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

  void clearProductSearch() {
    _productSearchResults = _products.length > 10
        ? _products.reversed.take(10).toList()
        : _products.reversed.toList();
    _productSearchLoading = false;
    _productSearchError = null;
    notifyListeners();
  }

  // ── Search Products Online (type 57) ──────────────────────────────────────
  Future<void> searchProductsOnline({required String query}) async {
    final q = query.trim();

    if (q.isEmpty) {
      _productSearchResults = _products.length > 10
          ? _products.reversed.take(10).toList()
          : _products.reversed.toList();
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
        'lt': lt.toString(),
        'ln': ln.toString(),
        'search': q,
      };

      debugPrint('[SO] PRODUCT SEARCH REQUEST (57): $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      // Printing only a summary in debugPrint to prevent console lag
      // debugPrint('[SO] PRODUCT SEARCH RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _productSearchResults = (json['data'] as List<dynamic>? ?? [])
              .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint(
            '✅ [SO] Product search results: ${_productSearchResults.length}',
          );
        } else {
          _productSearchResults = [];
          _productSearchError = json['message']?.toString() ?? 'No results';
        }
      } else {
        _productSearchResults = [];
        _productSearchError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _productSearchResults = [];
      _productSearchError = 'Network error: $e';
      debugPrint('❌ [SO] Product search exception: $e');
    } finally {
      _productSearchLoading = false;
      notifyListeners();
    }
  }



  // ── Fetch Sales Orders List (type 50) ──────────────────────────────────────
  Future<void> fetchSalesOrders({String cusId = ''}) async {
    if (cusId.isNotEmpty) {
      if (_customerOrdersLoadingMap[cusId] == true) return;
      _customerOrdersLoadingMap[cusId] = true;
      notifyListeners();
    } else {
      if (_salesOrdersLoading) return;
      _salesOrdersLoading = true;
      _salesOrdersError = null;
      notifyListeners();
    }

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '50',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        if (cusId.isNotEmpty) 'cus_id': cusId,
      };

      debugPrint('[SO] SALES ORDERS LIST REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] SALES ORDERS LIST RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        if (json['status'] == 'success') {
          final List<dynamic> data = json['orders'] as List<dynamic>? ?? [];

          final customerJson = json['customer'] as Map<String, dynamic>? ?? {};
          final apiCusName = customerJson['name']?.toString() ?? '';
          final apiCusPhone = customerJson['mobile']?.toString() ?? '';
          final apiCusAddress = customerJson['address']?.toString() ?? '';

          if (cusId.isNotEmpty && apiCusName.isNotEmpty) {
            _customerCache[cusId] = CustomerModel(
              id: cusId,
              name: apiCusName,
              phone: apiCusPhone,
              address: apiCusAddress,
            );
          }

          final List<SalesOrderListModel> orders = data.map((e) {
            final orderJson = e as Map<String, dynamic>;
            final orderCusId = orderJson['cus_id']?.toString() ?? cusId;

            String resolvedName = '';
            String resolvedPhone = '';
            String resolvedAddress = '';

            if (apiCusName.isNotEmpty) {
              resolvedName = apiCusName;
              resolvedPhone = apiCusPhone;
              resolvedAddress = apiCusAddress;
            } else if (_customerCache.containsKey(orderCusId)) {
              final cached = _customerCache[orderCusId]!;
              resolvedName = cached.name;
              resolvedPhone = cached.phone;
              resolvedAddress = cached.address;
            }

            return SalesOrderListModel.fromJson(
              orderJson,
              customerName: resolvedName,
              customerPhone: resolvedPhone,
              customerAddress: resolvedAddress,
            );
          }).toList();

          if (cusId.isNotEmpty) {
            _customerOrdersMap[cusId] = orders;
          } else {
            _soTotalOrders =
                int.tryParse(json['total_orders']?.toString() ?? '0') ?? 0;
            _salesOrders = orders;
            _salesOrdersError = null;
          }
        } else {
          final msg = json['message']?.toString() ?? 'API returned error';
          if (cusId.isNotEmpty) {
            _customerOrdersMap[cusId] = [];
          } else {
            _salesOrdersError = msg;
          }
        }
      } else {
        final msg = 'Server error: ${response.statusCode}';
        if (cusId.isNotEmpty) {
          _customerOrdersMap[cusId] = [];
        } else {
          _salesOrdersError = msg;
        }
      }
    } catch (e) {
      final msg = 'Network error: $e';
      if (cusId.isNotEmpty) {
        _customerOrdersMap[cusId] = [];
      } else {
        _salesOrdersError = msg;
      }
    } finally {
      if (cusId.isNotEmpty) {
        _customerOrdersLoadingMap[cusId] = false;
      } else {
        _salesOrdersLoading = false;
      }
      notifyListeners();
    }
  }

  // ── Fetch Sales Orders for VIEW LIST (type 70, form: sm_main_form_57) ──────
  Future<void> fetchSalesOrdersByAppUid([String appUid = '']) async {
    if (_salesOrdersLoading) return;
    _salesOrdersLoading = true;
    _salesOrdersError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final body = {
        'cid': cid.toString(),
        'type': '70',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'form': 'sm_main_form_57',
        'select': 'sm_main_form_57.,sm_main_form_57_1.',
        'join':
            'INNER JOIN sm_main_form_57_1 ON sm_main_form_57.id = sm_main_form_57_1.mid',
      };

      debugPrint('[SO] VIEW LIST REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] VIEW LIST RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];

          _salesOrders = data.map((e) {
            final row = e as Map<String, dynamic>;
            return SalesOrderListModel.fromJson(
              row,
              customerName: row['name']?.toString() ?? '',
              customerPhone: row['mobile']?.toString() ?? '',
              customerAddress: row['address']?.toString() ?? '',
            );
          }).toList();

          _salesOrders.sort((a, b) => b.id.compareTo(a.id));
          _salesOrdersError = null;
          debugPrint('✅ [SO] View list loaded: ${_salesOrders.length}');
        } else {
          _salesOrdersError = json['message']?.toString() ?? 'API error';
          debugPrint('❌ [SO] View list API error: $_salesOrdersError');
        }
      } else {
        _salesOrdersError = 'Server error: ${response.statusCode}';
        debugPrint('❌ [SO] View list HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      _salesOrdersError = 'Network error: $e';
      debugPrint('❌ [SO] View list exception: $e');
    } finally {
      _salesOrdersLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Sales Invoices (type 70, form: sm_main_form_53) ─────────────────
  Future<void> fetchSalesInvoices({String? fromDate, String? toDate}) async {
    if (_salesInvoicesLoading) return;
    _salesInvoicesLoading = true;
    _salesInvoicesError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();

      final body = {
        'cid': cid == 0 ? '' : cid.toString(),
        'uid': uid.isEmpty ? '2' : uid,
        'type': '70',
        'device_id': '123',
        'lt': '123',
        'ln': '123',
        'form': 'sm_main_form_53',
        'select': 'sm_main_form_53.,sm_main_form_53_1.',
        'join':
            'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
      };

      if (fromDate != null && toDate != null) {
        body['where'] = "sm_main_form_53.date BETWEEN '$fromDate' AND '$toDate'";
      } else {
        final today = DateTime.now().toIso8601String().split('T')[0];
        body['where'] = "sm_main_form_53.date BETWEEN '$today' AND '$today'";
      }

      debugPrint('[SO] SALES INVOICES REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 600));

      debugPrint(
        '[SO] SALES INVOICES RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final result = await compute(_parseSalesInvoicesIsolate, response.body);
        if (result['error'] == false) {
          _salesInvoices = result['data'] as List<SalesInvoiceListModel>;
          _salesInvoicesError = null;
          debugPrint('✅ [SO] Sales invoices loaded: ${_salesInvoices.length}');
        } else {
          _salesInvoicesError = result['message']?.toString() ?? 'API error';
        }
      } else {
        _salesInvoicesError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      debugPrint('❌ [SO] fetchSalesInvoices error: $e');
      _salesInvoicesError = 'Network error: $e';
    } finally {
      _salesInvoicesLoading = false;
      notifyListeners();
    }
  }

  // ── Save Sales Order (type 43) ─────────────────────────────────────────────
  Future<SaveOrderResult> saveSalesOrder({
    required String cusId,
    required String name,
    required String mobile,
    required String address,
    required String date,
    required String dueDate,
    required String reference,
    required String discount,
    required String totalAfterTax,
    required String taxTotal,
    required String dispatchLoc,
    required String shipLoc,
    required String vNo,
    required String vType,
    required String taxTypeName,
    required String taxModeName,
    required String round,
    required List<Map<String, dynamic>> items,
  }) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final taxModeModel = getTaxModeByName(taxModeName);
      final mtax = taxModeModel != null
          ? taxModeModel.id.toString()
          : (taxModeName.toLowerCase().contains('include') ? '1' : '2');

      final taxModel = getByName(taxTypeName);
      final mtaxType = taxModel != null ? taxModel.id.toString() : '1';

      final body = {
        'cid': cid.toString(),
        'type': '43',
        'uid': uid.toString(),
        'cus_id': cusId,
        'cust_id': cusId,
        'name': name,
        'mobile': mobile,
        'address': address,
        'date': date,
        'due_date': dueDate,
        'refr': reference,
        'Discount': discount,
        'round': round,
        'totalaftertax': totalAfterTax,
        'taxtotal': taxTotal,
        'dispatch_loc': dispatchLoc,
        'ship_loc': shipLoc,
        'v_no': vNo,
        'v_type': vType,
        'mtax': mtax,
        'mtax_type': mtaxType,
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'data': jsonEncode(items),
      };

      debugPrint('[SO] SAVE REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] SAVE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final isSuccess = json['status'] == 'success';
        final lastId = isSuccess
            ? int.tryParse(json['last_id'].toString())
            : null;
        final message =
            json['message']?.toString() ??
            (isSuccess ? 'Saved successfully' : 'Failed to save');

        if (isSuccess) {
          final savedData = json['data'] as Map<String, dynamic>? ?? {};
          final savedCusName = savedData['name']?.toString() ?? '';
          final savedCusMobile = savedData['mobile']?.toString() ?? '';
          final savedCusAddress = savedData['address']?.toString() ?? '';
          if (savedCusName.isNotEmpty) {
            _customerCache[cusId] = CustomerModel(
              id: cusId,
              name: savedCusName,
              phone: savedCusMobile,
              address: savedCusAddress,
            );
          }
          _customerOrdersMap.remove(cusId);
          _salesOrders = [];
          debugPrint('✅ [SO] Saved — last_id: $lastId');
        } else {
          _saveError = message;
        }

        return SaveOrderResult(
          success: isSuccess,
          lastId: lastId,
          message: message,
        );
      } else {
        _saveError = 'Server error: ${response.statusCode}';
        return SaveOrderResult(success: false, message: _saveError!);
      }
    } catch (e) {
      _saveError = 'Network error: $e';
      return SaveOrderResult(success: false, message: _saveError!);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ── Save Sales Invoice (type 45) ───────────────────────────────────────────
  Future<SaveOrderResult> saveSalesInvoice({
    required String cusId,
    required String date,
    required String dueDate,
    required String reference,
    required String discount,
    required String totalAfterTax,
    required String taxTotal,
    required String type1,
    required String amountPaid,
    required String amountDue,
    required String payType,
    String payAcc = '3',
    required String vNo,
    required String location,
    required String round,
    required List<Map<String, dynamic>> items,
    String freight = '0',
    String adjust = '',
    String adjustAmt = '0',
    String mtax = '1',
    String cgst = '1',
    String igst = '1',
    String sgst = '2',
    String tcs = '0',
    String name = '',
    String mobile = '',
    String address = '',
    String sType = '',
    String msType = '',
    String mtaxType = '',
  }) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '45',
        'uid': uid.toString(),
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'cus_id': cusId,
        'date': date,
        'due_date': dueDate,
        'refr': reference,
        'round': round,
        'totalaftertax': totalAfterTax,
        'taxtotal': taxTotal,
        'type1': type1,
        'amountpaid': amountPaid,
        'amountdue': amountDue,
        'Discount': discount,
        'pay_type': payType,
        't_mode': payType,
        'pay_acc': payAcc,
        'v_no': vNo,
        'location': location,
        'freight': freight,
        'adjust': adjust,
        'adjust_amt': adjustAmt,
        'mtax': mtax,
        'mtax_type': mtaxType,
        'cgst': cgst,
        'igst': igst,
        'sgst': sgst,
        'tcs': tcs,
        's_type': sType,
        'ms_type': msType,
        'name': name,
        'mobile': mobile,
        'address': address,
        'disount': discount,
        'data': jsonEncode(items),
      };

      debugPrint('[SO] SAVE INVOICE REQUEST: $body');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[SO] SAVE INVOICE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final isSuccess = json['error'] == false || json['status'] == 'success';
        final lastId = isSuccess
            ? int.tryParse(json['last_id'].toString())
            : null;
        final message =
            json['message']?.toString() ??
            (isSuccess ? 'Saved successfully' : 'Failed to save');

        if (!isSuccess) _saveError = message;

        return SaveOrderResult(
          success: isSuccess,
          lastId: lastId,
          message: message,
        );
      } else {
        _saveError = 'Server error: ${response.statusCode}';
        return SaveOrderResult(success: false, message: _saveError!);
      }
    } catch (e) {
      _saveError = 'Network error: $e';
      return SaveOrderResult(success: false, message: _saveError!);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void deleteSalesOrderSubItem(int recordId, int itemIndex) {
    final idx = _salesOrders.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _salesOrders[idx];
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

        record.totalAfterTax = record.totalAfterTax + diff;

        double newTaxTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.tax,
        );
        record.taxTotal = newTaxTotal;

        double newDiscount = record.items.fold(
          0.0,
          (sum, item) => sum + item.disc,
        );
        record.discount = newDiscount;

        notifyListeners();
      }
    }
  }

  void editSalesOrderSubItem(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    final idx = _salesOrders.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _salesOrders[idx];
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
            record.taxMode.toLowerCase().contains('include') ||
            record.taxMode == '1';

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
            record.taxType.toLowerCase().contains('cgst') ||
            record.taxType.toLowerCase().contains('local') ||
            record.taxType == '1';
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

        record.totalAfterTax = record.totalAfterTax + diff;

        double newTaxTotal = record.items.fold(0.0, (sum, i) => sum + i.tax);
        record.taxTotal = newTaxTotal;

        double newDiscount = record.items.fold(0.0, (sum, i) => sum + i.disc);
        record.discount = newDiscount;

        notifyListeners();
      }
    }
  }

  void deleteSalesInvoiceSubItem(int recordId, int itemIndex) {
    final idx = _salesInvoices.indexWhere((r) => r.id == recordId);
    if (idx == -1) return;
    final record = _salesInvoices[idx];
    if (itemIndex < 0 || itemIndex >= record.items.length) return;

    record.items.removeAt(itemIndex);

    double newTotal = record.items.fold(
      0.0,
      (sum, item) =>
          sum +
          (double.tryParse(item['totalaftertax'] ?? item['total'] ?? '0') ?? 0),
    );
    double newTax = record.items.fold(
      0.0,
      (sum, item) => sum + (double.tryParse(item['tax'] ?? '0') ?? 0),
    );
    record.totalAfterTax = newTotal;
    record.taxTotal = newTax;
    notifyListeners();
  }

  void editSalesInvoiceSubItem(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    final idx = _salesInvoices.indexWhere((r) => r.id == recordId);
    if (idx == -1) return;
    final record = _salesInvoices[idx];
    if (itemIndex < 0 || itemIndex >= record.items.length) return;

    final item = record.items[itemIndex];
    double qty = double.tryParse(item['qty'] ?? '1') ?? 1;
    double subtotal = price * qty;
    double discAmt = disc;

    bool isInclude =
        record.taxMode.toLowerCase().contains('include') ||
        record.taxMode == '1';
    double taxable = 0;
    if (isInclude) {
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
        record.taxType.toLowerCase().contains('cgst') ||
        record.taxType.toLowerCase().contains('local') ||
        record.taxType == '1';
    if (isCgstSgst) {
      cgst = double.parse((taxable * (taxPer / 2) / 100).toStringAsFixed(2));
      sgst = double.parse((taxable * (taxPer / 2) / 100).toStringAsFixed(2));
      taxAmt = cgst + sgst;
    } else {
      igst = double.parse((taxable * taxPer / 100).toStringAsFixed(2));
      taxAmt = igst;
    }

    double total = 0;
    if (isInclude) {
      total = double.parse((subtotal - discAmt).toStringAsFixed(2));
    } else {
      total = double.parse((taxable + taxAmt).toStringAsFixed(2));
    }

    item['price'] = price.toStringAsFixed(2);
    item['disc'] = disc.toStringAsFixed(2);
    item['tax_per'] = taxPer.toStringAsFixed(0);
    item['tax'] = taxAmt.toStringAsFixed(2);
    item['taxable'] = taxable.toStringAsFixed(2);
    item['total'] = total.toStringAsFixed(2);
    item['totalaftertax'] = total.toStringAsFixed(2);
    item['cgst'] = cgst.toStringAsFixed(2);
    item['sgst'] = sgst.toStringAsFixed(2);
    item['igst'] = igst.toStringAsFixed(2);

    double newTotal = record.items.fold(
      0.0,
      (sum, i) =>
          sum + (double.tryParse(i['totalaftertax'] ?? i['total'] ?? '0') ?? 0),
    );
    double newTax = record.items.fold(
      0.0,
      (sum, i) => sum + (double.tryParse(i['tax'] ?? '0') ?? 0),
    );
    record.totalAfterTax = newTotal;
    record.taxTotal = newTax;
    notifyListeners();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  TaxTypeModel? getByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;

  TaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;

  CustomerModel? getCachedCustomer(String id) => _customerCache[id];

  void reset() {
    _taxTypes = [];
    _isLoading = false;
    _error = null;
    _taxModes = [];
    _taxModesLoading = false;
    _taxModesError = null;
    _isSaving = false;
    _saveError = null;
    _products = [];
    _productsLoading = false;
    _productsError = null;
    _productSearchResults = [];
    _productSearchLoading = false;
    _productSearchError = null;
    _customers = [];
    _customersLoading = false;
    _customersError = null;
    _customerSearchResults = [];
    _customerSearchLoading = false;
    _customerSearchError = null;
    _salesOrders = [];
    _salesOrdersLoading = false;
    _salesOrdersError = null;
    _soTotalOrders = 0;
    _salesInvoices = [];
    _salesInvoicesLoading = false;
    _salesInvoicesError = null;
    _customerOrdersMap.clear();
    _customerOrdersLoadingMap.clear();
    _customerCache.clear();
    notifyListeners();
  }
}

Map<String, dynamic> _parseSalesInvoicesIsolate(String responseBody) {
  try {
    final json = jsonDecode(responseBody) as Map<String, dynamic>;
    if (json['error'] == false) {
      final list = (json['data'] as List<dynamic>? ?? [])
          .map((e) => SalesInvoiceListModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return {'error': false, 'data': list, 'message': ''};
    }
    return {'error': true, 'message': json['message'] ?? 'API error'};
  } catch (e) {
    return {'error': true, 'message': 'JSON Parse Error: $e'};
  }
}
