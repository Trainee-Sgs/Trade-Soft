import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  LOCATION MODEL  (type 58)
// ─────────────────────────────────────────────────────────────────────────────
class GrnLocationModel {
  final int id;
  final String name;
  const GrnLocationModel({required this.id, required this.name});
  factory GrnLocationModel.fromJson(Map<String, dynamic> json) =>
      GrnLocationModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString().trim(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class GrnTaxTypeModel {
  final int id;
  final String name;
  const GrnTaxTypeModel({required this.id, required this.name});
  factory GrnTaxTypeModel.fromJson(Map<String, dynamic> json) =>
      GrnTaxTypeModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class GrnTaxModeModel {
  final int id;
  final String name;
  const GrnTaxModeModel({required this.id, required this.name});
  factory GrnTaxModeModel.fromJson(Map<String, dynamic> json) =>
      GrnTaxModeModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47)
// ─────────────────────────────────────────────────────────────────────────────
class GrnProductModel {
  final int id;
  final String name;
  final int tax;

  const GrnProductModel({
    required this.id,
    required this.name,
    required this.tax,
  });

  factory GrnProductModel.fromJson(Map<String, dynamic> json) =>
      GrnProductModel(
        id: int.tryParse((json['id'] ?? '').toString()) ?? 0,
        name: (json['name'] ?? json['pname'] ?? '').toString(),
        tax: int.tryParse(json['tax']?.toString() ?? '0') ?? 0,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SUPPLIER MODEL  (type 73)
// ─────────────────────────────────────────────────────────────────────────────
class GrnSupplierModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const GrnSupplierModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory GrnSupplierModel.fromJson(Map<String, dynamic> json) =>
      GrnSupplierModel(
        id: json['id'].toString(),
        name: json['name'].toString(),
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  GRN SUB ITEM RECORD  (order item inside a GRN record)
// ─────────────────────────────────────────────────────────────────────────────
class GrnSubItemRecord {
  final int id;
  final String productName;
  final String batch;
  double price;
  double salesPrice;
  double qty;
  double taxPer;
  double taxAmt;
  double taxableAmt;
  double cgst;
  double sgst;
  double igst;
  double discAmt;
  double total;

  GrnSubItemRecord({
    required this.id,
    required this.productName,
    required this.batch,
    required this.price,
    required this.salesPrice,
    required this.qty,
    required this.taxPer,
    required this.taxAmt,
    required this.taxableAmt,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.discAmt,
    required this.total,
  });

  factory GrnSubItemRecord.fromJson(Map<String, dynamic> json) {
    final int idVal = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
    final String pnameVal = json['pname']?.toString() ?? '';
    final String batchVal = json['batch']?.toString() ?? '';
    final double priceVal =
        double.tryParse(json['price']?.toString() ?? '0') ?? 0;
    final double salesPriceVal =
        double.tryParse(json['fprice']?.toString() ?? '0') ?? 0;
    final double qtyVal = double.tryParse(json['qty']?.toString() ?? '0') ?? 0;
    final double taxPerVal =
        double.tryParse(json['tax_per']?.toString() ?? '0') ?? 0;
    final double discAmtVal =
        double.tryParse(json['disc']?.toString() ?? '0') ?? 0;

    // Use API-provided totalaftertax > total as the item total
    final double apiTotalAfterTax =
        double.tryParse(json['totalaftertax']?.toString() ?? '0') ?? 0;
    final double apiTotal =
        double.tryParse(json['total']?.toString() ?? '0') ?? 0;

    // Item total: prefer totalaftertax, else total
    double totalVal = apiTotalAfterTax > 0 ? apiTotalAfterTax : apiTotal;

    // Recalculate taxableAmt and taxAmt from price/qty/taxPer/disc
    // This avoids relying on potentially per-unit vs per-total ambiguity in API fields.
    final double netPrice =
        priceVal - discAmtVal; // price after discount per unit
    double taxableAmtVal;
    double taxAmtVal;

    if (totalVal > 0 && taxPerVal > 0) {
      // Back-calculate from the known total:
      // Exclude-tax total = taxableAmt * (1 + taxPer/100)
      // => taxableAmt = total / (1 + taxPer/100)
      taxableAmtVal = totalVal / (1 + taxPerVal / 100);
      taxAmtVal = totalVal - taxableAmtVal;
    } else if (netPrice > 0 && qtyVal > 0) {
      // Fallback: compute from price Ã— qty
      taxableAmtVal = netPrice * qtyVal;
      taxAmtVal = taxableAmtVal * taxPerVal / 100;
      if (totalVal == 0) {
        totalVal = taxableAmtVal + taxAmtVal;
      }
    } else {
      taxableAmtVal = double.tryParse(json['taxable']?.toString() ?? '0') ?? 0;
      taxAmtVal = double.tryParse(json['tax']?.toString() ?? '0') ?? 0;
    }

    // CGST/SGST/IGST — use API values if present, else distribute from taxAmt
    double cgstVal = double.tryParse(json['cgst']?.toString() ?? '0') ?? 0;
    double sgstVal = double.tryParse(json['sgst']?.toString() ?? '0') ?? 0;
    double igstVal = double.tryParse(json['igst']?.toString() ?? '0') ?? 0;

    return GrnSubItemRecord(
      id: idVal,
      productName: pnameVal,
      batch: batchVal,
      price: priceVal,
      salesPrice: salesPriceVal,
      qty: qtyVal,
      taxPer: taxPerVal,
      taxAmt: taxAmtVal,
      taxableAmt: taxableAmtVal,
      cgst: cgstVal,
      sgst: sgstVal,
      igst: igstVal,
      discAmt: discAmtVal,
      total: totalVal,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  GRN RECORD MODEL  (type 70)
// ─────────────────────────────────────────────────────────────────────────────
class GrnRecord {
  final int id;
  final String supplier;
  final String phone;
  final String address;
  final String gstin;
  final String date;
  final String poRef;
  double total;

  // ── Extended fields ────────────────────────────────────────────────────────
  double subTotal;
  double taxTotal;
  final double freight;
  final double others;
  final double roundOff;
  double discount;
  final double amountPaid;
  final int discType; // 1 = %, 2 = \u20B9
  final int grnType; // 1 = Delivery, 2 = Return
  final String taxTypeName;
  final String taxModeName;
  final String remark;
  final String paymentMethod;
  final String deliveryStatus;
  final String stockLoc;
  final int taxInc; // 1 = Include Tax, 0 = Exclude Tax
  final String printUrl;
  final List<GrnSubItemRecord> _items;
  List<GrnSubItemRecord> get items => _items;

  GrnRecord({
    required this.id,
    required this.supplier,
    required this.phone,
    required this.address,
    required this.gstin,
    required this.date,
    required this.poRef,
    required this.total,
    this.subTotal = 0,
    this.taxTotal = 0,
    this.freight = 0,
    this.others = 0,
    this.roundOff = 0,
    this.discount = 0,
    this.amountPaid = 0,
    this.discType = 1,
    this.grnType = 1,
    this.taxTypeName = '',
    this.taxModeName = '',
    this.remark = '',
    this.paymentMethod = '',
    this.deliveryStatus = '',
    this.stockLoc = '',
    this.taxInc = 1,
    this.printUrl = '',
    List<GrnSubItemRecord>? items,
  }) : _items = items != null ? List<GrnSubItemRecord>.from(items) : [];

  /// "Delivery" or "Return"
  String get grnTypeLabel => grnType == 2 ? 'Return' : 'Delivery';

  /// "%" or "\u20B9"
  String get discTypeLabel => discType == 2 ? '\u20B9' : '%';

  factory GrnRecord.fromJson(Map<String, dynamic> json) {
    // Parse sub-items — supports both list and JSON-encoded string
    List<GrnSubItemRecord> parsedItems = [];
    final rawSub = json['subdata'] ?? json['items'];
    if (rawSub is List) {
      parsedItems = rawSub
          .map((e) => GrnSubItemRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (rawSub is String && rawSub.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSub);
        if (decoded is List) {
          parsedItems = decoded
              .map((e) => GrnSubItemRecord.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final double parsedTotal =
        double.tryParse(
          json['totalaftertax']?.toString() ?? json['total']?.toString() ?? '0',
        ) ??
        0;
    final double parsedSubTotal =
        double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0;
    final double parsedTaxTotal =
        double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0;

    final double freightVal =
        double.tryParse(json['freight']?.toString() ?? '0') ?? 0;
    final double otherVal =
        double.tryParse(json['other']?.toString() ?? '0') ?? 0;
    final double roundVal =
        double.tryParse(json['round']?.toString() ?? '0') ?? 0;
    final double discountVal =
        double.tryParse(
          json['discount']?.toString() ?? json['Discount']?.toString() ?? '0',
        ) ??
        0;
    final int discTypeVal =
        int.tryParse(json['sdtype']?.toString() ?? '1') ?? 1;
    final int taxIncVal =
        int.tryParse(
          json['tax_inc']?.toString() ?? json['mtax']?.toString() ?? '',
        ) ??
        (json['tax_mode_name']?.toString().toLowerCase().contains('include') ==
                    true ||
                json['tax_inc_name']?.toString().toLowerCase().contains(
                      'include',
                    ) ==
                    true
            ? 1
            : 0);

    double resolvedSubTotal = parsedSubTotal;
    double resolvedTaxTotal = parsedTaxTotal;
    double resolvedTotal = parsedTotal;

    // Always recalculate subTotal and taxTotal from items if items are available,
    // because the fixed item parser now gives accurate per-item taxableAmt/taxAmt.
    if (parsedItems.isNotEmpty) {
      resolvedSubTotal = parsedItems.fold(
        0.0,
        (sum, item) => sum + item.taxableAmt,
      );
      resolvedTaxTotal = parsedItems.fold(
        0.0,
        (sum, item) => sum + item.taxAmt,
      );
    } else {
      if (resolvedSubTotal == 0) {
        resolvedSubTotal = parsedItems.fold(
          0.0,
          (sum, item) => sum + item.taxableAmt,
        );
      }
      if (resolvedTaxTotal == 0) {
        resolvedTaxTotal = parsedItems.fold(
          0.0,
          (sum, item) => sum + item.taxAmt,
        );
      }
    }
    if (resolvedTotal == 0) {
      final double itemsTotal = parsedItems.fold(
        0.0,
        (sum, item) => sum + item.total,
      );
      double discAmt = discountVal;
      if (discTypeVal == 1 && discountVal > 0) {
        discAmt = itemsTotal * discountVal / 100;
      }
      resolvedTotal = itemsTotal + freightVal + otherVal + roundVal - discAmt;
    }

    return GrnRecord(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      supplier: json['name']?.toString() ?? '',
      phone: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      gstin: json['gstin']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      poRef: json['refr']?.toString() ?? '',
      total: resolvedTotal,
      subTotal: resolvedSubTotal,
      taxTotal: resolvedTaxTotal,
      freight: freightVal,
      others: otherVal,
      roundOff: roundVal,
      discount: discountVal,
      amountPaid: double.tryParse(json['amountpaid']?.toString() ?? '0') ?? 0,
      discType: discTypeVal,
      grnType: int.tryParse(json['s_type']?.toString() ?? '1') ?? 1,
      taxTypeName:
          json['tax_type_name']?.toString() ??
          json['mtax_type_name']?.toString() ??
          '',
      taxModeName:
          json['tax_mode_name']?.toString() ??
          json['tax_inc_name']?.toString() ??
          '',
      remark: json['remark']?.toString() ?? '',
      paymentMethod: json['payment_method']?.toString() ?? '',
      deliveryStatus: json['delivery_status']?.toString() ?? '',
      stockLoc: json['stock_loc']?.toString() ?? '',
      taxInc: taxIncVal,
      printUrl: json['print_url']?.toString() ?? '',
      items: parsedItems,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE GRN SUB ITEM MODEL  (type 78 — "data" array)
// ─────────────────────────────────────────────────────────────────────────────
class SaveGrnSubItem {
  final String pname;
  final String batch;
  final String batchid;
  final double price;
  final double qty;
  final double dis; // discount percentage per unit
  final double disc; // discount amount
  final double taxPer;

  const SaveGrnSubItem({
    required this.pname,
    required this.batch,
    this.batchid = '',
    required this.price,
    required this.qty,
    required this.dis,
    required this.disc,
    required this.taxPer,
  });

  /// Serialises to the format expected by type 78
  Map<String, dynamic> toJson() => {
    'pname': pname,
    'batch': batch,
    'batchid': batchid,
    'price': price.toStringAsFixed(2),
    'qty': qty.toStringAsFixed(0),
    'dis': dis.toStringAsFixed(2),
    'disc': disc.toStringAsFixed(2),
    'tax_per': taxPer.toStringAsFixed(0),
  };
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE GRN REQUEST MODEL  (type 78)
// ─────────────────────────────────────────────────────────────────────────────
class SaveGrnRequest {
  final int uid;
  final int sType; // 1 = Delivery, 2 = Return
  final int mtaxType; // tax-type id  (e.g. 2 = IGST)
  final int taxInc; // 1 = Include Tax, 0 = Exclude Tax
  final String name;
  final String mobile;
  final String address;
  final String date; // yyyy-MM-dd
  final String refr;
  final double freight;
  final double other;
  final double discount;
  final double round;
  final String stockLoc;
  final double amountPaid;
  final List<SaveGrnSubItem> data;

  const SaveGrnRequest({
    required this.uid,
    required this.sType,
    required this.mtaxType,
    required this.taxInc,
    required this.name,
    required this.mobile,
    required this.address,
    required this.date,
    required this.refr,
    required this.freight,
    required this.other,
    required this.discount,
    required this.round,
    required this.stockLoc,
    required this.amountPaid,
    required this.data,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE GRN RESPONSE MODEL  (type 78)
// ─────────────────────────────────────────────────────────────────────────────
class SaveGrnResponse {
  final bool success;
  final String message;

  /// The new GRN `id` returned by the API
  final int? insertId;

  /// The sequential GRN serial number (`sno`)
  final int? sno;

  /// Computed amount due from the API
  final double? amountDue;

  /// Parsed GrnRecord built from the API response (for immediate display)
  final GrnRecord? record;

  const SaveGrnResponse({
    required this.success,
    required this.message,
    this.insertId,
    this.sno,
    this.amountDue,
    this.record,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  GRN PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class GrnProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type State (type 46) ───────────────────────────────────────────────
  List<GrnTaxTypeModel> _taxTypes = [];
  bool _taxTypesLoading = false;
  String? _taxTypesError;

  List<GrnTaxTypeModel> get taxTypes => _taxTypes;
  bool get taxTypesLoading => _taxTypesLoading;
  String? get taxTypesError => _taxTypesError;
  List<String> get taxTypeNames =>
      _taxTypes.map<String>((t) => t.name).toList();

  // ── Tax Mode State (type 55) ───────────────────────────────────────────────
  List<GrnTaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  String? _taxModesError;

  List<GrnTaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;
  String? get taxModesError => _taxModesError;
  List<String> get taxModeNames =>
      _taxModes.map<String>((t) => t.name).toList();

  // ── Product State (type 47) ────────────────────────────────────────────────
  List<GrnProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;

  List<GrnProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  // ── Product Search State (type 57) ────────────────────────────────────────
  List<GrnProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;

  List<GrnProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;

  // ── Supplier State (type 73) ───────────────────────────────────────────────
  List<GrnSupplierModel> _suppliers = [];
  bool _suppliersLoading = false;
  String? _suppliersError;
  Timer? _supplierDebounce;

  List<GrnSupplierModel> get suppliers => _suppliers;
  bool get suppliersLoading => _suppliersLoading;
  String? get suppliersError => _suppliersError;

  // ── Save GRN State ─────────────────────────────────────────────────────────
  bool _saveLoading = false;
  String? _saveError;
  String? _saveSuccess;

  bool get saveLoading => _saveLoading;
  String? get saveError => _saveError;
  String? get saveSuccess => _saveSuccess;

  // ── Locations State (type 58) ──────────────────────────────────────────────
  List<GrnLocationModel> _locations = [];
  bool _locationsLoading = false;
  String? _locationsError;

  List<GrnLocationModel> get locations => _locations;
  bool get locationsLoading => _locationsLoading;
  String? get locationsError => _locationsError;
  List<String> get locationNames =>
      _locations.map<String>((l) => l.name).toList();

  // ── GRN List State (type 70) ──────────────────────────────────────────────
  List<GrnRecord> _grnList = [];
  bool _grnListLoading = false;
  String? _grnListError;

  List<GrnRecord> get grnList => _grnList;
  bool get grnListLoading => _grnListLoading;
  String? get grnListError => _grnListError;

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
      debugPrint('┌──────────────────────────────────────â”');
      debugPrint('│  [GRN] TAX TYPE API REQUEST (type 46) │');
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
        '[GRN] TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxTypes = data
              .map((e) => GrnTaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxTypesError = null;
          debugPrint(
            'âœ… [GRN] Tax types loaded: ${_taxTypes.map((t) => t.name).toList()}',
          );
        } else {
          _taxTypesError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [GRN] Tax types API error: $_taxTypesError');
        }
      } else {
        _taxTypesError = 'Server error: ${response.statusCode}';
      }
    } on SocketException catch (e) {
      _taxTypesError = 'No internet connection';
      debugPrint('âŒ [GRN] Tax types SocketException: $e');
    } on TimeoutException catch (e) {
      _taxTypesError = 'Request timed out';
      debugPrint('âŒ [GRN] Tax types TimeoutException: $e');
    } catch (e) {
      _taxTypesError = 'Error: $e';
      debugPrint('âŒ [GRN] Tax types exception: $e');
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
      debugPrint('┌──────────────────────────────────────â”');
      debugPrint('│  [GRN] TAX MODE API REQUEST (type 55) │');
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
        '[GRN] TAX MODE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxModes = data
              .map((e) => GrnTaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxModesError = null;
          debugPrint(
            'âœ… [GRN] Tax modes loaded: ${_taxModes.map((t) => t.name).toList()}',
          );
        } else {
          _taxModesError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [GRN] Tax modes API error: $_taxModesError');
        }
      } else {
        _taxModesError = 'Server error: ${response.statusCode}';
      }
    } on SocketException catch (e) {
      _taxModesError = 'No internet connection';
      debugPrint('âŒ [GRN] Tax modes SocketException: $e');
    } on TimeoutException catch (e) {
      _taxModesError = 'Request timed out';
      debugPrint('âŒ [GRN] Tax modes TimeoutException: $e');
    } catch (e) {
      _taxModesError = 'Error: $e';
      debugPrint('âŒ [GRN] Tax modes exception: $e');
    } finally {
      _taxModesLoading = false;
      notifyListeners();
    }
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
      debugPrint('┌──────────────────────────────────────â”');
      debugPrint('│  [GRN] PRODUCT API REQUEST (type 47)  │');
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
        '[GRN] PRODUCT RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          final seen = <int>{};
          _products = data
              .map((e) => GrnProductModel.fromJson(e as Map<String, dynamic>))
              .where((p) => seen.add(p.id))
              .toList();
          _productsError = null;
          debugPrint('âœ… [GRN] Products loaded: ${_products.length} items');
        } else {
          _productsError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [GRN] Products API error: $_productsError');
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
      }
    } on SocketException catch (e) {
      _productsError = 'No internet connection';
      debugPrint('âŒ [GRN] Products SocketException: $e');
    } on TimeoutException catch (e) {
      _productsError = 'Request timed out';
      debugPrint('âŒ [GRN] Products TimeoutException: $e');
    } catch (e) {
      _productsError = 'Error: $e';
      debugPrint('âŒ [GRN] Products exception: $e');
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Locations (type 58) ──────────────────────────────────────────────
  Future<void> fetchLocations() async {
    if (_locationsLoading) return;
    _locationsLoading = true;
    _locationsError = null;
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
      debugPrint('[GRN] LOCATION REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[GRN] LOCATION RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _locations = (json['data'] as List<dynamic>? ?? [])
              .map((e) => GrnLocationModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _locationsError = null;
          debugPrint('âœ… [GRN] Locations loaded: ${_locations.length}');
        } else {
          _locationsError = json['message']?.toString() ?? 'API error';
        }
      } else {
        _locationsError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _locationsError = 'No internet connection';
    } on TimeoutException {
      _locationsError = 'Request timed out';
    } catch (e) {
      _locationsError = e.toString();
    } finally {
      _locationsLoading = false;
      notifyListeners();
    }
  }

  // ── Product Search Online (type 57) ───────────────────────────────────────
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
        'lt': lt.toString(),
        'ln': ln.toString(),
        'search': q,
      };
      debugPrint('[GRN] PRODUCT SEARCH ONLINE REQUEST (57): $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[GRN] PRODUCT SEARCH ONLINE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _productSearchResults = data
              .map((e) => GrnProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint(
            'GRN Product search online: ${_productSearchResults.length} results',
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

  // ── Supplier Search with debounce (type 73) ───────────────────────────────
  void searchSuppliers(String query) {
    _supplierDebounce?.cancel();
    if (query.trim().isEmpty) {
      _suppliers = [];
      _suppliersLoading = false;
      _suppliersError = null;
      notifyListeners();
      return;
    }
    _supplierDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _doFetchSuppliers(query),
    );
  }

  Future<void> _doFetchSuppliers(String query) async {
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
        'search': query.trim(),
      };
      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│  [GRN] SUPPLIER API REQUEST (type 73)     │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ URL    : $_baseUrl');
      debugPrint('│ Body   : $body');
      debugPrint('└──────────────────────────────────────────┘');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[GRN] SUPPLIER RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _suppliers = data
              .map((e) => GrnSupplierModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _suppliersError = null;
          debugPrint('âœ… [GRN] Suppliers loaded: ${_suppliers.length} results');
        } else {
          _suppliersError = json['message']?.toString() ?? 'API returned error';
          _suppliers = [];
          debugPrint('âŒ [GRN] Suppliers API error: $_suppliersError');
        }
      } else {
        _suppliersError = 'Server error: ${response.statusCode}';
        _suppliers = [];
      }
    } on SocketException catch (e) {
      _suppliersError = 'No internet connection';
      _suppliers = [];
      debugPrint('âŒ [GRN] Suppliers SocketException: $e');
    } on TimeoutException catch (e) {
      _suppliersError = 'Request timed out';
      _suppliers = [];
      debugPrint('âŒ [GRN] Suppliers TimeoutException: $e');
    } catch (e) {
      _suppliersError = 'Error: $e';
      _suppliers = [];
      debugPrint('âŒ [GRN] Suppliers exception: $e');
    } finally {
      _suppliersLoading = false;
      notifyListeners();
    }
  }

  void clearSuppliers() {
    _supplierDebounce?.cancel();
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  SAVE GRN  (type 78)
  // ═══════════════════════════════════════════════════════════════════════════
  Future<SaveGrnResponse> saveGrn(SaveGrnRequest req) async {
    _saveLoading = true;
    _saveError = null;
    _saveSuccess = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      // Encode the items array as a JSON string for the "data" field
      final dataJson = jsonEncode(req.data.map((e) => e.toJson()).toList());

      final body = {
        'cid': cid.toString(),
        'type': '78',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'uid': req.uid.toString(),
        's_type': req.sType.toString(),
        'mtax_type': req.mtaxType.toString(),
        'tax_inc': req.taxInc.toString(),
        'name': req.name,
        'mobile': req.mobile,
        'address': req.address,
        'date': req.date,
        'refr': req.refr,
        'freight': req.freight.toStringAsFixed(2),
        'other': req.other.toStringAsFixed(2),
        'discount': req.discount.toStringAsFixed(2),
        'round': req.round.toStringAsFixed(2),
        'stock_loc': req.stockLoc,
        'amountpaid': req.amountPaid.toStringAsFixed(2),
        'data': dataJson,
      };

      debugPrint('┌──────────────────────────────────────â”');
      debugPrint('│  [GRN] SAVE API REQUEST (type 78)     │');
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
          .timeout(const Duration(seconds: 20));

      debugPrint(
        '[GRN] SAVE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        if (json['error'] == false) {
          // ── Parse the returned record straight from the response ──────────
          final insertId = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
          final sno = int.tryParse(json['sno']?.toString() ?? '0') ?? 0;
          final totalAfterTax =
              double.tryParse(json['totalaftertax']?.toString() ?? '0') ?? 0;
          final amountPaid =
              double.tryParse(json['amountpaid']?.toString() ?? '0') ?? 0;
          final amountDue =
              double.tryParse(json['amountdue']?.toString() ?? '') ??
              (totalAfterTax - amountPaid);

          // Build a GrnRecord from the response so the list can be updated
          // immediately without waiting for a full fetchGrnList() round-trip.
          final record = GrnRecord.fromJson({
            ...json,
            // Normalise field names that differ between save response & list response
            'totalaftertax': json['totalaftertax'],
            'amountpaid': json['amountpaid'],
            'items': json['items'] ?? [],
          });

          // Insert at the top of the local list so the UI reflects it instantly
          _grnList = [record, ..._grnList];

          _saveSuccess =
              json['message']?.toString() ?? 'GRN saved successfully';
          debugPrint(
            'âœ… [GRN] Saved. ID: $insertId  SNO: $sno  Due: $amountDue',
          );

          notifyListeners();

          // Refresh in background to sync any server-side calculations
          fetchGrnList();

          return SaveGrnResponse(
            success: true,
            message: _saveSuccess!,
            insertId: insertId,
            sno: sno,
            amountDue: amountDue,
            record: record,
          );
        } else {
          _saveError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [GRN] Save API error: $_saveError');
          notifyListeners();
          return SaveGrnResponse(success: false, message: _saveError!);
        }
      } else {
        _saveError = 'Server error: ${response.statusCode}';
        notifyListeners();
        return SaveGrnResponse(success: false, message: _saveError!);
      }
    } on SocketException {
      _saveError = 'No internet connection';
      notifyListeners();
      return SaveGrnResponse(success: false, message: _saveError!);
    } on TimeoutException {
      _saveError = 'Request timed out';
      notifyListeners();
      return SaveGrnResponse(success: false, message: _saveError!);
    } catch (e) {
      _saveError = 'Error: $e';
      debugPrint('âŒ [GRN] Save exception: $e');
      notifyListeners();
      return SaveGrnResponse(success: false, message: _saveError!);
    } finally {
      _saveLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch GRN List (type 70) ───────────────────────────────────────────────
  Future<void> fetchGrnList() async {
    if (_grnListLoading) return;
    _grnListLoading = true;
    _grnListError = null;
    notifyListeners();
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();
      final body = {
        'cid': (cid.toString() == '0' || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'type': '70',
        'uid': uid,
        'device_id': (deviceId.toString().isEmpty)
            ? '123'
            : deviceId.toString(),
        'lt': (lt.toString() == '0' || lt.toString().isEmpty)
            ? '123'
            : lt.toString(),
        'ln': (ln.toString() == '0' || ln.toString().isEmpty)
            ? '123'
            : ln.toString(),
        'form': 'sm_main_form_63',
        'select': 'sm_main_form_63.,sm_main_form_63_1.',
        'join':
            'INNER JOIN sm_main_form_63_1 ON sm_main_form_63.id=sm_main_form_5_1.mid',
      };
      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│  [GRN] GRN LIST API REQUEST (type 70)    │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ URL       : $_baseUrl');
      debugPrint('│ Body      : $body');
      debugPrint('└──────────────────────────────────────────┘');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[GRN] GRN LIST RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _grnList = data
              .map((e) => GrnRecord.fromJson(e as Map<String, dynamic>))
              .toList();
          _grnList.sort((a, b) => b.id.compareTo(a.id));
          _grnListError = null;
          debugPrint('âœ… [GRN] List loaded: ${_grnList.length} items');
        } else {
          _grnListError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [GRN] List API error: $_grnListError');
        }
      } else {
        _grnListError = 'Server error: ${response.statusCode}';
      }
    } on SocketException catch (e) {
      _grnListError = 'No internet connection';
      debugPrint('âŒ [GRN] List SocketException: $e');
    } on TimeoutException catch (e) {
      _grnListError = 'Request timed out';
      debugPrint('âŒ [GRN] List TimeoutException: $e');
    } catch (e) {
      _grnListError = 'Error: $e';
      debugPrint('âŒ [GRN] List exception: $e');
    } finally {
      _grnListLoading = false;
      notifyListeners();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  GrnTaxTypeModel? getTaxTypeByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;

  GrnTaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;

  GrnProductModel? getProductById(int id) =>
      _products.where((p) => p.id == id).firstOrNull;

  // ── Resolve the `tax_inc` integer from a tax-mode name ────────────────────
  /// Returns 1 if the mode name contains "include" (case-insensitive), else 0.
  int taxIncFromModeName(String modeName) =>
      modeName.toLowerCase().contains('include') ? 1 : 2;

  void deleteGrnSubItem(int recordId, int itemIndex) {
    final idx = _grnList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _grnList[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        double oldItemsTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.total,
        );
        record.items.removeAt(itemIndex);
        double newItemsTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.total,
        );
        double diff = newItemsTotal - oldItemsTotal;

        record.subTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.taxableAmt,
        );
        record.taxTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.taxAmt,
        );

        double itemsTotal = record.items.fold(
          0.0,
          (sum, item) => sum + item.total,
        );
        double discAmt = record.discount;
        if (record.discType == 1 && record.discount > 0) {
          discAmt = itemsTotal * record.discount / 100;
        }
        record.total =
            itemsTotal +
            record.freight +
            record.others +
            record.roundOff -
            discAmt;

        notifyListeners();
      }
    }
  }

  void editGrnSubItem(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    final idx = _grnList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _grnList[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        final item = record.items[itemIndex];

        // Update item values
        item.price = price;
        item.discAmt = disc;
        item.taxPer = taxPer;

        // Recalculate item tax & total
        double qty = item.qty;
        double subtotal = price * qty;
        double discAmtVal = disc; // Discount in Rs
        bool isIncludeTax =
            record.taxModeName.toLowerCase().contains('include') ||
            record.taxInc == 1;

        double taxAmt = 0;
        double total = 0;
        double taxableAmt = 0;
        if (isIncludeTax) {
          taxAmt = (subtotal - discAmtVal) * taxPer / (100 + taxPer);
          taxableAmt = (subtotal - discAmtVal) / (1 + taxPer / 100);
          total = subtotal - discAmtVal;
        } else {
          taxAmt = (subtotal - discAmtVal) * taxPer / 100;
          taxableAmt = subtotal - discAmtVal;
          total = (subtotal - discAmtVal) * (1 + taxPer / 100);
        }

        item.taxAmt = taxAmt;
        item.taxableAmt = taxableAmt;
        item.total = total;

        // CGST / SGST / IGST calculation
        bool isCgstSgst =
            record.taxTypeName.toUpperCase().contains('CGST') ||
            record.items.any((i) => i.cgst > 0 || i.sgst > 0);
        if (isCgstSgst) {
          item.cgst = taxAmt / 2;
          item.sgst = taxAmt / 2;
          item.igst = 0;
        } else {
          item.cgst = 0;
          item.sgst = 0;
          item.igst = taxAmt;
        }

        // Recalculate record totals
        record.subTotal = record.items.fold(
          0.0,
          (sum, i) => sum + i.taxableAmt,
        );
        record.taxTotal = record.items.fold(0.0, (sum, i) => sum + i.taxAmt);

        double itemsTotal = record.items.fold(0.0, (sum, i) => sum + i.total);
        double discAmt = record.discount;
        if (record.discType == 1 && record.discount > 0) {
          discAmt = itemsTotal * record.discount / 100;
        }
        record.total =
            itemsTotal +
            record.freight +
            record.others +
            record.roundOff -
            discAmt;

        notifyListeners();
      }
    }
  }

  // ── Reset ──────────────────────────────────────────────────────────────────
  void reset() {
    _supplierDebounce?.cancel();
    _taxTypes = [];
    _taxTypesLoading = false;
    _taxTypesError = null;
    _taxModes = [];
    _taxModesLoading = false;
    _taxModesError = null;
    _products = [];
    _productsLoading = false;
    _productsError = null;
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    _saveLoading = false;
    _saveError = null;
    _saveSuccess = null;
    _grnList = [];
    _grnListLoading = false;
    _grnListError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _supplierDebounce?.cancel();
    super.dispose();
  }
}

