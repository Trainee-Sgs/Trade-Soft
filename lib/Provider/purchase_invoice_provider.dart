import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  LOCATION MODEL  (type 58)
// ─────────────────────────────────────────────────────────────────────────────
class PiLocationModel {
  final int id;
  final String name;
  const PiLocationModel({required this.id, required this.name});
  factory PiLocationModel.fromJson(Map<String, dynamic> json) =>
      PiLocationModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString().trim(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class PiTaxTypeModel {
  final int id;
  final String name;
  const PiTaxTypeModel({required this.id, required this.name});
  factory PiTaxTypeModel.fromJson(Map<String, dynamic> json) => PiTaxTypeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class PiTaxModeModel {
  final int id;
  final String name;
  const PiTaxModeModel({required this.id, required this.name});
  factory PiTaxModeModel.fromJson(Map<String, dynamic> json) => PiTaxModeModel(
    id: int.tryParse(json['id'].toString()) ?? 0,
    name: json['name'].toString(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  BILL TYPE MODEL  (type 48)
// ─────────────────────────────────────────────────────────────────────────────
class PiBillTypeModel {
  final int id;
  final String name;
  const PiBillTypeModel({required this.id, required this.name});
  factory PiBillTypeModel.fromJson(Map<String, dynamic> json) =>
      PiBillTypeModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name'].toString(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TCS MODEL  (type 67)
// ─────────────────────────────────────────────────────────────────────────────
class PiTcsModel {
  final String id; // decimal string: "0", "0.075", "0.1", "-0.1"
  final String name;
  const PiTcsModel({required this.id, required this.name});
  factory PiTcsModel.fromJson(Map<String, dynamic> json) =>
      PiTcsModel(id: json['id'].toString(), name: json['name'].toString());
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47)
// ─────────────────────────────────────────────────────────────────────────────
class PiProductModel {
  final int id;
  final String name;
  final int tax;
  final double price;
  final int stock;

  const PiProductModel({
    required this.id,
    required this.name,
    required this.tax,
    required this.price,
    required this.stock,
  });

  factory PiProductModel.fromJson(Map<String, dynamic> json) {
    final pStr = [json['pprice'], json['purchase_price'], json['price'], json['sprice'], json['sales_price']]
        .firstWhere((e) => e != null && e.toString().trim().isNotEmpty && e.toString().trim() != '0' && e.toString().trim() != '0.00' && e.toString().trim() != '0.0', orElse: () => '0');
    return PiProductModel(
      id: int.tryParse((json['id'] ?? '').toString()) ?? 0,
      name: (json['name'] ?? json['pname'] ?? '').toString(),
      tax: int.tryParse(json['tax']?.toString() ?? '0') ?? 0,
      price: double.tryParse(pStr.toString()) ?? 0.0,
      stock: int.tryParse(json['stock']?.toString() ?? '0') ?? 0,
    );
  }

  @override
  bool operator ==(Object other) => other is PiProductModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// ─────────────────────────────────────────────────────────────────────────────
//  SUPPLIER MODEL  (type 73)
// ─────────────────────────────────────────────────────────────────────────────
class PiSupplierModel {
  final String id;
  final String name;
  final String mobile;
  final String address;
  const PiSupplierModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });
  factory PiSupplierModel.fromJson(Map<String, dynamic> json) =>
      PiSupplierModel(
        id: json['id'].toString(),
        name: json['name'].toString(),
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PI SUB ITEM RECORD  (order item inside a fetched PI record)
// ─────────────────────────────────────────────────────────────────────────────
class PiSubItemRecord {
  final int id;
  final String productName;
  final String batch;
  double price;
  final double salesPrice;
  final double qty;
  double taxPer;
  double taxAmt;
  double taxableAmt;
  double cgst;
  double sgst;
  double igst;
  double discAmt;
  double total;

  PiSubItemRecord({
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

  factory PiSubItemRecord.fromJson(Map<String, dynamic> json) {
    final double priceV = double.tryParse(json['price']?.toString() ?? '0') ?? 0;
    final double qtyV   = double.tryParse(json['qty']?.toString() ?? '0')   ?? 0;
    final double rawDisc = double.tryParse(json['disc']?.toString() ?? '')  ?? 0;
    final double rawDis  = double.tryParse(json['dis']?.toString() ?? '')   ?? 0;

    double computedDiscAmt = rawDisc;
    if (computedDiscAmt == 0 && rawDis > 0) {
      computedDiscAmt = priceV * qtyV * rawDis / 100;
    }

    return PiSubItemRecord(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      productName: json['pname']?.toString() ?? '',
      batch: json['batch']?.toString() ?? '',
      price: priceV,
      salesPrice: double.tryParse(json['fprice']?.toString() ?? '0') ?? 0,
      qty: qtyV,
      taxPer: double.tryParse(json['tax_per']?.toString() ?? '0') ?? 0,
      taxAmt: double.tryParse(json['tax']?.toString() ?? '0') ?? 0,
      taxableAmt: double.tryParse(json['taxable']?.toString() ?? '0') ?? 0,
      cgst: double.tryParse(json['cgst']?.toString() ?? '0') ?? 0,
      sgst: double.tryParse(json['sgst']?.toString() ?? '0') ?? 0,
      igst: double.tryParse(json['igst']?.toString() ?? '0') ?? 0,
      discAmt: computedDiscAmt,
      total:
          double.tryParse(
            json['totalaftertax']?.toString() ??
                json['total']?.toString() ??
                '0',
          ) ??
          0,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  PURCHASE INVOICE RECORD MODEL  (type 70 — PI list)
class PiRecord {
  final int id;
  final String invoiceNo;
  final String supplier;
  final String phone;
  final String address;
  final String date;
  final String dueDate;
  final String poRef;
  final int sType;
  final int mtaxType;
  final int mtax;
  final String type;
  final String taxTypeName;
  final String taxModeName;
  final String tcs;
  double subTotal;
  double taxTotal;
  final double freight;
  final double others;
  final double roundOff;
  double discount;
  double total;
  List<PiSubItemRecord> items;
  final String paymentMethod;
  final double amountPaid;
  final String deliveryStatus;
  final String stockLoc;
  final int discType;
  final String printUrl;

  PiRecord({
    required this.id,
    required this.invoiceNo,
    required this.supplier,
    required this.phone,
    required this.address,
    required this.date,
    required this.dueDate,
    required this.poRef,
    required this.sType,
    required this.mtaxType,
    required this.mtax,
    required this.type,
    required this.taxTypeName,
    required this.taxModeName,
    required this.tcs,
    required this.subTotal,
    required this.taxTotal,
    required this.freight,
    required this.others,
    required this.roundOff,
    required this.discount,
    required this.total,
    required this.items,
    this.paymentMethod = '',
    this.amountPaid = 0,
    this.deliveryStatus = '',
    this.stockLoc = '',
    this.discType = 1,
    this.printUrl = '',
  });

  String get discTypeLabel => discType == 2 ? '\u20B9' : '%';

  /// Returns true when this invoice was saved with Include Tax mode
  bool get isIncludeTax =>
      mtax == 1 || taxModeName.toLowerCase().contains('include');

  /// Recompute grand total from item-level data so that
  /// Include-Tax invoices don't double-count the tax amount.
  double get computedTotal {
    if (items.isEmpty) return total; // fallback to API value

    double itemsSum = 0;
    for (final i in items) {
      if (isIncludeTax) {
        // Include Tax: Price * Qty - Discount
        itemsSum += (i.price * i.qty) - i.discAmt;
      } else {
        // Exclude Tax: Taxable + CGST + SGST + IGST
        itemsSum += i.taxableAmt + i.cgst + i.sgst + i.igst;
      }
    }

    return itemsSum + freight + others + roundOff - discount;
  }

  factory PiRecord.fromJson(
    Map<String, dynamic> json,
    PurchaseInvoiceProvider provider,
  ) {
    List<PiSubItemRecord> parsedItems = [];
    final rawSub = json['items'] ?? json['subdata'];
    if (rawSub is List) {
      parsedItems = rawSub
          .map((e) => PiSubItemRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (rawSub is String && rawSub.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSub);
        if (decoded is List) {
          parsedItems = decoded
              .map((e) => PiSubItemRecord.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final sTypeId = int.tryParse(json['s_type']?.toString() ?? '') ?? 0;
    final mtaxTypeId = int.tryParse(json['mtax_type']?.toString() ?? '') ?? 0;
    final mtaxId = int.tryParse(json['mtax']?.toString() ?? '') ?? 0;
    final tcsVal =
        json['mtcs_type']?.toString() ?? json['tcs']?.toString() ?? '';

    final payTypeVal = json['pay_type']?.toString() ?? '';
    final paidAmtVal =
        double.tryParse(
          json['amountpaid']?.toString() ??
              json['paid_amount']?.toString() ??
              '0',
        ) ??
        0;
    final statusVal = json['status']?.toString() ?? '';
    final stockLocVal = json['stock_loc']?.toString() ?? '';
    final sdtypeVal = int.tryParse(json['sdtype']?.toString() ?? '1') ?? 1;

    return PiRecord(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      invoiceNo: (() {
        String val = json['invoice_no']?.toString() ?? json['v_no']?.toString() ?? json['sno']?.toString() ?? '';
        if (val.isNotEmpty && !val.toUpperCase().startsWith('R-')) {
          return 'R-$val';
        }
        return val;
      })(),
      supplier: json['name']?.toString() ?? '',
      phone: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      dueDate: json['due_date']?.toString() ?? '',
      poRef: json['refr']?.toString() ?? '',
      sType: sTypeId,
      mtaxType: mtaxTypeId,
      mtax: mtaxId,
      type:
          provider._billTypes.where((b) => b.id == sTypeId).firstOrNull?.name ??
          '',
      taxTypeName:
          provider._taxTypes
              .where((t) => t.id == mtaxTypeId)
              .firstOrNull
              ?.name ??
          '',
      taxModeName:
          provider._taxModes.where((m) => m.id == mtaxId).firstOrNull?.name ??
          '',
      tcs: tcsVal,
      subTotal: double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0,
      taxTotal: double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0,
      freight: double.tryParse(json['freight']?.toString() ?? '0') ?? 0,
      others: double.tryParse(json['other']?.toString() ?? '0') ?? 0,
      roundOff: double.tryParse(json['round']?.toString() ?? '0') ?? 0,
      discount:
          double.tryParse(
            json['Discount']?.toString() ?? json['discount']?.toString() ?? '0',
          ) ??
          0,
      total:
          double.tryParse(
            json['totalaftertax']?.toString() ??
                json['total']?.toString() ??
                '0',
          ) ??
          0,
      items: parsedItems,
      paymentMethod: payTypeVal,
      amountPaid: paidAmtVal,
      deliveryStatus: statusVal,
      stockLoc: stockLocVal,
      discType: sdtypeVal,
      printUrl: json['print_url']?.toString() ?? '',
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE PI SUB ITEM MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SavePiSubItem {
  final int pid;
  final String pname;
  final String batch;
  final double price;
  final double salesPrice;
  final double qty;
  final double taxPer;
  final double taxAmt;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double dis;
  final double disc;
  final double total;
  final int roll;
  final int batchid;

  const SavePiSubItem({
    required this.pid,
    required this.pname,
    required this.batch,
    required this.price,
    required this.salesPrice,
    required this.qty,
    required this.taxPer,
    required this.taxAmt,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.dis,
    required this.disc,
    required this.total,
    required this.roll,
    required this.batchid,
  });

  Map<String, dynamic> toJson() => {
    'pname': pname,
    'roll': roll,
    'pid': pid,
    'batch': batch,
    'batchid': batchid,
    'price': price.toStringAsFixed(2),
    'qty': qty.toStringAsFixed(2),
    'tax_per': taxPer.toStringAsFixed(2),
    'dis': dis.toStringAsFixed(2),
    'disc': disc.toStringAsFixed(2),
    'total': total.toStringAsFixed(2),
  };
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE PI REQUEST MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SavePiRequest {
  final int uid;
  final int sType;
  final int mtaxType;
  final int mtax;
  final String name;
  final String mobile;
  final String address;
  final String supId;
  final String date;
  final String refr;
  final double freight;
  final double other;
  final double discount;
  final double round;
  final double taxTotal;
  final double totalAfterTax;
  final String subtable;
  final List<SavePiSubItem> subdata;
  final String tcs;
  final int sdtype;
  final String stockLoc;
  final String payType;
  final double paidAmount;

  const SavePiRequest({
    required this.uid,
    required this.sType,
    required this.mtaxType,
    required this.mtax,
    required this.name,
    required this.mobile,
    required this.address,
    required this.supId,
    required this.date,
    required this.refr,
    required this.freight,
    required this.other,
    required this.discount,
    required this.round,
    required this.taxTotal,
    required this.totalAfterTax,
    required this.subtable,
    required this.subdata,
    required this.tcs,
    required this.sdtype,
    required this.stockLoc,
    required this.payType,
    required this.paidAmount,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE PI RESPONSE MODEL
// ─────────────────────────────────────────────────────────────────────────────
class SavePiResponse {
  final bool success;
  final String message;
  final String? insertId;

  const SavePiResponse({
    required this.success,
    required this.message,
    this.insertId,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  PURCHASE INVOICE PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class PurchaseInvoiceProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Tax Type  (type 46) ───────────────────────────────────────────────────
  List<PiTaxTypeModel> _taxTypes = [];
  bool _taxTypesLoading = false;
  String? _taxTypesError;
  List<PiTaxTypeModel> get taxTypes => _taxTypes;
  bool get taxTypesLoading => _taxTypesLoading;
  String? get taxTypesError => _taxTypesError;
  List<String> get taxTypeNames => _taxTypes.map((t) => t.name).toList();

  // ── Tax Mode  (type 55) ───────────────────────────────────────────────────
  List<PiTaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  String? _taxModesError;
  List<PiTaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;
  String? get taxModesError => _taxModesError;
  List<String> get taxModeNames => _taxModes.map((t) => t.name).toList();

  // ── Bill Type  (type 48) ──────────────────────────────────────────────────
  List<PiBillTypeModel> _billTypes = [];
  bool _billTypesLoading = false;
  String? _billTypesError;
  List<PiBillTypeModel> get billTypes => _billTypes;
  bool get billTypesLoading => _billTypesLoading;
  String? get billTypesError => _billTypesError;
  List<String> get billTypeNames => _billTypes.map((t) => t.name).toList();

  // ── TCS  (type 67) ────────────────────────────────────────────────────────
  List<PiTcsModel> _tcsList = [];
  bool _tcsLoading = false;
  String? _tcsError;
  List<PiTcsModel> get tcsList => _tcsList;
  bool get tcsLoading => _tcsLoading;
  String? get tcsError => _tcsError;
  List<String> get tcsNames => _tcsList.map((t) => t.name).toList();

  // ── Products  (type 47) ───────────────────────────────────────────────────
  List<PiProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;
  List<PiProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  // ── Product Search State (type 57) ──────────────────────────────────────────
  List<PiProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;
  List<PiProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;

  // ── Suppliers  (type 73) ──────────────────────────────────────────────────
  List<PiSupplierModel> _suppliers = [];
  bool _suppliersLoading = false;
  String? _suppliersError;
  Timer? _supplierDebounce;
  List<PiSupplierModel> get suppliers => _suppliers;
  bool get suppliersLoading => _suppliersLoading;
  String? get suppliersError => _suppliersError;

  // ── Save PI state ─────────────────────────────────────────────────────────
  bool _saveLoading = false;
  String? _saveError;
  String? _saveSuccess;
  bool get saveLoading => _saveLoading;
  String? get saveError => _saveError;
  String? get saveSuccess => _saveSuccess;

  // ── Locations (type 58) ────────────────────────────────────────────────────
  List<PiLocationModel> _locations = [];
  bool _locationsLoading = false;
  String? _locationsError;
  List<PiLocationModel> get locations => _locations;
  bool get locationsLoading => _locationsLoading;
  String? get locationsError => _locationsError;
  List<String> get locationNames => _locations.map((l) => l.name).toList();

  // ── PI List  (type 70) ────────────────────────────────────────────────────
  List<PiRecord> _piList = [];
  bool _piListLoading = false;
  String? _piListError;
  List<PiRecord> get piList => _piList;
  bool get piListLoading => _piListLoading;
  String? get piListError => _piListError;

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH TAX TYPES  (type 46)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] TAX TYPE REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] TAX TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _taxTypes = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiTaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxTypesError = null;
        } else {
          _taxTypesError = json['message']?.toString() ?? 'API error';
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

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH TAX MODES  (type 55)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] TAX MODE REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] TAX MODE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _taxModes = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiTaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _taxModesError = null;
        } else {
          _taxModesError = json['message']?.toString() ?? 'API error';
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

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH BILL TYPES  (type 48)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] BILL TYPE REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] BILL TYPE RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _billTypes = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiBillTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _billTypesError = null;
        } else {
          _billTypesError = json['message']?.toString() ?? 'API error';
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

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH TCS  (type 67)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] TCS REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] TCS RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _tcsList = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiTcsModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _tcsError = null;
        } else {
          _tcsError = json['message']?.toString() ?? 'API error';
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

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH PRODUCTS  (type 47)
  // ════════════════════════════════════════════════════════════════════════════
  Future<void> fetchAllProducts() async {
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
      debugPrint('[PI] PRODUCT REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] PRODUCT RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final seen = <int>{};
          _products = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiProductModel.fromJson(e as Map<String, dynamic>))
              .where((p) => seen.add(p.id))
              .toList();
          _productsError = null;
          debugPrint('âœ… [PI] Products loaded: ${_products.length}');
        } else {
          _productsError = json['message']?.toString() ?? 'API error';
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _productsError = 'No internet connection';
    } on TimeoutException {
      _productsError = 'Request timed out';
    } catch (e) {
      _productsError = 'Error: $e';
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  void clearProducts() {
    _products = [];
    _productsLoading = false;
    _productsError = null;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH LOCATIONS  (type 58)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] LOCATION REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] LOCATION RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _locations = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiLocationModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _locationsError = null;
          debugPrint('âœ… [PI] Locations loaded: ${_locations.length}');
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

  // ════════════════════════════════════════════════════════════════════════════
  //  ONLINE PRODUCT SEARCH  (type 57)
  // ════════════════════════════════════════════════════════════════════════════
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

      debugPrint('┌──────────────────────────────────────â”');
      debugPrint('│ [PI] PRODUCT SEARCH API REQUEST (57) │');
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
        '[PI] PRODUCT SEARCH RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _productSearchResults = data
              .map((e) => PiProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint(
            'âœ… [PI] Product search results: ${_productSearchResults.length}',
          );
        } else {
          _productSearchResults = [];
          _productSearchError = json['message']?.toString() ?? 'No results';
          debugPrint('âŒ [PI] Product search API error: $_productSearchError');
        }
      } else {
        _productSearchResults = [];
        _productSearchError = 'Server error: ${response.statusCode}';
        debugPrint('âŒ [PI] Product search HTTP error: ${response.statusCode}');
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
      debugPrint('âŒ [PI] Product search exception: $e');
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

  // ════════════════════════════════════════════════════════════════════════════
  //  SEARCH SUPPLIERS with debounce  (type 73)
  // ════════════════════════════════════════════════════════════════════════════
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
      debugPrint('[PI] SUPPLIER REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      debugPrint(
        '[PI] SUPPLIER RESPONSE [${response.statusCode}]: ${response.body}',
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _suppliers = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiSupplierModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _suppliersError = null;
          debugPrint('âœ… [PI] Suppliers: ${_suppliers.length}');
        } else {
          _suppliersError = json['message']?.toString() ?? 'API error';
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

  void clearSuppliers() {
    _supplierDebounce?.cancel();
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  SAVE PURCHASE INVOICE  (type 74)
  // ════════════════════════════════════════════════════════════════════════════
  Future<SavePiResponse> savePurchaseInvoice(SavePiRequest req) async {
    _saveLoading = true;
    _saveError = null;
    _saveSuccess = null;
    notifyListeners();
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final subdataJson = jsonEncode(
        req.subdata.map((e) => e.toJson()).toList(),
      );
      final subTotal = req.subdata.fold(0.0, (sum, item) => sum + item.taxable);

      final body = {
        'cid': cid.toString(),
        'type': '74',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        // ── Main fields ─────────────────────────────────────────────────────
        'uid': req.uid.toString(),
        'cus_id': req.supId,
        's_type': req.sType.toString(),
        'mtax_type': req.mtaxType.toString(),
        'mtax': req.mtax.toString(),
        'name': req.name,
        'mobile': req.mobile,
        'address': req.address,
        'sup_id': req.supId,
        'date': req.date,
        'refr': req.refr,
        'freight': req.freight == 0 ? '' : req.freight.toStringAsFixed(2),
        'other': req.other == 0 ? '' : req.other.toStringAsFixed(2),
        'discount': req.discount == 0 ? '' : req.discount.toStringAsFixed(2),
        'round': req.round == 0 ? '' : req.round.toStringAsFixed(2),
        'sdtype': req.sdtype.toString(),
        'stock_loc': req.stockLoc,
        'pay_type': req.payType,
        'paid_amount': req.paidAmount.toStringAsFixed(2),
        // ── Totals ──────────────────────────────────────────────────────────
        'total': subTotal.toStringAsFixed(2),
        'taxtotal': req.taxTotal.toStringAsFixed(2),
        'Discount': req.discount.toStringAsFixed(2),
        'totalaftertax': req.totalAfterTax.toStringAsFixed(2),
        // ── Sub-items JSON ───────────────────────────────────────────────────
        'data': subdataJson,
      };

      debugPrint('┌─────────────────────────────────────────────────────â”');
      debugPrint('│  [PI] SAVE REQUEST  (type 74)                        │');
      debugPrint('├─────────────────────────────────────────────────────┤');
      debugPrint('│ URL      : $_baseUrl');
      debugPrint('│ Body     : $body');
      debugPrint('└─────────────────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      debugPrint(
        '[PI] SAVE RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false || json['status'] == 'success') {
          final bills = json['bills'];
          final insertId = (bills is List && bills.isNotEmpty)
              ? bills[0]['id']?.toString()
              : (json['main_insert_id'] ?? json['last_id'])?.toString();
          _saveSuccess =
              json['message']?.toString() ?? 'Invoice saved successfully';
          debugPrint('âœ… [PI] Saved. Insert ID: $insertId');
          fetchPiList();
          notifyListeners();
          return SavePiResponse(
            success: true,
            message: _saveSuccess!,
            insertId: insertId,
          );
        } else {
          _saveError = json['message']?.toString() ?? 'API returned error';
          debugPrint('âŒ [PI] Save API error: $_saveError');
          notifyListeners();
          return SavePiResponse(success: false, message: _saveError!);
        }
      } else {
        _saveError = 'Server error: ${response.statusCode}';
        notifyListeners();
        return SavePiResponse(success: false, message: _saveError!);
      }
    } on SocketException {
      _saveError = 'No internet connection';
      notifyListeners();
      return SavePiResponse(success: false, message: _saveError!);
    } on TimeoutException {
      _saveError = 'Request timed out';
      notifyListeners();
      return SavePiResponse(success: false, message: _saveError!);
    } catch (e) {
      _saveError = 'Error: $e';
      debugPrint('âŒ [PI] Save exception: $e');
      notifyListeners();
      return SavePiResponse(success: false, message: _saveError!);
    } finally {
      _saveLoading = false;
      notifyListeners();
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH PURCHASE INVOICE LIST  (type 70)
  // ════════════════════════════════════════════════════════════════════════════
  Future<void> fetchPiList({String search = '', String fromDate = '', String toDate = ''}) async {
    if (_piListLoading) return;
    _piListLoading = true;
    _piListError = null;
    notifyListeners();
    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = <String, String>{
        'cid': (cid.toString() == '0' || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'type': '70',
        'device_id': (deviceId.toString().isEmpty)
            ? '123'
            : deviceId.toString(),
        'lt': (lt.toString() == '0' || lt.toString().isEmpty)
            ? '123'
            : lt.toString(),
        'ln': (ln.toString() == '0' || ln.toString().isEmpty)
            ? '123'
            : ln.toString(),
        'uid': (uid.toString().isEmpty) ? '2' : uid.toString(),
        'form': 'sm_main_form_61',
        'select': 'sm_main_form_61.,sm_main_form_61_1.',
        'join':
            'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_61_1.mid',
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (fromDate.trim().isNotEmpty) 'from_date': fromDate.trim(),
        if (toDate.trim().isNotEmpty) 'to_date': toDate.trim(),
      };

      debugPrint('[PI] LIST REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 60));
      debugPrint(
        '[PI] LIST RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = await compute(jsonDecode, response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          _piList = (json['data'] as List<dynamic>? ?? [])
              .map((e) => PiRecord.fromJson(e as Map<String, dynamic>, this))
              .toList();
          _piList.sort((a, b) => b.id.compareTo(a.id));
          _piListError = null;
          debugPrint('âœ… [PI] List loaded: ${_piList.length}');
        } else {
          _piListError = json['message']?.toString() ?? 'API error';
        }
      } else {
        _piListError = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _piListError = 'No internet connection';
    } on TimeoutException {
      _piListError = 'Request timed out';
    } catch (e) {
      _piListError = 'Error: $e';
    } finally {
      _piListLoading = false;
      notifyListeners();
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  FETCH SINGLE PI DETAIL  (type 70 with where filter)
  // ════════════════════════════════════════════════════════════════════════════
  Future<PiRecord?> fetchPiDetail(int id) async {
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = <String, String>{
        'cid': (cid.toString() == '0' || cid.toString().isEmpty)
            ? ''
            : cid.toString(),
        'type': '70',
        'device_id': (deviceId.toString().isEmpty)
            ? '123'
            : deviceId.toString(),
        'lt': (lt.toString() == '0' || lt.toString().isEmpty)
            ? '123'
            : lt.toString(),
        'ln': (ln.toString() == '0' || ln.toString().isEmpty)
            ? '123'
            : ln.toString(),
        'form': 'sm_main_form_61',
        'select': 'sm_main_form_61.,sm_main_form_61_1.',
        'join':
            'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_5_1.mid',
        'where': 'id=$id',
      };

      debugPrint('[PI] DETAIL REQUEST: $body');
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint(
        '[PI] DETAIL RESPONSE [${response.statusCode}]: ${response.body}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final data = json['data'] as List<dynamic>? ?? [];
          if (data.isNotEmpty) {
            return PiRecord.fromJson(data.first as Map<String, dynamic>, this);
          }
        }
      }
    } catch (e) {
      debugPrint('âŒ [PI] Detail fetch error: $e');
    }
    return null;
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  LOOKUP HELPERS
  // ════════════════════════════════════════════════════════════════════════════
  PiTaxTypeModel? getTaxTypeByName(String name) =>
      _taxTypes.where((t) => t.name == name).firstOrNull;
  PiTaxModeModel? getTaxModeByName(String name) =>
      _taxModes.where((t) => t.name == name).firstOrNull;
  PiBillTypeModel? getBillTypeByName(String name) =>
      _billTypes.where((t) => t.name == name).firstOrNull;
  PiTcsModel? getTcsByName(String name) =>
      _tcsList.where((t) => t.name == name).firstOrNull;
  PiProductModel? getProductById(int id) =>
      _products.where((p) => p.id == id).firstOrNull;

  // ════════════════════════════════════════════════════════════════════════════
  //  RESET
  // ════════════════════════════════════════════════════════════════════════════
  void reset() {
    _supplierDebounce?.cancel();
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
    _products = [];
    _productsLoading = false;
    _productsError = null;
    _suppliers = [];
    _suppliersLoading = false;
    _suppliersError = null;
    _saveLoading = false;
    _saveError = null;
    _saveSuccess = null;
    _piList = [];
    _piListLoading = false;
    _piListError = null;
    notifyListeners();
  }

  void deletePurchaseInvoiceSubItem(int recordId, int itemIndex) {
    final idx = _piList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _piList[idx];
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

  void editPurchaseInvoiceSubItem(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    final idx = _piList.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _piList[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        final item = record.items[itemIndex];

        // Update item values
        item.price = price;
        item.discAmt = disc;
        item.taxPer = taxPer;

        // Recalculate item tax & total using per-unit intermediate rounding
        // (matches backend formula exactly)
        final qty = item.qty;
        final discPct = item.discAmt; // already per-unit discount amount
        final fprice = double.parse(
          (price - discPct).toStringAsFixed(2),
        ); // per-unit after item disc
        bool isIncludeTax =
            record.taxModeName.toLowerCase().contains('include') ||
            record.mtax == 1;

        double taxablePerUnit;
        double cgstPerUnit;
        double sgstPerUnit;
        double totalPerUnit;

        if (isIncludeTax) {
          taxablePerUnit = double.parse(
            (fprice / (1 + taxPer / 100)).toStringAsFixed(2),
          );
          cgstPerUnit = double.parse(
            ((fprice - taxablePerUnit) / 2).toStringAsFixed(2),
          );
          sgstPerUnit = cgstPerUnit;
          totalPerUnit = fprice;
        } else {
          taxablePerUnit = double.parse(fprice.toStringAsFixed(2));
          cgstPerUnit = double.parse(
            (taxablePerUnit * taxPer / 200).toStringAsFixed(2),
          );
          sgstPerUnit = cgstPerUnit;
          totalPerUnit = double.parse(
            (fprice * (1 + taxPer / 100)).toStringAsFixed(2),
          );
        }

        item.taxableAmt = taxablePerUnit * qty;
        item.cgst = cgstPerUnit * qty;
        item.sgst = sgstPerUnit * qty;
        item.igst = 0;
        item.taxAmt = (cgstPerUnit + sgstPerUnit) * qty;
        item.total = totalPerUnit * qty;

        // Recalculate record totals
        record.subTotal = record.items.fold(
          0.0,
          (sum, i) => sum + i.taxableAmt,
        );
        record.taxTotal = record.items.fold(0.0, (sum, i) => sum + i.taxAmt);

        double itemsTotal = record.items.fold(0.0, (sum, i) => sum + i.total);
        double overallDiscAmt;
        if (record.discType == 1 && record.discount > 0) {
          overallDiscAmt = itemsTotal * record.discount / 100;
        } else {
          overallDiscAmt = record.discount;
        }
        record.total =
            itemsTotal +
            record.freight +
            record.others +
            record.roundOff -
            overallDiscAmt;

        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _supplierDebounce?.cancel();
    super.dispose();
  }
}

