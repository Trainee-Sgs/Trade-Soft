import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  TAX TYPE MODEL  (type 46)
// ─────────────────────────────────────────────────────────────────────────────
class TaxTypeModel {
  final String id;
  final String name;

  const TaxTypeModel({required this.id, required this.name});

  factory TaxTypeModel.fromJson(Map<String, dynamic> j) => TaxTypeModel(
    id: j['id']?.toString() ?? '',
    name: j['name']?.toString() ?? '',
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  TAX MODE MODEL  (type 55)
// ─────────────────────────────────────────────────────────────────────────────
class TaxModeModel {
  final String id;
  final String name;

  const TaxModeModel({required this.id, required this.name});

  factory TaxModeModel.fromJson(Map<String, dynamic> j) => TaxModeModel(
    id: j['id']?.toString() ?? '',
    name: j['name']?.toString().trim() ?? '',
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  CUSTOMER MODEL  (type 56)
// ─────────────────────────────────────────────────────────────────────────────
class CustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> j) => CustomerModel(
    id: j['id']?.toString() ?? '',
    name: j['name']?.toString() ?? '',
    mobile: j['mobile']?.toString() ?? '',
    address: j['address']?.toString() ?? '',
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  PRODUCT MODEL  (type 47)
// ─────────────────────────────────────────────────────────────────────────────
class ProductModel {
  final String id;
  final String name;
  final double tax;
  final double price;
  final double stock;

  const ProductModel({
    required this.id,
    required this.name,
    required this.tax,
    required this.price,
    required this.stock,
  });

  factory ProductModel.fromJson(Map<String, dynamic> j) {
    final pStr = [j['sprice'], j['sales_price'], j['price'], j['pprice'], j['purchase_price']]
        .firstWhere((e) => e != null && e.toString().trim().isNotEmpty && e.toString().trim() != '0' && e.toString().trim() != '0.00' && e.toString().trim() != '0.0', orElse: () => '0');
    return ProductModel(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? j['pname'] ?? '').toString().trim(),
      tax: double.tryParse((j['tax'] ?? '0').toString()) ?? 0,
      price: double.tryParse(pStr.toString()) ?? 0,
      stock: double.tryParse((j['stock'] ?? '0').toString()) ?? 0,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SUB ITEM RECORD
// ─────────────────────────────────────────────────────────────────────────────
class SdSubItemRecord {
  String id;
  String mid;
  String pid;
  String pname;
  String pcat;
  String pstockType;
  String hsn;
  String batch;
  String batchid;
  String price;
  String cgst;
  String igst;
  String sgst;
  String taxable;
  String fprice;
  String dis;
  String disc;
  String qty;
  String taxPer;
  String tax;
  String total;

  SdSubItemRecord({
    required this.id,
    required this.mid,
    required this.pid,
    required this.pname,
    required this.pcat,
    required this.pstockType,
    required this.hsn,
    required this.batch,
    required this.batchid,
    required this.price,
    required this.cgst,
    required this.igst,
    required this.sgst,
    required this.taxable,
    required this.fprice,
    required this.dis,
    required this.disc,
    required this.qty,
    required this.taxPer,
    required this.tax,
    required this.total,
  });

  static String _s(dynamic v) => v?.toString() ?? '';

  factory SdSubItemRecord.fromJson(Map<String, dynamic> j) {
    final tot = _s(j['total']);
    final totAfter = _s(j['totalaftertax']);
    final doubleVal = double.tryParse(totAfter) ?? 0.0;
    return SdSubItemRecord(
      id: _s(j['id']),
      mid: _s(j['mid']),
      pid: _s(j['pid']),
      pname: _s(j['pname']),
      pcat: _s(j['pcat']),
      pstockType: _s(j['pstock_type']),
      hsn: _s(j['hsn']),
      batch: _s(j['batch']),
      batchid: _s(j['batchid']),
      price: _s(j['price']),
      cgst: _s(j['cgst']),
      igst: _s(j['igst']),
      sgst: _s(j['sgst']),
      taxable: _s(j['taxable']),
      fprice: _s(j['fprice']),
      dis: _s(j['dis']),
      disc: _s(j['disc']),
      qty: _s(j['qty']),
      taxPer: _s(j['tax_per']),
      tax: _s(j['tax']),
      total: (doubleVal != 0.0 && totAfter.isNotEmpty) ? totAfter : tot,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  FULL DELIVERY MODEL  (type 70 – sm_main_form_59, select: *)
// ─────────────────────────────────────────────────────────────────────────────
class SdDeliveryModel {
  final String id;
  final String aid;
  final String uid;
  final String appUid;
  final String bid;
  final String cid;
  final String sno;
  final String sType;
  final String mtax;
  final String mtaxType;
  final String msType;
  final String name;
  final String mobile;
  final String address;
  final String cusId;
  final String date;
  final String refr;
  final String dueDate;
  final String cropName;
  final String cropAge;
  final String cropSpec;
  final String poRefr;
  final String dcRefr;
  final String lrRefr;
  final String repres;
  final String tMode;
  final String vNo;
  final String location;
  final String pid;
  final String pcat;
  final String pstockType;
  final String hsn;
  final String pname;
  final String batch;
  final String batchid;
  final String price;
  final String cgst;
  final String igst;
  final String sgst;
  final String taxable;
  final String fprice;
  final String dis;
  final String disc;
  final String qty;
  final String taxPer;
  final String tax;
  final String total;
  final String discount;
  final String sdtype;
  final String stockLoc;
  final String payType;
  final String payAcc;
  final String amountPaid;
  final String amountDue;
  final String round;
  String taxtotal;
  String totalaftertax;
  final String status;
  final String mref;
  final String del;
  final String isD;
  final String act;
  final String dtime;
  final String printUrl;
  List<SdSubItemRecord> items;

  SdDeliveryModel({
    required this.id,
    required this.aid,
    required this.uid,
    required this.appUid,
    required this.bid,
    required this.cid,
    required this.sno,
    required this.sType,
    required this.mtax,
    required this.mtaxType,
    required this.msType,
    required this.name,
    required this.mobile,
    required this.address,
    required this.cusId,
    required this.date,
    required this.refr,
    required this.dueDate,
    required this.cropName,
    required this.cropAge,
    required this.cropSpec,
    required this.poRefr,
    required this.dcRefr,
    required this.lrRefr,
    required this.repres,
    required this.tMode,
    required this.vNo,
    required this.location,
    required this.pid,
    required this.pcat,
    required this.pstockType,
    required this.hsn,
    required this.pname,
    required this.batch,
    required this.batchid,
    required this.price,
    required this.cgst,
    required this.igst,
    required this.sgst,
    required this.taxable,
    required this.fprice,
    required this.dis,
    required this.disc,
    required this.qty,
    required this.taxPer,
    required this.tax,
    required this.total,
    required this.discount,
    required this.sdtype,
    required this.stockLoc,
    required this.payType,
    required this.payAcc,
    required this.amountPaid,
    required this.amountDue,
    required this.round,
    required this.taxtotal,
    required this.totalaftertax,
    required this.status,
    required this.mref,
    required this.del,
    required this.isD,
    required this.act,
    required this.dtime,
    required this.items,
    this.printUrl = '',
  });

  static String _s(dynamic v) => v?.toString() ?? '';

  factory SdDeliveryModel.fromJson(Map<String, dynamic> j) => SdDeliveryModel(
    id: _s(j['id']),
    aid: _s(j['aid']),
    uid: _s(j['uid']),
    appUid: _s(j['app_uid']),
    bid: _s(j['bid']),
    cid: _s(j['cid']),
    sno: _s(j['sno']),
    sType: _s(j['s_type']),
    mtax: _s(j['mtax']),
    mtaxType: _s(j['mtax_type']),
    msType: _s(j['ms_type']),
    name: _s(j['name']),
    mobile: _s(j['mobile']),
    address: _s(j['address']),
    cusId: _s(j['cus_id']),
    date: _s(j['date']),
    refr: _s(j['refr']),
    dueDate: _s(j['due_date']),
    cropName: _s(j['crop_name']),
    cropAge: _s(j['crop_age']),
    cropSpec: _s(j['crop_spec']),
    poRefr: _s(j['po_refr']),
    dcRefr: _s(j['dc_refr']),
    lrRefr: _s(j['lr_refr']),
    repres: _s(j['repres']),
    tMode: _s(j['t_mode']),
    vNo: _s(j['v_no']),
    location: _s(j['location']),
    pid: _s(j['pid']),
    pcat: _s(j['pcat']),
    pstockType: _s(j['pstock_type']),
    hsn: _s(j['hsn']),
    pname: _s(j['pname']),
    batch: _s(j['batch']),
    batchid: _s(j['batchid']),
    price: _s(j['price']),
    cgst: _s(j['cgst']),
    igst: _s(j['igst']),
    sgst: _s(j['sgst']),
    taxable: _s(j['taxable']),
    fprice: _s(j['fprice']),
    dis: _s(j['dis']),
    disc: _s(j['disc']),
    qty: _s(j['qty']),
    taxPer: _s(j['tax_per']),
    tax: _s(j['tax']),
    total: _s(j['total']),
    discount: _s(j['Discount']),
    sdtype: _s(j['sdtype']),
    stockLoc: _s(j['stock_loc']),
    payType: _s(j['pay_type']),
    payAcc: _s(j['pay_acc']),
    amountPaid: _s(j['amountpaid']),
    amountDue: _s(j['amountdue']),
    round: _s(j['round']),
    taxtotal: _s(j['taxtotal']),
    totalaftertax: _s(j['totalaftertax']),
    status: _s(j['status']),
    mref: _s(j['mref']),
    del: _s(j['del']),
    isD: _s(j['is_d']),
    act: _s(j['act']),
    dtime: _s(j['dtime']),
    items: () {
      final rawSub = j['items'] ?? j['subdata'];
      List<SdSubItemRecord> parsedItems = [];
      if (rawSub is List) {
        parsedItems = rawSub
            .map((e) => SdSubItemRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (rawSub is String && rawSub.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawSub);
          if (decoded is List) {
            parsedItems = decoded
                .map((e) => SdSubItemRecord.fromJson(e as Map<String, dynamic>))
                .toList();
          }
        } catch (_) {}
      }
      return parsedItems;
    }(),
    printUrl: _s(j['print_url']),
  );

  double get totalAmount {
    double t = double.tryParse(totalaftertax.isNotEmpty ? totalaftertax : total) ?? 0.0;
    if (t == 0.0 && items.isNotEmpty) {
      t = items.fold(0.0, (sum, i) => sum + (double.tryParse(i.total.isNotEmpty ? i.total : i.taxable) ?? 0.0));
    }
    return t;
  }
  double get taxAmount => double.tryParse(taxtotal) ?? 0.0;

  String get displayName =>
      name.trim().isNotEmpty ? name.trim() : '(No Name)';

  String get statusLabel {
    switch (status) {
      case '1':
        return 'Delivered';
      case '2':
        return 'In Transit';
      case '3':
        return 'Pending';
      case '4':
        return 'Cancelled';
      default:
        return 'Delivered';
    }
  }

  String get formattedDate {
    try {
      if (date.isEmpty || date == 'null') return '—';
      final parts = date.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return date;
  }

  String get formattedDueDate {
    try {
      if (dueDate.isEmpty || dueDate == 'null') return '—';
      final parts = dueDate.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return dueDate;
  }

  bool get hasProductInfo =>
      pid.isNotEmpty && pid != 'null' && pname.isNotEmpty && pname != 'null';

  bool get hasCropInfo =>
      cropName.isNotEmpty && cropName != 'null' && cropName.trim().isNotEmpty;

  bool get hasTransportInfo =>
      (tMode.isNotEmpty && tMode != 'null' && tMode.trim().isNotEmpty) ||
          (vNo.isNotEmpty && vNo != 'null' && vNo.trim().isNotEmpty) ||
          (location.isNotEmpty &&
              location != 'null' &&
              location.trim().isNotEmpty);
}

// ─────────────────────────────────────────────────────────────────────────────
//  DELIVERY ITEM DATA  (used when saving – type 44)
// ─────────────────────────────────────────────────────────────────────────────
class DeliveryItemData {
  final String productId;
  final String productName;
  final String batch;
  final String batchId;
  final double price;
  final double qty;
  final double discAmt;
  final double discountPct;
  final double taxPct;
  final double taxAmt;
  final double total;

  const DeliveryItemData({
    required this.productId,
    required this.productName,
    required this.batch,
    required this.batchId,
    required this.price,
    required this.qty,
    required this.discAmt,
    required this.discountPct,
    required this.taxPct,
    required this.taxAmt,
    required this.total,
  });

  Map<String, dynamic> toJson() => {
    'pid': productId,
    'pname': productName,
    'batch': batch,
    'batchid': batchId,
    'price': price.toStringAsFixed(2),
    'qty': qty % 1 == 0 ? qty.toStringAsFixed(0) : qty.toStringAsFixed(2),
    'dis': discountPct.toStringAsFixed(2),
    'disc': discAmt.toStringAsFixed(2),
    'tax': taxAmt.toStringAsFixed(2),
    'tax_per': taxPct.toStringAsFixed(0),
    'total': total.toStringAsFixed(2),
    'totalaftertax': total.toStringAsFixed(2),
  };
}

// ─────────────────────────────────────────────────────────────────────────────
//  SAVE DELIVERY RESULT
// ─────────────────────────────────────────────────────────────────────────────
class SaveDeliveryResult {
  final bool success;
  final int? lastId;
  final String message;
  final List<Map<String, dynamic>> debugHints;

  const SaveDeliveryResult({
    required this.success,
    required this.message,
    this.lastId,
    this.debugHints = const [],
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  HELPER: extract the first complete JSON object from a possibly-dirty string
// ─────────────────────────────────────────────────────────────────────────────
Map<String, dynamic> _parseFirstJson(String raw) {
  final body = raw.trim();
  int braceCount = 0;
  int firstJsonEnd = 0;
  for (int i = 0; i < body.length; i++) {
    if (body[i] == '{') {
      braceCount++;
    } else if (body[i] == '}') {
      braceCount--;
      if (braceCount == 0) {
        firstJsonEnd = i + 1;
        break;
      }
    }
  }
  final firstJson = firstJsonEnd > 0 ? body.substring(0, firstJsonEnd) : body;
  return jsonDecode(firstJson) as Map<String, dynamic>;
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES DELIVERY PROVIDER
// ─────────────────────────────────────────────────────────────────────────────
class SalesDeliveryProvider extends ChangeNotifier {
  static const String _baseUrl =
      'https://tradesoft.co.in/api/mobile/index.php';

  static const String _type70Lt = '123';
  static const String _type70Ln = '123';
  static const String _type70DeviceId = '123';
  static const String _type70Form = 'sm_main_form_59';
  static const String _type70Select = '*';

  static const String _type47Cid = '';
  static const String _type47DeviceId = '12345';
  static const String _type47Lt = '10.1650';
  static const String _type47Ln = '77.7600';

  // ── Tax Type State ─────────────────────────────────────────────────────────
  List<TaxTypeModel> _taxTypes = [];
  bool _taxTypesLoading = false;
  List<TaxTypeModel> get taxTypes => _taxTypes;
  bool get taxTypesLoading => _taxTypesLoading;

  // ── Tax Mode State ─────────────────────────────────────────────────────────
  List<TaxModeModel> _taxModes = [];
  bool _taxModesLoading = false;
  List<TaxModeModel> get taxModes => _taxModes;
  bool get taxModesLoading => _taxModesLoading;

  // ── Customer Search State ──────────────────────────────────────────────────
  List<CustomerModel> _customerResults = [];
  bool _customerSearching = false;
  List<CustomerModel> get customerResults => _customerResults;
  bool get customerSearching => _customerSearching;

  // ── Product State (type:47 — full list) ──────────────────────────────────
  List<ProductModel> _allProducts = [];
  bool _productsLoading = false;
  String? _productsError;
  List<ProductModel> get allProducts => _allProducts;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  // ── Product Search State (type:57 — live search) ─────────────────────────
  List<ProductModel> _productSearchResults = [];
  bool _productSearchLoading = false;
  String? _productSearchError;
  List<ProductModel> get productSearchResults => _productSearchResults;
  bool get productSearchLoading => _productSearchLoading;
  String? get productSearchError => _productSearchError;

  // ── Delivery List State (type:70) ──────────────────────────────────────────
  List<SdDeliveryModel> _deliveries = [];
  bool _listLoading = false;
  String? _listError;
  List<SdDeliveryModel> get deliveries => _deliveries;
  bool get listLoading => _listLoading;
  String? get listError => _listError;

  // ── Save State ─────────────────────────────────────────────────────────────
  bool _isLoading = false;
  String _errorMessage = '';
  SaveDeliveryResult? _lastResponse;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  SaveDeliveryResult? get lastResponse => _lastResponse;

  // ══════════════════════════════════════════════════════════════════════════
  //  FETCH PRODUCTS  (type:47)
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> fetchProducts({bool forceRefresh = false}) async {
    if (_productsLoading) return;
    if (!forceRefresh && _allProducts.isNotEmpty) return;

    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final body = {
        'cid': (await SessionManager.getCid()).toString(),
        'type': '47',
        'device_id': _type47DeviceId,
        'lt': _type47Lt,
        'ln': _type47Ln,
      };

      _log('PRODUCTS API REQUEST (47)', body);

      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));

      debugPrint(
          'PRODUCTS RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false ||
            errorFld == 'false' ||
            errorFld?.toString().toLowerCase() == 'false';

        if (isSuccess) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _allProducts = data
              .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productsError = null;
          debugPrint('âœ… [SD] Products loaded: ${_allProducts.length}');
        } else {
          _productsError =
              json['message']?.toString() ?? 'Failed to load products';
          debugPrint('âŒ [SD] Products API error: $_productsError');
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
        debugPrint('âŒ [SD] Products HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      _productsError = 'Network error: $e';
      debugPrint('âŒ [SD] Products exception: $e');
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  List<ProductModel> filterProducts(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return List.from(_allProducts);
    return _allProducts
        .where((p) =>
    p.name.toLowerCase().contains(q) ||
        p.id.toLowerCase().contains(q))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  FETCH DELIVERY LIST  (type:70)
  //  FIX: Sort deliveries by id descending so newest appears first
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> fetchDeliveries() async {
    if (_listLoading) return;

    _listLoading = true;
    _listError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();

      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': '70',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'form': 'sm_main_form_59',
        'select': 'sm_main_form_59.,sm_main_form_59_1.',
        'join': 'INNER JOIN sm_main_form_59_1 ON sm_main_form_59.id = sm_main_form_59_1.mid',
      };

      _log('DELIVERY LIST (type:70 | sm_main_form_59)', body);

      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));

      debugPrint(
          'DELIVERY LIST RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false || errorFld == 'false';

        if (isSuccess) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _deliveries = data
              .map((e) =>
              SdDeliveryModel.fromJson(e as Map<String, dynamic>))
              .toList();

          // ── FIX: Sort newest delivery first (highest id at top) ──────────
          _deliveries.sort((a, b) =>
              (int.tryParse(b.id) ?? 0).compareTo(int.tryParse(a.id) ?? 0));

          _listError = null;
          debugPrint('âœ… [SD] Deliveries loaded: ${_deliveries.length}');
        } else {
          _listError =
              json['message']?.toString() ?? 'Failed to load deliveries';
          debugPrint('âŒ [SD] Delivery list API error: $_listError');
        }
      } else {
        _listError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _listError = 'Network error: $e';
      debugPrint('âŒ [SD] Delivery list exception: $e');
    } finally {
      _listLoading = false;
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  FETCH TAX TYPES  (type 46)
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> fetchTaxTypes() async {
    if (_taxTypesLoading || _taxTypes.isNotEmpty) return;
    _taxTypesLoading = true;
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
      _log('TAX TYPES API REQUEST (46)', body);
      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false || errorFld == 'false';
        if (isSuccess) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxTypes = data
              .map((e) => TaxTypeModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('âŒ [SD] Tax types exception: $e');
    } finally {
      _taxTypesLoading = false;
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  FETCH TAX MODES  (type 55)
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> fetchTaxModes() async {
    if (_taxModesLoading || _taxModes.isNotEmpty) return;
    _taxModesLoading = true;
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
      _log('TAX MODES API REQUEST (55)', body);
      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false || errorFld == 'false';
        if (isSuccess) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _taxModes = data
              .map((e) => TaxModeModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('âŒ [SD] Tax modes exception: $e');
    } finally {
      _taxModesLoading = false;
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  SEARCH CUSTOMERS  (type 56)
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      _customerResults = [];
      _customerSearching = false;
      notifyListeners();
      return;
    }
    _customerSearching = true;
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
      _log('CUSTOMER SEARCH REQUEST (56)', body);
      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false || errorFld == 'false';
        if (isSuccess) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _customerResults = data
              .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
              .toList();
        } else {
          _customerResults = [];
        }
      } else {
        _customerResults = [];
      }
    } catch (e) {
      _customerResults = [];
      debugPrint('âŒ [SD] Customer search exception: $e');
    } finally {
      _customerSearching = false;
      notifyListeners();
    }
  }

  void clearCustomerResults() {
    _customerResults = [];
    _customerSearching = false;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  SEARCH PRODUCTS ONLINE  (type:57)
  // ═══════════════════════════════════════════════════════════════════════════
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

      _log('PRODUCT SEARCH REQUEST (57)', body);

      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));

      debugPrint(
          '[SD] PRODUCT SEARCH RESPONSE [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final errorFld = json['error'];
        final isSuccess = errorFld == false ||
            errorFld == 'false' ||
            errorFld?.toString().toLowerCase() == 'false';

        if (isSuccess) {
          _productSearchResults = (json['data'] as List<dynamic>? ?? [])
              .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _productSearchError = null;
          debugPrint('âœ… [SD] Product search results: ${_productSearchResults.length}');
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
      debugPrint('âŒ [SD] Product search exception: $e');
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

  // ══════════════════════════════════════════════════════════════════════════
  //  SAVE DELIVERY  (type 44)
  // ══════════════════════════════════════════════════════════════════════════
  Future<bool> saveDelivery({
    required String customerId,
    required String customerName,
    required String customerMobile,
    required String customerAddress,
    required String reference,
    required DateTime deliveryDate,
    required DateTime dueDate,
    required double grandTotal,
    required double taxTotal,
    required String taxTypeId,
    required String taxModeId,
    required List<DeliveryItemData> items,
    String round = '0',
    String sendId = '1',
    String dispatchLoc = '',
    String shipLoc = '',
    String vehicleNo = '',
    String vehicleType = '',
    String discount = '0',
    String mainLocation = '',
    String itemDeliveryOn = '',
  }) async {
    _isLoading = true;
    _errorMessage = '';
    _lastResponse = null;
    notifyListeners();
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();
      final dataJson = jsonEncode(items.map((e) => e.toJson()).toList());
      final body = {
        'cid': cid.toString(),
        'type': '44',
        'device_id': deviceId,
        'uid': uid.toString(),
        'lt': lt.toString(),
        'ln': ln.toString(),
        'cus_id': customerId,
        's_type': '1',
        'name': customerName,
        'mobile': customerMobile,
        'address': customerAddress,
        'date': '${deliveryDate.day.toString().padLeft(2, '0')}-${deliveryDate.month.toString().padLeft(2, '0')}-${deliveryDate.year}',
        'due_date': '${dueDate.year}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}',
        'refr': reference,
        'mtax': taxTypeId,
        'mtax_type': taxModeId,
        'round': round,
        'send_id': sendId,
        'totalaftertax': grandTotal.toStringAsFixed(2),
        'taxtotal': taxTotal.toStringAsFixed(2),
        'data': dataJson,
        'location': shipLoc,
        'ship_loc': shipLoc,
        'stock_loc': dispatchLoc,
        'dispatch_loc': dispatchLoc,
        'v_no': vehicleNo,
        't_mode': vehicleType,
        'v_type': vehicleType,
        'Discount': discount,
        'discount': discount,
        'item_delivery': itemDeliveryOn,
        'sdtype': itemDeliveryOn == 'Immediate Delivery On' ? '1' : '0',
      };
      _log('SAVE DELIVERY REQUEST (44)', body);
      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 20));
      debugPrint(
          'SAVE DELIVERY RESPONSE [${response.statusCode}]: ${response.body}');
      if (response.statusCode == 200) {
        final json = _parseFirstJson(response.body);
        final success = json['status'] == 'success';
        final debugList = json['debug'] as List<dynamic>?;
        final hints = debugList
            ?.map((d) => Map<String, dynamic>.from(d as Map))
            .toList() ??
            [];
        _lastResponse = SaveDeliveryResult(
          success: success,
          message: json['message']?.toString() ?? '',
          lastId: int.tryParse(json['last_id']?.toString() ?? ''),
          debugHints: hints,
        );
        if (success) await fetchDeliveries();
        return success;
      }
      _errorMessage = 'Server error: ${response.statusCode}';
      return false;
    } catch (e) {
      _errorMessage = 'Network error: $e';
      debugPrint('âŒ [SD] Save delivery exception: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void deleteSalesDeliverySubItem(int recordId, int itemIndex) {
    final recordIndex = _deliveries.indexWhere((r) => r.id == recordId.toString() || int.tryParse(r.id) == recordId);
    if (recordIndex == -1) return;

    final record = _deliveries[recordIndex];
    if (itemIndex < 0 || itemIndex >= record.items.length) return;

    record.items.removeAt(itemIndex);
    _recalculateSalesDeliveryTotals(record);
    notifyListeners();
  }

  void editSalesDeliverySubItem(int recordId, int itemIndex, double price, double disc, double taxPer) {
    final recordIndex = _deliveries.indexWhere((r) => r.id == recordId.toString() || int.tryParse(r.id) == recordId);
    if (recordIndex == -1) return;

    final record = _deliveries[recordIndex];
    if (itemIndex < 0 || itemIndex >= record.items.length) return;

    final item = record.items[itemIndex];
    double qty = double.tryParse(item.qty) ?? 0;

    double subtotal = (price * qty) - disc;
    if (subtotal < 0) subtotal = 0;

    bool isExclusive = (record.mtaxType == '2' || record.mtaxType == 'Exclusive');
    double taxAmt = 0;
    double itemTotal = 0;

    if (isExclusive) {
      taxAmt = subtotal * taxPer / 100;
      itemTotal = subtotal + taxAmt;
    } else {
      taxAmt = subtotal * taxPer / (100 + taxPer);
      itemTotal = subtotal;
    }

    item.price = price.toStringAsFixed(2);
    item.disc = disc.toStringAsFixed(2);
    item.taxPer = taxPer.toStringAsFixed(0);
    item.tax = taxAmt.toStringAsFixed(2);
    item.total = itemTotal.toStringAsFixed(2);

    _recalculateSalesDeliveryTotals(record);
    notifyListeners();
  }

  void _recalculateSalesDeliveryTotals(SdDeliveryModel record) {
    double totalTax = 0;
    double grandTotal = 0;

    for (var item in record.items) {
      totalTax += double.tryParse(item.tax) ?? 0;
      grandTotal += double.tryParse(item.total) ?? 0;
    }

    grandTotal -= double.tryParse(record.discount) ?? 0;
    grandTotal += double.tryParse(record.round) ?? 0;

    record.taxtotal = totalTax.toStringAsFixed(2);
    record.totalaftertax = grandTotal.toStringAsFixed(2);
  }

  void resetState() {
    _isLoading = false;
    _errorMessage = '';
    _lastResponse = null;
    notifyListeners();
  }

  void _log(String title, Map<String, String> body) {
    debugPrint('┌────────────────────────────────────────────────â”');
    debugPrint('│  [SD] $title');
    debugPrint('├────────────────────────────────────────────────┤');
    debugPrint('│ URL  : $_baseUrl');
    body.forEach((k, v) => debugPrint('│ $k: $v'));
    debugPrint('└────────────────────────────────────────────────┘');
  }
}
