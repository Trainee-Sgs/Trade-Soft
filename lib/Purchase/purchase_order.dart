import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Provider/purchase_order_provider.dart';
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

// ── Order item model ──────────────────────────────────────────────────────────
class PurchaseOrderItem {
  PoProductModel? product;
  final priceCtrl = TextEditingController();
  final discCtrl = TextEditingController(text: '0');
  final qtyCtrl = TextEditingController(text: '1');
  String discType = '%';
  String tax = '0';
  bool isIncludeTax = true;

  double get price => double.tryParse(priceCtrl.text) ?? 0;
  double get qty => double.tryParse(qtyCtrl.text) ?? 1;
  double get disc => double.tryParse(discCtrl.text) ?? 0;
  double get taxPct => double.tryParse(tax) ?? 0;
  bool get isDiscPercent {
    final t = discType.trim().toLowerCase();
    return t == '%' || t.contains('%') || t.contains('percent');
  }

  double get discAmt {
    if (isDiscPercent) {
      return (price * qty) * (disc / 100);
    }
    return disc;
  }
  
  double get taxableSubTotal {
    if (isIncludeTax) {
      return (price - discAmt) * qty / (1 + taxPct / 100);
    } else {
      return (price - discAmt) * qty;
    }
  }

  double get taxAmt {
    if (isIncludeTax) {
      return (price - discAmt) * qty * taxPct / (100 + taxPct);
    } else {
      return (price - discAmt) * qty * taxPct / 100;
    }
  }

  double get total {
    if (isIncludeTax) {
      return (price - discAmt) * qty;
    } else {
      return (price - discAmt) * qty * (1 + taxPct / 100);
    }
  }

  void dispose() {
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

// ── API Item model (from items[] in list API) ────────────────────────────────
class PoApiItem {
  final String id;
  final String mid;
  final String? pid;
  final String? pcat;
  final String? hsn;
  final String? pname;
  String? price;
  String? cgst;
  String? igst;
  String? sgst;
  String? taxable;
  final String? fprice;
  String? dis;
  String? disc;
  final String? qty;
  String? taxPer;
  String? tax;
  String? total;
  final String? discount;
  final String? round;
  final String? freight;
  final String? other;
  String? taxtotal;
  String? totalaftertax;
  final String? dtime;

  PoApiItem({
    required this.id,
    required this.mid,
    this.pid,
    this.pcat,
    this.hsn,
    this.pname,
    this.price,
    this.cgst,
    this.igst,
    this.sgst,
    this.taxable,
    this.fprice,
    this.dis,
    this.disc,
    this.qty,
    this.taxPer,
    this.tax,
    this.total,
    this.discount,
    this.round,
    this.freight,
    this.other,
    this.taxtotal,
    this.totalaftertax,
    this.dtime,
  });

  factory PoApiItem.fromJson(Map<String, dynamic> j) => PoApiItem(
    id: j['id']?.toString() ?? '',
    mid: j['mid']?.toString() ?? '',
    pid: j['pid']?.toString(),
    pcat: j['pcat']?.toString(),
    hsn: j['hsn']?.toString(),
    pname: j['pname']?.toString(),
    price: j['price']?.toString(),
    cgst: j['cgst']?.toString(),
    igst: j['igst']?.toString(),
    sgst: j['sgst']?.toString(),
    taxable: j['taxable']?.toString(),
    fprice: j['fprice']?.toString(),
    dis: j['dis']?.toString(),
    disc: j['disc']?.toString(),
    qty: j['qty']?.toString(),
    taxPer: j['tax_per']?.toString(),
    tax: j['tax']?.toString(),
    total: j['total']?.toString(),
    discount: j['Discount']?.toString(),
    round: j['round']?.toString(),
    freight: j['freight']?.toString(),
    other: j['other']?.toString(),
    taxtotal: j['taxtotal']?.toString(),
    totalaftertax: j['totalaftertax']?.toString(),
    dtime: j['dtime']?.toString(),
  );
}

// ── Full API record model (type 70) ──────────────────────────────────────────
class PurchaseOrderRecord {
  final String id;
  final String? uid;
  final String? cid;
  final String? sType;
  final String? mtax;
  final String? mtaxType;
  final String name;
  final String? mobile;
  final String? address;
  final String? supId;
  final String? date;
  final String? refr;
  String? discount;
  final String? sdtype;
  final String? stockLoc;
  final String? round;
  final String? freight;
  final String? other;
  String? taxtotal;
  String? totalaftertax;
  final String? status;
  final String? mref;
  final String? dtime;
  final List<PoApiItem> _items;
  List<PoApiItem> get items => _items;
  final String printUrl;

  // Legacy fields kept for backwards compat with card/detail widgets
  String get orderNo => 'PO-${id.padLeft(4, '0')}';
  String get vendorName => name.isNotEmpty ? name : '—';
  String get phone => mobile ?? '';
  String get gstin => '';
  String get formattedDate {
    if (date == null || date!.isEmpty) return '—';
    try {
      final parts = date!.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return date!;
  }

  double get total => double.tryParse(totalaftertax ?? '0') ?? 0;

  PurchaseOrderRecord({
    required this.id,
    this.uid,
    this.cid,
    this.sType,
    this.mtax,
    this.mtaxType,
    required this.name,
    this.mobile,
    this.address,
    this.supId,
    this.date,
    this.refr,
    this.discount,
    this.sdtype,
    this.stockLoc,
    this.round,
    this.freight,
    this.other,
    this.taxtotal,
    this.totalaftertax,
    this.status,
    this.mref,
    this.dtime,
    List<PoApiItem>? items,
    this.printUrl = '',
  }) : _items = items != null ? List<PoApiItem>.from(items) : [];

  factory PurchaseOrderRecord.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final itemList = rawItems is List
        ? rawItems
              .map((e) => PoApiItem.fromJson(e as Map<String, dynamic>))
              .toList()
        : <PoApiItem>[];
    return PurchaseOrderRecord(
      id: j['id']?.toString() ?? '0',
      uid: j['uid']?.toString(),
      cid: j['cid']?.toString(),
      sType: j['s_type']?.toString(),
      mtax: j['mtax']?.toString(),
      mtaxType: j['mtax_type']?.toString(),
      name: j['name']?.toString() ?? '',
      mobile: j['mobile']?.toString(),
      address: j['address']?.toString(),
      supId: j['sup_id']?.toString(),
      date: j['date']?.toString(),
      refr: j['refr']?.toString(),
      discount: j['Discount']?.toString(),
      sdtype: j['sdtype']?.toString(),
      stockLoc: j['stock_loc']?.toString(),
      round: j['round']?.toString(),
      freight: j['freight']?.toString(),
      other: j['other']?.toString(),
      taxtotal: j['taxtotal']?.toString(),
      totalaftertax: j['totalaftertax']?.toString(),
      status: j['status']?.toString(),
      mref: j['mref']?.toString(),
      dtime: j['dtime']?.toString(),
      items: itemList,
      printUrl: j['print_url']?.toString() ?? '',
    );
  }
}

// ── Purchase Order List Provider (type 70) ───────────────────────────────────
class PoListProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  List<PurchaseOrderRecord> _orders = [];
  bool _loading = false;
  String? _error;

  List<PurchaseOrderRecord> get orders => _orders;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchOrders() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();

      final body = {
        'cid': cid.toString(),
        'type': '70',
        'lt': lt.toString(),
        'ln': ln.toString(),
        'device_id': deviceId,
        'form': 'sm_main_form_62',
        'select': 'sm_main_form_62.,sm_main_form_62_1.',
        'join': 'INNER JOIN sm_main_form_62_1 ON sm_main_form_62.id=sm_main_form_62_1.mid',
      };

      debugPrint('┌──────────────────────────────────────────────┐');
      debugPrint('│  [PO LIST] FETCH REQUEST (type 70)            │');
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
          .timeout(const Duration(seconds: 20));

      debugPrint(
        '[PO LIST] RESPONSE [${response.statusCode}]: ${response.body.substring(0, response.body.length.clamp(0, 500))}',
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>? ?? [];
          _orders = data
              .map(
                (e) => PurchaseOrderRecord.fromJson(e as Map<String, dynamic>),
              )
              .toList();
          _error = null;
          debugPrint('✅ [PO LIST] Loaded ${_orders.length} orders');
        } else {
          _error = json['message']?.toString() ?? 'API returned error';
          debugPrint('❌ [PO LIST] API error: $_error');
        }
      } else {
        _error = 'Server error: ${response.statusCode}';
      }
    } on SocketException {
      _error = 'No internet connection';
    } on TimeoutException {
      _error = 'Request timed out';
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void refresh() => fetchOrders();

  void deletePurchaseOrderSubItem(String recordId, int itemIndex) {
    final idx = _orders.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _orders[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        double oldGrandTotal = record.items.fold(0.0, (sum, item) => sum + (double.tryParse(item.totalaftertax ?? '0') ?? 0.0));
        record.items.removeAt(itemIndex);
        double newGrandTotal = record.items.fold(0.0, (sum, item) => sum + (double.tryParse(item.totalaftertax ?? '0') ?? 0.0));
        double diff = newGrandTotal - oldGrandTotal;

        double currentTotal = double.tryParse(record.totalaftertax ?? '0') ?? 0;
        record.totalaftertax = (currentTotal + diff).toStringAsFixed(2);

        double newTaxTotal = record.items.fold(0.0, (sum, item) => sum + (double.tryParse(item.tax ?? '0') ?? 0.0));
        record.taxtotal = newTaxTotal.toStringAsFixed(2);

        double newDiscount = record.items.fold(0.0, (sum, item) => sum + (double.tryParse(item.disc ?? item.dis ?? '0') ?? 0.0));
        record.discount = newDiscount.toStringAsFixed(2);

        notifyListeners();
      }
    }
  }

  void editPurchaseOrderSubItem(String recordId, int itemIndex, double price, double disc, double taxPer) {
    final idx = _orders.indexWhere((r) => r.id == recordId);
    if (idx != -1) {
      final record = _orders[idx];
      if (itemIndex >= 0 && itemIndex < record.items.length) {
        final item = record.items[itemIndex];
        double oldGrandTotal = record.items.fold(0.0, (sum, i) => sum + (double.tryParse(i.totalaftertax ?? '0') ?? 0.0));

        // Update item values
        item.price = price.toStringAsFixed(2);
        item.dis = disc.toStringAsFixed(2);
        item.disc = disc.toStringAsFixed(2);
        item.taxPer = taxPer.toStringAsFixed(0);

        // Recalculate item tax & total
        double qty = double.tryParse(item.qty ?? '0') ?? 0.0;
        double subtotal = price * qty;
        double discAmt = disc; // Discount in Rs
        bool isIncludeTax = (record.mtax == '1');

        double taxAmt = 0;
        double total = 0;
        if (isIncludeTax) {
          taxAmt = (subtotal - discAmt) * taxPer / (100 + taxPer);
          total = subtotal - discAmt;
        } else {
          taxAmt = (subtotal - discAmt) * taxPer / 100;
          total = (subtotal - discAmt) * (1 + taxPer / 100);
        }

        item.tax = taxAmt.toStringAsFixed(2);
        item.totalaftertax = total.toStringAsFixed(2);
        item.total = total.toStringAsFixed(2);
        item.taxable = (subtotal - discAmt).toStringAsFixed(2);

        // CGST / SGST / IGST calculation
        bool isCgstSgst = record.mtaxType == '1' || 
                         record.items.any((i) => (double.tryParse(i.cgst ?? '0') ?? 0) > 0 || (double.tryParse(i.sgst ?? '0') ?? 0) > 0);
        if (isCgstSgst) {
          item.cgst = (taxAmt / 2).toStringAsFixed(2);
          item.sgst = (taxAmt / 2).toStringAsFixed(2);
          item.igst = '0.00';
        } else {
          item.cgst = '0.00';
          item.sgst = '0.00';
          item.igst = taxAmt.toStringAsFixed(2);
        }

        double newGrandTotal = record.items.fold(0.0, (sum, i) => sum + (double.tryParse(i.totalaftertax ?? '0') ?? 0.0));
        double diff = newGrandTotal - oldGrandTotal;

        double currentTotal = double.tryParse(record.totalaftertax ?? '0') ?? 0;
        record.totalaftertax = (currentTotal + diff).toStringAsFixed(2);

        double newTaxTotal = record.items.fold(0.0, (sum, i) => sum + (double.tryParse(i.tax ?? '0') ?? 0.0));
        record.taxtotal = newTaxTotal.toStringAsFixed(2);

        double newDiscount = record.items.fold(0.0, (sum, i) => sum + (double.tryParse(i.disc ?? i.dis ?? '0') ?? 0.0));
        record.discount = newDiscount.toStringAsFixed(2);

        notifyListeners();
      }
    }
  }
}

// =============================================================================
//  PURCHASE ORDER PAGE
// =============================================================================
class PurchaseOrderPage extends StatefulWidget {
  const PurchaseOrderPage({super.key});
  @override
  State<PurchaseOrderPage> createState() => _PurchaseOrderPageState();
}

class _PurchaseOrderPageState extends State<PurchaseOrderPage> {
  DateTime _listFromDate = DateTime.now();
  DateTime _listToDate = DateTime.now();

  bool _isDateInRange(String? dateStr, DateTime fromDate, DateTime toDate) {
    if (dateStr == null || dateStr.isEmpty || dateStr == 'null') return true;
    try {
      DateTime parsed;
      if (dateStr.contains('-')) {
        final parts = dateStr.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          } else {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          }
        } else {
          parsed = DateTime.parse(dateStr);
        }
      } else if (dateStr.contains('/')) {
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          if (parts[2].length == 4) {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          } else {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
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

  int _tab = 1;

  String _taxType = '';
  String _taxMode = '';
  String _billType = '';
  String _tcsMode = '';

  DateTime _orderDate = DateTime.now();
  final _refInvoiceCtrl = TextEditingController();

  final List<bool> _expanded = [true, false, false, false, false];

  final _supplierNameCtrl = TextEditingController();
  final _supplierAddressCtrl = TextEditingController();

  PoSupplierModel? _selectedSupplier;
  bool _supplierDropdownOpen = false;

  final _vehicleNo = TextEditingController();
  final _dispatchLoc = TextEditingController();
  final _shipToLoc = TextEditingController();

  int _poNumber = 5;
  String get _poLabel => 'PO-${_poNumber.toString().padLeft(4, '0')}';

  final List<PurchaseOrderItem> _items = [];

  final _searchCtrl = TextEditingController();
  String _query = '';

  // ── Payment summary fields ─────────────────────────────────────────────────
  final _freightCtrl = TextEditingController(text: '0');
  final _otherCtrl = TextEditingController(text: '0');
  final _discountCtrl = TextEditingController(text: '0');
  final _roundCtrl = TextEditingController(text: '0');

  final String _payType = '1';
  final String _payAcc = '1';
  final String _stockLoc = '1';

  late final PoListProvider _listProvider;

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
        'lt': '123',
        'ln': '123',
        'device_id': '123',
        'list_id': '178',
      };
      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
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
              _loadingDiscountOptions = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('DISCOUNT OPTIONS FETCH ERROR: $e');
    }
    if (mounted) setState(() => _loadingDiscountOptions = false);
  }
  // ── Computed totals ────────────────────────────────────────────────────────
  double get _itemsSubTotal =>
      _items.fold(0.0, (s, i) => s + i.taxableSubTotal);
  double get _itemsTaxTotal => _items.fold(0.0, (s, i) => s + i.taxAmt);
  double get _freight => double.tryParse(_freightCtrl.text) ?? 0;
  double get _other => double.tryParse(_otherCtrl.text) ?? 0;
  double get _discountVal => double.tryParse(_discountCtrl.text) ?? 0;
  double get _roundVal => double.tryParse(_roundCtrl.text) ?? 0;
  double get _grandTotal =>
      _itemsSubTotal +
      _itemsTaxTotal +
      _freight +
      _other -
      _discountVal +
      _roundVal;
  double get _totalWeight => _items.fold(0.0, (s, i) => s + i.qty);

  bool get _isIncludeTax {
    final mode = _taxMode.toLowerCase();
    if (mode.isEmpty) return true; // Default fallback to Include Tax
    return mode.contains('include');
  }

  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      final isInc = _isIncludeTax;
      for (final item in _items) {
        item.isIncludeTax = isInc;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchDiscountOptions();
    _listProvider = PoListProvider();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listProvider.fetchOrders();
      final provider = context.read<PurchaseOrderProvider>();
      provider.fetchTaxTypes();
      provider.fetchTaxModes();
      provider.fetchTcs();
      provider.fetchBillTypes();
      provider.addListener(_onProviderChanged);
    });
  }

  void _onProviderChanged() {
    if (!mounted) return;
    final provider = context.read<PurchaseOrderProvider>();
    if (_taxType.isEmpty && provider.taxTypes.isNotEmpty) {
      setState(() => _taxType = provider.taxTypes.first.name);
    }
    if (_taxMode.isEmpty && provider.taxModes.isNotEmpty) {
      _updateTaxMode(provider.taxModes.first.name);
    }
    if (_tcsMode.isEmpty && provider.tcsList.isNotEmpty) {
      setState(() => _tcsMode = provider.tcsList.first.name);
    }
    if (_billType.isEmpty && provider.billTypes.isNotEmpty) {
      setState(() => _billType = provider.billTypes.first.name);
    }
  }

  @override
  void dispose() {
    try {
      final provider = context.read<PurchaseOrderProvider>();
      provider.removeListener(_onProviderChanged);
      provider.clearSuppliers();
      provider.clearProducts();
    } catch (_) {}
    _listProvider.dispose();
    _supplierNameCtrl.dispose();
    _supplierAddressCtrl.dispose();
    _vehicleNo.dispose();
    _dispatchLoc.dispose();
    _shipToLoc.dispose();
    _searchCtrl.dispose();
    _refInvoiceCtrl.dispose();
    _freightCtrl.dispose();
    _otherCtrl.dispose();
    _discountCtrl.dispose();
    _roundCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  List<PurchaseOrderRecord> get _filtered {
    final mapped = _listProvider.orders;
    List<PurchaseOrderRecord> list = mapped.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();

    if (_query.trim().isEmpty) return list;
    final q = _query.toLowerCase();
    return list
        .where(
          (o) =>
              o.vendorName.toLowerCase().contains(q) ||
              o.orderNo.toLowerCase().contains(q) ||
              o.phone.contains(q) ||
              (o.refr ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickOrderDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _orderDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _orderDate = picked);
  }

  void _onProductSelected(PurchaseOrderItem item, PoProductModel product) {
    item.product = product;
    item.priceCtrl.text = product.price > 0
        ? product.price.toStringAsFixed(0)
        : '';
    item.qtyCtrl.text = '1';
    item.tax = product.tax.toString();
    setState(() {});
  }

  void _openDetail(PurchaseOrderRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: _listProvider,
        child: _PurchaseOrderDetailSheet(record: record),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  SAVE PURCHASE ORDER — type 64
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> _savePurchaseOrder() async {
    final provider = context.read<PurchaseOrderProvider>();

    if (_selectedSupplier == null && _supplierNameCtrl.text.trim().isEmpty) {
      _showSnack('Please select or enter a supplier name', isError: true);
      return;
    }
    if (_items.isEmpty || !_items.any((i) => i.product != null)) {
      _showSnack('Please add at least one item', isError: true);
      return;
    }

    final billTypeId =
        provider.getBillTypeByName(_billType)?.id ??
        provider.billTypes.firstOrNull?.id ??
        '1';
    final taxModeId =
        provider.getTaxModeByName(_taxMode)?.id.toString() ??
        provider.taxModes.firstOrNull?.id.toString() ??
        '1';
    final taxTypeId =
        provider.getTaxTypeByName(_taxType)?.id.toString() ??
        provider.taxTypes.firstOrNull?.id.toString() ??
        '1';

    final validItems = _items.where((i) => i.product != null).toList();
    final dataArray = validItems
        .map(
          (item) => {
            'pid': item.product!.id.toString(),
            'pname': item.product!.name,
            'price': item.price.toStringAsFixed(2),
            'qty': item.qty.toStringAsFixed(0),
            'disc': item.discAmt.toStringAsFixed(2),
            'tax_per': item.tax,
            'tax': item.taxAmt.toStringAsFixed(2),
            'total': item.total.toStringAsFixed(2),
          },
        )
        .toList();

    final result = await provider.savePurchaseOrder(
      supplierId: _selectedSupplier?.id ?? '0',
      supplierName: _selectedSupplier?.name ?? _supplierNameCtrl.text.trim(),
      supplierMobile: _selectedSupplier?.mobile ?? '',
      supplierAddress: _supplierAddressCtrl.text.trim(),
      date: _fmt(_orderDate),
      billTypeId: billTypeId,
      refInvoice: _refInvoiceCtrl.text.trim(),
      taxModeId: taxModeId,
      taxTypeId: taxTypeId,
      roundOff: _roundVal,
      totalAfterTax: _grandTotal,
      taxTotal: _itemsTaxTotal,
      amountPaid: _grandTotal,
      amountDue: 0,
      discount: _discountVal,
      freight: _freight,
      other: _other,
      payType: _payType,
      payAcc: _payAcc,
      stockLoc: _stockLoc,
      items: dataArray,
    );

    if (!mounted) return;

    if (result != null && result.success) {
      _showSnack('Purchase Order saved! ID: ${result.lastId}', isError: false);
      _listProvider.fetchOrders(); // refresh list
      setState(() {
        _poNumber++;
        _tab = 1;
        for (final i in _items) {
          i.dispose();
        }
        _items.clear();
        _selectedSupplier = null;
        _supplierNameCtrl.clear();
        _supplierAddressCtrl.clear();
        _refInvoiceCtrl.clear();
        _freightCtrl.text = '0';
        _otherCtrl.text = '0';
        _discountCtrl.text = '0';
        _roundCtrl.text = '0';
        _orderDate = DateTime.now();
        _taxType = provider.taxTypes.isNotEmpty
            ? provider.taxTypes.first.name
            : '';
        _taxMode = provider.taxModes.isNotEmpty
            ? provider.taxModes.first.name
            : '';
        _billType = provider.billTypes.isNotEmpty
            ? provider.billTypes.first.name
            : '';
        _tcsMode = provider.tcsList.isNotEmpty
            ? provider.tcsList.first.name
            : '';
        for (int k = 0; k < _expanded.length; k++) {
          _expanded[k] = false;
        }
        _expanded[1] = true;
      });
    } else {
      _showSnack(
        provider.savePoError ?? 'Failed to save purchase order',
        isError: true,
      );
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.red : AppColors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 3 : 2),
      ),
    );
  }

  // ── Common widgets ────────────────────────────────────────────────────────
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

  InputDecoration _dec(String hint, {bool hasError = false}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    filled: true,
    fillColor: hasError ? const Color(0xFFFFF0F0) : Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? AppColors.red : AppColors.border,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? AppColors.red : AppColors.border,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: hasError ? AppColors.red : AppColors.primaryLight,
        width: 1.5,
      ),
    ),
  );

  Widget _tf(
    TextEditingController c,
    String hint, {
    TextInputType kb = TextInputType.text,
    int lines = 1,
    bool hasError = false,
    VoidCallback? onChange,
  }) => TextField(
    controller: c,
    keyboardType: kb,
    maxLines: lines,
    onChanged: onChange != null ? (_) => onChange() : null,
    style: TextStyle(
      fontSize: 13.5,
      color: hasError ? AppColors.red : AppColors.textDark,
    ),
    decoration: _dec(hint, hasError: hasError),
  );

  Widget _prefixField({
    required String prefixLabel,
    TextEditingController? controller,
    String hintText = '',
    bool readOnly = false,
    String? readOnlyValue,
    Color? valueColor,
    VoidCallback? onChange,
  }) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFFF0F4F8),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(8),
              bottomLeft: Radius.circular(8),
            ),
            border: Border(right: BorderSide(color: AppColors.border)),
          ),
          child: Text(
            prefixLabel,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMid,
            ),
          ),
        ),
        Expanded(
          child: readOnly
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Text(
                    readOnlyValue ?? '',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: valueColor ?? AppColors.textDark,
                    ),
                  ),
                )
              : TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  onChanged: onChange != null ? (_) => onChange() : null,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 13,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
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
  );

  Widget _row2(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val,
        onChanged: fn,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: AppColors.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(''),
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _dateFld() => GestureDetector(
    onTap: _pickOrderDate,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
            _fmt(_orderDate),
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          ),
          const Spacer(),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: AppColors.textMid,
          ),
        ],
      ),
    ),
  );

  Widget _loadingFieldWidget(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textLight),
        ),
      ],
    ),
  );

  Widget _retryFieldWidget(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.red.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.refresh_rounded, size: 16, color: AppColors.red),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.red),
          ),
        ],
      ),
    ),
  );

  // ═══════════════════════════════════════════════════════════════════════════
  //  DROPDOWN WIDGETS (same as original)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _billTypeDropdown() {
    return Consumer<PurchaseOrderProvider>(
      builder: (context, provider, _) {
        if (provider.billTypesLoading) return _loadingFieldWidget('Loading...');
        if (provider.billTypesError != null && provider.billTypes.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchBillTypes(),
          );
        }
        if (provider.billTypes.isEmpty) {
          return _dd(
            _billType.isEmpty ? 'Wholesale B-B' : _billType,
            [
              'Wholesale B-B',
              'Retail',
              'Bill of Supply',
              'Branch Supply',
              'CS Retail',
              'SS',
            ],
            (v) => setState(() => _billType = v ?? 'Wholesale B-B'),
          );
        }
        final names = provider.billTypes.map((b) => b.name.trim()).toList();
        final validCurrent = names.contains(_billType.trim())
            ? _billType.trim()
            : names.first;
        if (validCurrent != _billType) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _billType = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _billType = v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  Widget _taxTypeDropdown() {
    return Consumer<PurchaseOrderProvider>(
      builder: (context, provider, _) {
        if (provider.taxTypesLoading) return _loadingFieldWidget('Loading...');
        if (provider.taxTypesError != null && provider.taxTypes.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchTaxTypes(),
          );
        }
        if (provider.taxTypes.isEmpty) {
          return _dd(
            _taxType.isEmpty ? 'CGST/SGST' : _taxType,
            ['CGST/SGST', 'IGST', 'No Tax'],
            (v) => setState(() => _taxType = v ?? 'CGST/SGST'),
          );
        }
        final names = provider.taxTypes.map((t) => t.name).toList();
        final validCurrent = names.contains(_taxType) ? _taxType : names.first;
        if (validCurrent != _taxType) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _taxType = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _taxType = v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  Widget _taxModeDropdown() {
    return Consumer<PurchaseOrderProvider>(
      builder: (context, provider, _) {
        if (provider.taxModesLoading) return _loadingFieldWidget('Loading...');
        if (provider.taxModesError != null && provider.taxModes.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchTaxModes(),
          );
        }
        if (provider.taxModes.isEmpty) {
          return _dd(
            _taxMode.isEmpty ? 'Include Tax' : _taxMode,
            ['Include Tax', 'Exclude Tax'],
            (v) => _updateTaxMode(v ?? 'Include Tax'),
          );
        }
        final names = provider.taxModes.map((t) => t.name).toList();
        final validCurrent = names.contains(_taxMode) ? _taxMode : names.first;
        if (validCurrent != _taxMode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _updateTaxMode(validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) _updateTaxMode(v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  Widget _tcsDropdown() {
    return Consumer<PurchaseOrderProvider>(
      builder: (context, provider, _) {
        if (provider.tcsLoading) return _loadingFieldWidget('Loading...');
        if (provider.tcsError != null && provider.tcsList.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchTcs(),
          );
        }
        if (provider.tcsList.isEmpty) {
          return _dd(
            _tcsMode.isEmpty ? 'NO TCS' : _tcsMode,
            ['NO TCS', 'TCS 0.075%', 'TCS 0.1%'],
            (v) => setState(() => _tcsMode = v ?? 'NO TCS'),
          );
        }
        final names = provider.tcsList.map((t) => t.name).toList();
        final validCurrent = names.contains(_tcsMode) ? _tcsMode : names.first;
        if (validCurrent != _tcsMode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _tcsMode = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _tcsMode = v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  SUPPLIER SEARCH FIELD
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _supplierSearchField() {
    return Consumer<PurchaseOrderProvider>(
      builder: (context, provider, _) {
        final results = provider.suppliers;
        final isLoading = provider.suppliersLoading;
        final isOpen = _supplierDropdownOpen;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: isOpen
                    ? const BorderRadius.vertical(top: Radius.circular(8))
                    : BorderRadius.circular(8),
                border: Border.all(
                  color: isOpen ? AppColors.primaryLight : AppColors.border,
                  width: isOpen ? 1.5 : 1,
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
                      controller: _supplierNameCtrl,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textDark,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search supplier name...',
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
                        setState(() => _supplierDropdownOpen = true);
                        final text = _supplierNameCtrl.text.trim();
                        if (text.isNotEmpty) provider.searchSuppliers(text);
                      },
                      onChanged: (v) {
                        setState(() {
                          _supplierDropdownOpen = true;
                          if (_selectedSupplier != null &&
                              v != _selectedSupplier!.name) {
                            _selectedSupplier = null;
                            _supplierAddressCtrl.clear();
                          }
                        });
                        provider.searchSuppliers(v);
                      },
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (_selectedSupplier != null ||
                          _supplierNameCtrl.text.isNotEmpty) {
                        _supplierNameCtrl.clear();
                        _supplierAddressCtrl.clear();
                        setState(() {
                          _selectedSupplier = null;
                          _supplierDropdownOpen = false;
                        });
                        provider.clearSuppliers();
                      } else {
                        setState(
                          () => _supplierDropdownOpen = !_supplierDropdownOpen,
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12, left: 6),
                      child:
                          _selectedSupplier != null ||
                              _supplierNameCtrl.text.isNotEmpty
                          ? const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: AppColors.textLight,
                            )
                          : AnimatedRotation(
                              turns: _supplierDropdownOpen ? 0.5 : 0,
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
            if (isOpen)
              Container(
                constraints: const BoxConstraints(maxHeight: 210),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF0F3),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                  border: Border.all(color: AppColors.primaryLight, width: 1.5),
                ),
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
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
                            SizedBox(width: 10),
                            Text(
                              'Searching...',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textLight,
                              ),
                            ),
                          ],
                        ),
                      )
                    : results.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _supplierNameCtrl.text.isEmpty
                              ? 'Type to search suppliers'
                              : 'No suppliers found',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textLight,
                          ),
                        ),
                      )
                    : ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(8),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: results.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, i) {
                            final s = results[i];
                            final isSelected = _selectedSupplier?.id == s.id;
                            return InkWell(
                              onTap: () {
                                _supplierNameCtrl.text = s.name;
                                _supplierAddressCtrl.text = s.address;
                                setState(() {
                                  _selectedSupplier = s;
                                  _supplierDropdownOpen = false;
                                });
                                provider.clearSuppliers();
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
                                            s.name,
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
                                          if (s.mobile.isNotEmpty ||
                                              s.address.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                if (s.mobile.isNotEmpty)
                                                  s.mobile,
                                                if (s.address.isNotEmpty)
                                                  s.address,
                                              ].join('  •  '),
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.textMid,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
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

  // ── Item Preview Card ─────────────────────────────────────────────────────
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
              ],
            ),
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _previewCell(
                    'Price',
                    'Rs. ${item.price.toStringAsFixed(2)}',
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
                        ? '- Rs. ${item.discAmt.toStringAsFixed(2)}'
                        : '—',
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
                      'Rs. ${item.taxAmt.toStringAsFixed(2)}',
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
                      'Rs. ${item.total.toStringAsFixed(2)}',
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
            onTap: () => _showItemFormSheet(existingIndex: i),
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

  // ── Add/Edit Item Sheet ────────────────────────────────────────────────────
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit ? _items[existingIndex] : PurchaseOrderItem();
    workItem.isIncludeTax = _isIncludeTax;
    final provider = context.read<PurchaseOrderProvider>();

    final productSearchCtrl = TextEditingController(
      text: workItem.product?.name ?? '',
    );
    final productFocusNode = FocusNode();
    bool showDropdown = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            void rebuild() => setSheetState(() {});

            Widget productDropdown() {
              return Consumer<PurchaseOrderProvider>(
                builder: (_, prov, _) {
                  final isLoading = prov.productSearchLoading;
                  final hasError = prov.productSearchError != null;
                  final allProducts = prov.productSearchResults;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: showDropdown
                              ? const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                )
                              : BorderRadius.circular(8),
                          border: Border.all(
                            color: showDropdown
                                ? AppColors.primaryLight
                                : AppColors.border,
                            width: showDropdown ? 1.5 : 1,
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
                                controller: productSearchCtrl,
                                focusNode: productFocusNode,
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
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  filled: false,
                                ),
                                onTap: () {
                                  setSheetState(() => showDropdown = true);
                                  prov.searchProductsOnline(
                                    query: productSearchCtrl.text,
                                  );
                                },
                                onChanged: (v) {
                                  setSheetState(() => showDropdown = true);
                                  prov.searchProductsOnline(query: v);
                                },
                              ),
                            ),
                            if (hasError && !isLoading)
                              GestureDetector(
                                onTap: () => prov.searchProductsOnline(
                                  query: productSearchCtrl.text,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.only(right: 10, left: 4),
                                  child: Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                    color: AppColors.red,
                                  ),
                                ),
                              )
                            else
                              GestureDetector(
                                onTap: () {
                                  if (workItem.product != null ||
                                      productSearchCtrl.text.isNotEmpty) {
                                    workItem.product = null;
                                    workItem.priceCtrl.clear();
                                    workItem.qtyCtrl.text = '1';
                                    workItem.tax = '0';
                                    productSearchCtrl.clear();
                                    prov.clearProductSearch();
                                    setSheetState(() => showDropdown = false);
                                    setState(() {});
                                  } else {
                                    setSheetState(
                                      () => showDropdown = !showDropdown,
                                    );
                                    if (showDropdown) {
                                      prov.searchProductsOnline(
                                        query: productSearchCtrl.text,
                                      );
                                    }
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    right: 12,
                                    left: 6,
                                  ),
                                  child:
                                      workItem.product != null ||
                                          productSearchCtrl.text.isNotEmpty
                                      ? const Icon(
                                          Icons.close_rounded,
                                          size: 17,
                                          color: AppColors.textLight,
                                        )
                                      : AnimatedRotation(
                                          turns: showDropdown ? 0.5 : 0,
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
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
                      if (showDropdown)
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
                                  padding: EdgeInsets.symmetric(vertical: 18),
                                  child: Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.primaryLight,
                                      ),
                                    ),
                                  ),
                                )
                              : allProducts.isEmpty
                              ? const SizedBox.shrink()
                              : ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(8),
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    padding: EdgeInsets.zero,
                                    itemCount: allProducts.length,
                                    separatorBuilder: (_, _) => const Divider(
                                      height: 1,
                                      color: AppColors.border,
                                    ),
                                    itemBuilder: (_, i) {
                                      final p = allProducts[i];
                                      final isSelected =
                                          workItem.product?.id == p.id;
                                      return InkWell(
                                        onTap: () {
                                          _onProductSelected(workItem, p);
                                          productSearchCtrl.text = p.name;
                                          productFocusNode.unfocus();
                                          prov.clearProductSearch();
                                          setSheetState(
                                            () => showDropdown = false,
                                          );
                                          setState(() {});
                                        },
                                        child: Container(
                                          color: isSelected
                                              ? AppColors.primaryLight
                                                    .withOpacity(0.15)
                                              : const Color(0xFFEEF0F3),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? AppColors.primaryLight
                                                            .withOpacity(0.15)
                                                      : AppColors.bg,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    p.name.isNotEmpty
                                                        ? p.name[0]
                                                              .toUpperCase()
                                                        : '?',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: isSelected
                                                          ? AppColors
                                                                .primaryLight
                                                          : AppColors.textMid,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      p.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight: isSelected
                                                            ? FontWeight.w700
                                                            : FontWeight.w500,
                                                        color: isSelected
                                                            ? AppColors
                                                                  .primaryLight
                                                            : AppColors
                                                                  .textDark,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'Rs. ${p.price.toStringAsFixed(2)}  •  Stock: ${p.stock}',
                                                      style: const TextStyle(
                                                        fontSize: 10.5,
                                                        color:
                                                            AppColors.textMid,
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

            Widget lbl(String t) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                t,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMid,
                ),
              ),
            );

            Widget tf(
              TextEditingController c,
              String hint, {
              TextInputType kb = TextInputType.text,
            }) => TextField(
              controller: c,
              keyboardType: kb,
              onChanged: (_) => rebuild(),
              style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
              decoration: _dec(hint),
            );

            final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

            return WillPopScope(
              onWillPop: () async {
                provider.clearProducts();
                return true;
              },
              child: SafeArea(
                top: false,
                child: AnimatedPadding(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(bottom: keyboardHeight),
                  child: Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(sheetCtx).size.height * 0.92,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF4F6F9),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Row(
                            children: [
                              Text(
                                isEdit ? 'Edit Order Item' : 'Add Order Item',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () {
                                  provider.clearProducts();
                                  Navigator.pop(sheetCtx);
                                },
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                lbl('Product / Description'),
                                productDropdown(),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          lbl('Price (Rs.)'),
                                          tf(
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          lbl('Quantity'),
                                          tf(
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          lbl('Discount'),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppColors.border,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 72,
                                                  child: DropdownButtonFormField<String>(
                                                    value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == workItem.discType || o['value'] == workItem.discType))
                                                        ? (_discountOptions.firstWhere((o) => o['label'] == workItem.discType || o['value'] == workItem.discType, orElse: () => _discountOptions.first)['label'])
                                                        : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : workItem.discType),
                                                    isExpanded: true,
                                                    onChanged: (v) {
                                                      workItem.discType = v!;
                                                      rebuild();
                                                    },
                                                    icon: const Icon(
                                                      Icons
                                                          .arrow_drop_down_rounded,
                                                      size: 16,
                                                      color: AppColors.textMid,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: AppColors.textDark,
                                                    ),
                                                    decoration:
                                                        const InputDecoration(
                                                          contentPadding:
                                                              EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 12,
                                                              ),
                                                          border:
                                                              InputBorder.none,
                                                          enabledBorder:
                                                              InputBorder.none,
                                                          focusedBorder:
                                                              InputBorder.none,
                                                          filled: false,
                                                        ),
                                                    items: (_discountOptions.isNotEmpty
                                                            ? _discountOptions.map((e) => e['label']!).toList()
                                                            : ['%', 'Rs.'])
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
                                                    controller:
                                                        workItem.discCtrl,
                                                    keyboardType:
                                                        const TextInputType.numberWithOptions(
                                                          decimal: true,
                                                        ),
                                                    onChanged: (_) => rebuild(),
                                                    style: const TextStyle(
                                                      fontSize: 13.5,
                                                      color: AppColors.textDark,
                                                    ),
                                                    decoration:
                                                        const InputDecoration(
                                                          hintText: '0',
                                                          hintStyle: TextStyle(
                                                            color: AppColors
                                                                .textLight,
                                                            fontSize: 13,
                                                          ),
                                                          contentPadding:
                                                              EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 12,
                                                              ),
                                                          border:
                                                              InputBorder.none,
                                                          enabledBorder:
                                                              InputBorder.none,
                                                          focusedBorder:
                                                              InputBorder.none,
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          lbl('Tax (%)'),
                                          DropdownButtonFormField<String>(
                                            initialValue:
                                                [
                                                  '0',
                                                  '5',
                                                  '12',
                                                  '18',
                                                  '28',
                                                ].contains(workItem.tax)
                                                ? workItem.tax
                                                : '0',
                                            isExpanded: true,
                                            onChanged: (v) {
                                              workItem.tax = v!;
                                              rebuild();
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
                                            decoration: _dec(''),
                                            items: ['0', '5', '12', '18', '28']
                                                .map(
                                                  (e) =>
                                                      DropdownMenuItem<String>(
                                                        value: e,
                                                        child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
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
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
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
                                              'Rs. ${workItem.taxAmt.toStringAsFixed(2)}',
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
                                          color: AppColors.primary.withOpacity(
                                            0.06,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.primary
                                                .withOpacity(0.18),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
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
                                              'Rs. ${workItem.total.toStringAsFixed(2)}',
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
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      if (!isEdit) {
                                        setState(() => _items.add(workItem));
                                      } else {
                                        setState(() {});
                                      }
                                      provider.clearProducts();
                                      Navigator.pop(sheetCtx);
                                    },
                                    icon: const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                    ),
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
                                      minimumSize: const Size(
                                        double.infinity,
                                        50,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 1,
                                    ),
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
          },
        );
      },
    ).whenComplete(() {
      provider.clearProductSearch();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!isEdit && !_items.contains(workItem)) {
          workItem.dispose();
        }
      });
    });
  }

  // ── Accordion ─────────────────────────────────────────────────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              decoration: BoxDecoration(
                color: isOpen ? Colors.white : const Color(0xFFF8FAFB),
                borderRadius: isOpen
                    ? const BorderRadius.vertical(top: Radius.circular(12))
                    : BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: AppColors.textMid,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: body,
            ),
          ],
        ],
      ),
    );
  }

  // ── Tab bar ───────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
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
                setState(() => _tab = 1);
                if (_listProvider.orders.isEmpty) _listProvider.fetchOrders();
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
              onTap: () => setState(() => _tab = 0),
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

  Widget _poNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(
        left: sw * 0.035,
        right: sw * 0.035,
        bottom: sh * 0.010,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: sw * 0.030,
            vertical: sh * 0.010,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(sw * 0.022),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tag_rounded,
                size: sw * 0.035,
                color: AppColors.primaryLight,
              ),
              SizedBox(width: sw * 0.015),
              Text(
                'Purchase Order No: ',
                style: TextStyle(
                  fontSize: sw * 0.031,
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                _poLabel,
                style: TextStyle(
                  fontSize: sw * 0.033,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── ADD NEW body ──────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _accordion(
          'Tax Settings',
          0,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Bill Type'),
                    _billTypeDropdown(),
                    const SizedBox(height: 12),
                    _lbl('Tax Type'),
                    _taxTypeDropdown(),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Tax Mode'),
                    _taxModeDropdown(),
                    const SizedBox(height: 12),
                    _lbl('TCS'),
                    _tcsDropdown(),
                  ],
                ),
              ),
            ],
          ),
        ),
        _accordion(
          'Supplier Details',
          1,
          GestureDetector(
            onTap: () {
              if (_supplierDropdownOpen) {
                setState(() => _supplierDropdownOpen = false);
              }
            },
            behavior: HitTestBehavior.translucent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _lbl('Supplier Name *'),
                    const Spacer(),
                    GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LedgerPage(initialTab: 1, initialCategory: '2', showAppBar: true)),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primaryLight.withOpacity(0.4)),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.add_rounded, size: 13, color: AppColors.primaryLight),
                          SizedBox(width: 3),
                          Text('Add', style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryLight)),
                        ]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                _supplierSearchField(),
                const SizedBox(height: 12),
                _lbl('Supplier Address'),
                TextField(
                  controller: _supplierAddressCtrl,
                  maxLines: 3,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Auto-filled on supplier selection',
                    hintStyle: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 13,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: _selectedSupplier != null
                        ? const Color(0xFFF0F7FF)
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: _selectedSupplier != null
                            ? AppColors.primaryLight.withOpacity(0.40)
                            : AppColors.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.primaryLight,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
        ),
        _accordion(
          'Order Info',
          2,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Order Date'),
              _dateFld(),
              const SizedBox(height: 12),
              _lbl('Ref / Invoice No'),
              _tf(_refInvoiceCtrl, 'e.g. REF-101'),
            ],
          ),
        ),
        _accordion(
          'Order Items',
          3,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _showItemFormSheet(),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  margin: const EdgeInsets.only(bottom: 12),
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
              ..._items
                  .asMap()
                  .entries
                  .where((e) => e.value.product != null)
                  .map((e) => _itemPreviewCard(e.key)),
            ],
          ),
        ),
        _accordion(
          'Payment',
          4,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Freight'),
                    _tf(
                      _freightCtrl,
                      '0.00',
                      kb: const TextInputType.numberWithOptions(decimal: true),
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Discount'),
                    _tf(
                      _discountCtrl,
                      '0.00',
                      kb: const TextInputType.numberWithOptions(decimal: true),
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
                    _lbl('Other'),
                    _tf(
                      _otherCtrl,
                      '0.00',
                      kb: const TextInputType.numberWithOptions(decimal: true),
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Round'),
                    _prefixField(
                      prefixLabel: 'Round',
                      controller: _roundCtrl,
                      hintText: '0.00',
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
                    _lbl('Total'),
                    _prefixField(
                      prefixLabel: 'Total',
                      readOnly: true,
                      readOnlyValue: _grandTotal.toStringAsFixed(2),
                      valueColor: AppColors.primary,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Total Weight'),
                    _prefixField(
                      prefixLabel: 'Weight',
                      readOnly: true,
                      readOnlyValue: _totalWeight.toStringAsFixed(0),
                    ),
                  ],
                ),
              ),
              if (_items.any((i) => i.product != null)) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.14),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sub Total',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMid,
                            ),
                          ),
                          Text(
                            'Rs. ${_itemsSubTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Tax',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMid,
                            ),
                          ),
                          Text(
                            'Rs. ${_itemsTaxTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMid,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16, color: AppColors.border),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Grand Total',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMid,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              'Rs. ${_grandTotal.toStringAsFixed(2)}',
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 4),
        Consumer<PurchaseOrderProvider>(
          builder: (context, provider, _) {
            final isLoading = provider.savePoLoading;
            return SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : _savePurchaseOrder,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(
                  isLoading ? 'Saving...' : 'Save Order',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primaryLight.withOpacity(
                    0.6,
                  ),
                  disabledForegroundColor: Colors.white70,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            );
          },
        ),
      ],
    ),
  );

  // ── VIEW LIST body ────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return ListenableBuilder(
      listenable: _listProvider,
      builder: (context, _) {
        final isLoading = _listProvider.loading;
        final error = _listProvider.error;
        final list = _filtered;

        return SizedBox.expand(
          child: Column(
            key: const ValueKey('viewList'),
            children: [
              // ── Search + Refresh bar ─────────────────────────────────────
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
                            hintText: 'Search vendor, order no, phone...',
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
                            border: InputBorder.none,
                            isDense: true,
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: isLoading ? null : _listProvider.refresh,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryLight.withOpacity(0.30),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primaryLight,
                                ),
                              )
                            : const Icon(
                                Icons.refresh_rounded,
                                size: 20,
                                color: AppColors.primaryLight,
                              ),
                      ),
                    ),
                  ],
                ),
              ),          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.006, sw * 0.035, sh * 0.012),
            child: Row(children: [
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
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listFromDate = picked);
                      _listProvider.fetchOrders();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primaryLight),
                        const SizedBox(width: 6),
                        Text(
                          "From: ${_listFromDate.day.toString().padLeft(2,'0')}/${_listFromDate.month.toString().padLeft(2,'0')}/${_listFromDate.year}",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryLight),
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
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listToDate = picked);
                      _listProvider.fetchOrders();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primaryLight),
                        const SizedBox(width: 6),
                        Text(
                          "To: ${_listToDate.day.toString().padLeft(2,'0')}/${_listToDate.month.toString().padLeft(2,'0')}/${_listToDate.year}",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryLight),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
              Container(
                color: Colors.white,
                padding: EdgeInsets.fromLTRB(
                  sw * 0.040,
                  0,
                  sw * 0.040,
                  sh * 0.010,
                ),
                child: Row(
                  children: [
                    Text(
                      '${list.length} order${list.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: sw * 0.030,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.border),

              // ── Content ──────────────────────────────────────────────────
              Expanded(
                child: isLoading && _listProvider.orders.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryLight,
                        ),
                      )
                    : error != null && _listProvider.orders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              size: 48,
                              color: AppColors.textLight,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              error,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textMid,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _listProvider.refresh,
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLight,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : list.isEmpty
                    ? Center(
                        child: Text(
                          'No orders found',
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
                        separatorBuilder: (_, _) =>
                            SizedBox(height: sh * 0.012),
                        itemBuilder: (_, i) => _PurchaseOrderCard(
                          record: list[i],
                          onTap: () => _openDetail(list[i]),
                          onViewDetails: () => _openDetail(list[i]),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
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
            if (_tab == 0) _poNumberRow(),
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
//  PURCHASE ORDER CARD
// =============================================================================
class _PurchaseOrderCard extends StatelessWidget {
  final PurchaseOrderRecord record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;

  const _PurchaseOrderCard({
    required this.record,
    required this.onTap,
    required this.onViewDetails,
  });

  Color get _barColor {
    const colors = [
      Color(0xFF185FA5),
      Color(0xFF3B6D11),
      Color(0xFF534AB7),
      Color(0xFFA0522D),
    ];
    final idx = (int.tryParse(record.id) ?? 0) - 1;
    return colors[idx % colors.length];
  }

  String _fmtAmt(double amt) {
    final intPart = amt.toStringAsFixed(0);
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) {
        result = ',$result';
      }
      result = intPart[i] + result;
      count++;
    }
    return 'Rs. $result';
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final accent = _barColor;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(sw * 0.030),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(sw * 0.030),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(sw * 0.030),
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
                Container(
                  width: sw * 0.012,
                  color: accent,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: sw * 0.030),
                    child: Row(
                      children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.vendorName,
                        style: TextStyle(
                          fontSize: sw * 0.034,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: sh * 0.005),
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
                              color: AppColors.primary.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(sw * 0.012),
                              border: Border.all(
                                color: AppColors.primary.withOpacity(0.18),
                              ),
                            ),
                            child: Text(
                              record.orderNo,
                              style: TextStyle(
                                fontSize: sw * 0.028,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryLight,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          if (record.phone.isNotEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.012,
                                vertical: sw * 0.007,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.cyan.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(sw * 0.012),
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
                      Wrap(
                        spacing: sw * 0.012,
                        children: [
                          if ((record.refr ?? '').isNotEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.012,
                                vertical: sw * 0.005,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.04),
                                borderRadius: BorderRadius.circular(sw * 0.012),
                              ),
                              child: Text(
                                'Ref: ${record.refr}',
                                style: TextStyle(
                                  fontSize: sw * 0.025,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMid,
                                ),
                              ),
                            ),
                          if (record.formattedDate.isNotEmpty && record.formattedDate != '—')
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.012,
                                vertical: sw * 0.005,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.green.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(sw * 0.012),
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
                                    record.formattedDate,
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
              // Right side — total + items count badge + view details chevron
              Padding(
                padding: EdgeInsets.only(right: sw * 0.030),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _fmtAmt(record.total),
                      style: TextStyle(
                        fontSize: sw * 0.036,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: sh * 0.004),
                    if (record.items.isNotEmpty)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.012,
                          vertical: sw * 0.007,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.stockBg,
                          borderRadius: BorderRadius.circular(sw * 0.012),
                        ),
                        child: Text(
                          '${record.items.length} item${record.items.length == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: sw * 0.026,
                            fontWeight: FontWeight.w700,
                            color: AppColors.stockGreen,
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
//  PURCHASE ORDER DETAIL SHEET — All fields shown
// =============================================================================
class _PurchaseOrderDetailSheet extends StatelessWidget {
  final PurchaseOrderRecord record;
  const _PurchaseOrderDetailSheet({required this.record});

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

  Widget _infoRow(String label, String? value, {bool accent = false}) {
    final v = (value == null || value.isEmpty || value == 'null') ? '—' : value;
    if (v == '—') return const SizedBox.shrink();
    return Padding(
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
              v,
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
  }

  // Only render row if value is non-null and non-empty
  Widget _optionalRow(String label, String? value, {bool accent = false}) {
    final v = value?.trim();
    if (v == null || v.isEmpty || v == 'null' || v == '0' || v == '0.00') {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        _infoRow(label, v, accent: accent),
      ],
    );
  }

  Widget _infoBox(List<Widget> rows) {
    final visible = rows.where((w) => w is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0 && rows[i] is! SizedBox)
              const Divider(height: 1, thickness: 1, color: AppColors.border),
            rows[i],
          ],
        ],
      ),
    );
  }

  String _fmtAmt(String? rawAmt) {
    final v = double.tryParse(rawAmt ?? '') ?? 0;
    final parts = v.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) {
        result = ',$result';
      }
      result = intPart[i] + result;
      count++;
    }
    return 'Rs. $result.${parts[1]}';
  }

  Color get _refBgColor {
    const colors = [
      Color(0xFF185FA5),
      Color(0xFF3B6D11),
      Color(0xFF534AB7),
      Color(0xFFA0522D),
    ];
    final idx = (int.tryParse(record.id) ?? 0) - 1;
    return colors[idx % colors.length].withOpacity(0.28);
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

  @override
  @override
  Widget build(BuildContext context) {
    return Consumer<PoListProvider>(
      builder: (context, provider, _) {
        final idx = provider.orders.indexWhere((r) => r.id == record.id);
        if (idx == -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pop();
          });
          return const SizedBox.shrink();
        }
        final currentRecord = provider.orders[idx];
        final hasItems   = currentRecord.items.isNotEmpty;
        final hasRef     = (currentRecord.refr ?? '').isNotEmpty;
        final hasAddress = (currentRecord.address ?? '').isNotEmpty;

        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          maxChildSize: 0.97,
          minChildSize: 0.50,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // ── Header ────────────────────────────────────────────────────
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
                                '#${currentRecord.id}',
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
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    currentRecord.vendorName,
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
                                    currentRecord.orderNo,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.white.withOpacity(0.75),
                                    ),
                                  ),
                                  if ((currentRecord.address ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      currentRecord.address!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Colors.white.withOpacity(0.65),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _fmtAmt(currentRecord.totalaftertax),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if ((currentRecord.refr ?? '').isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _refBgColor,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      currentRecord.refr!,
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

                // ── Scrollable content ─────────────────────────────────────────
                Expanded(
                  child: ListView(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                    children: [
                      // ── VENDOR / SUPPLIER DETAILS ──────────────────────────
                      _sectionLabel('VENDOR DETAILS'),
                      _infoBox([
                        _infoRow('Vendor ID', currentRecord.id, accent: true),
                        if ((currentRecord.name).isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Vendor Name', currentRecord.name),
                        ],
                        if ((currentRecord.mobile ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Phone Number', currentRecord.mobile, accent: true),
                        ],
                        if ((currentRecord.address ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Address', currentRecord.address),
                        ],
                        if ((currentRecord.supId ?? '0') != '0' &&
                            (currentRecord.supId ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Supplier ID', currentRecord.supId, accent: true),
                        ],
                        if ((currentRecord.uid ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('User ID', currentRecord.uid),
                        ],
                      ]),

                      // ── ORDER INFO ─────────────────────────────────────────
                      _sectionLabel('ORDER INFO'),
                      _infoBox([
                        _infoRow('Order No', currentRecord.orderNo, accent: true),
                        if ((currentRecord.date ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Date', currentRecord.formattedDate),
                        ],
                        if ((currentRecord.refr ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Reference', currentRecord.refr),
                        ],
                        if ((currentRecord.sType ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow(
                            'Sale Type',
                            currentRecord.sType == '1'
                                ? 'Bill of Supply'
                                : currentRecord.sType == '2'
                                ? 'Tax Invoice'
                                : currentRecord.sType!,
                          ),
                        ],
                        // if ((currentRecord.sdtype ?? '').isNotEmpty) ...[
                        //   const Divider(
                        //     height: 1,
                        //     thickness: 1,
                        //     color: AppColors.border,
                        //   ),
                        //   // _infoRow('SD Type', currentRecord.sdtype),
                        // ],
                        // if ((currentRecord.stockLoc ?? '').isNotEmpty) ...[
                        //   const Divider(
                        //     height: 1,
                        //     thickness: 1,
                        //     color: AppColors.border,
                        //   ),
                        //   // _infoRow('Stock Location', currentRecord.stockLoc),
                        // ],
                        if ((currentRecord.dtime ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Created At', currentRecord.dtime),
                        ],
                      ]),

                      // ── TAX INFO ───────────────────────────────────────────
                      _sectionLabel('TAX INFO'),
                      _infoBox([
                        // _infoRow('Tax Mode ID', currentRecord.mtax, accent: true),
                        // if ((currentRecord.mtaxType ?? '').isNotEmpty) ...[
                        //   const Divider(
                        //     height: 1,
                        //     thickness: 1,
                        //     color: AppColors.border,
                        //   ),
                        //   _infoRow('Tax Type ID', currentRecord.mtaxType, accent: true),
                        // ],
                        if ((currentRecord.taxtotal ?? '').isNotEmpty) ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Tax Total', 'Rs. ${currentRecord.taxtotal}'),
                        ],
                        if ((currentRecord.discount ?? '').isNotEmpty &&
                            currentRecord.discount != '0') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Discount', '${currentRecord.discount}'),
                        ],
                        if ((currentRecord.freight ?? '').isNotEmpty &&
                            currentRecord.freight != '0') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Freight', 'Rs. ${currentRecord.freight}'),
                        ],
                        if ((currentRecord.other ?? '').isNotEmpty &&
                            currentRecord.other != '0') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Other Charges', 'Rs. ${currentRecord.other}'),
                        ],
                        if ((currentRecord.round ?? '').isNotEmpty &&
                            currentRecord.round != '0') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Round Off', 'Rs. ${currentRecord.round}'),
                        ],
                      ]),

                      // ── PAYMENT DETAILS ─────────────────────────────────────
                      _sectionLabel('PAYMENT DETAILS'),
                      _infoBox([
                        _infoRow(
                          'Freight',
                          (currentRecord.freight ?? '').isNotEmpty &&
                                  currentRecord.freight != '0' &&
                                  currentRecord.freight != '0.00'
                              ? 'Rs. ${currentRecord.freight}'
                              : null,
                        ),
                        if ((currentRecord.discount ?? '').isNotEmpty &&
                            currentRecord.discount != '0' &&
                            currentRecord.discount != '0.00') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Discount', 'Rs. ${currentRecord.discount}'),
                        ],
                        if ((currentRecord.other ?? '').isNotEmpty &&
                            currentRecord.other != '0' &&
                            currentRecord.other != '0.00') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Other Charges', 'Rs. ${currentRecord.other}'),
                        ],
                        if ((currentRecord.round ?? '').isNotEmpty &&
                            currentRecord.round != '0' &&
                            currentRecord.round != '0.00') ...[
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.border,
                          ),
                          _infoRow('Round Off', 'Rs. ${currentRecord.round}'),
                        ],
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                        _infoRow(
                          'Total Weight',
                          currentRecord.items
                              .fold(
                                0.0,
                                (s, i) => s + (double.tryParse(i.qty ?? '') ?? 0.0),
                              )
                              .toStringAsFixed(0),
                        ),
                      ]),

                      // ── AMOUNT SUMMARY ─────────────────────────────────────
                      _sectionLabel('AMOUNT SUMMARY'),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            if ((currentRecord.taxtotal ?? '').isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Tax Total',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textMid,
                                      ),
                                    ),
                                    Text(
                                      'Rs. ${currentRecord.taxtotal}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.border,
                              ),
                            ],
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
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
                                  Text(
                                    _fmtAmt(currentRecord.totalaftertax),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── ORDER ITEMS ────────────────────────────────────────
                      if (currentRecord.items.isNotEmpty) ...[
                        _sectionLabel('ORDER ITEMS (${currentRecord.items.length})'),
                        ...currentRecord.items.asMap().entries.map(
                          (e) => _ItemDetailCard(
                            item: e.value,
                            index: e.key,
                            mtaxType: currentRecord.mtaxType,
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      // ── Action buttons ─────────────────────────────────────
                      Row(
                        children: [
                          _actionButton(
                            context: context,
                            icon: Icons.download_rounded,
                            label: 'Download',
                            color: AppColors.primaryLight,
                            bgColor: const Color(0xFFE3F2FD),
                            onTap: () => _downloadAndOpenOrder(context, currentRecord),
                          ),
                          const SizedBox(width: 12),
                          _actionButton(
                            context: context,
                            icon: Icons.share_rounded,
                            label: 'Share',
                            color: Colors.white,
                            bgColor: AppColors.primaryLight,
                            onTap: () => _shareOrder(context, currentRecord),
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
      },
    );
  }

  void _shareOrder(BuildContext context, PurchaseOrderRecord record) {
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
      'Purchase Order No: ${record.orderNo}\nView details here: ${record.printUrl}',
      subject: 'Purchase Order ${record.orderNo}',
    );
  }

  void _downloadAndOpenOrder(BuildContext context, PurchaseOrderRecord record) {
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
        builder: (context) => PDFViewerScreen(
          url: record.printUrl,
          title: record.orderNo,
        ),
      ),
    );
  }
}

// =============================================================================
//  ITEM DETAIL CARD — shows ALL fields from PoApiItem
// =============================================================================
class _ItemDetailCard extends StatelessWidget {
  final PoApiItem item;
  final int index;
  final String? mtaxType;

  const _ItemDetailCard({
    required this.item,
    required this.index,
    this.mtaxType,
  });

  void _showDeleteDialog(BuildContext context, String recordId, int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Item', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: const Text('Are you sure you want to delete this item? Totals will be updated.', style: TextStyle(color: AppColors.textMid)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.textMid))),
          ElevatedButton(
            onPressed: () {
              context.read<PoListProvider>().deletePurchaseOrderSubItem(recordId, itemIndex);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, String recordId, int itemIndex, PoApiItem item) {
    final priceCtrl = TextEditingController(text: double.tryParse(item.price ?? '0')?.toStringAsFixed(2) ?? '0.00');
    final discCtrl  = TextEditingController(text: double.tryParse(item.disc ?? item.dis ?? '0')?.toStringAsFixed(2) ?? '0.00');
    final taxCtrl   = TextEditingController(text: double.tryParse(item.taxPer ?? '0')?.toStringAsFixed(0) ?? '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Edit Item', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Product Name', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                child: Text(item.pname ?? 'Item', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 12),
              const Text('Price (Rs.)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              const SizedBox(height: 4),
              TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8))),
              const SizedBox(height: 12),
              const Text('Discount (Rs.)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              const SizedBox(height: 4),
              TextField(controller: discCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8))),
              const SizedBox(height: 12),
              const Text('Tax (%)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              const SizedBox(height: 4),
              TextField(controller: taxCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.textMid))),
          ElevatedButton(
            onPressed: () {
              final price  = double.tryParse(priceCtrl.text) ?? 0.0;
              final disc   = double.tryParse(discCtrl.text) ?? 0.0;
              final taxPer = double.tryParse(taxCtrl.text) ?? 0.0;
              context.read<PoListProvider>().editPurchaseOrderSubItem(recordId, itemIndex, price, disc, taxPer);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryLight, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String? value, {bool accent = false}) {
    final v = (value == null || value.isEmpty || value == 'null')
        ? null
        : value;
    if (v == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMid),
            ),
          ),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: accent ? AppColors.primaryLight : AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Item header ──────────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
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
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (item.pname?.isNotEmpty == true)
                        ? item.pname!
                        : 'Product #${item.pid ?? item.id}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if ((item.taxPer ?? '0') != '0' && item.taxPer != null)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'GST ${item.taxPer}%',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showEditDialog(context, item.mid, index, item),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showDeleteDialog(context, item.mid, index),
                ),
              ],
            ),
          ),

          // ── Price / Qty / Total quick row ────────────────────────────────
          IntrinsicHeight(
            child: Row(
              children: [
                _quickCell(
                  'Price',
                  item.price != null ? 'Rs. ${item.price}' : '—',
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                _quickCell('Qty', item.qty ?? '—'),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                _quickCell(
                  'Total',
                  (item.totalaftertax != null && item.totalaftertax != 'null' && item.totalaftertax!.isNotEmpty)
                      ? 'Rs. ${item.totalaftertax}'
                      : (item.total != null ? 'Rs. ${item.total}' : '—'),
                  bold: true,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),

          // ── Detail rows ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.pid != null) ...[
                  _row('Product ID', item.pid, accent: true),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.pcat != null) ...[
                  _row('Category', item.pcat),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if ((item.hsn ?? '').isNotEmpty) ...[
                  _row('HSN Code', item.hsn),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.fprice != null) ...[
                  _row('Final Price', 'Rs. ${item.fprice}'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.taxable != null) ...[
                  _row('Taxable Amt', 'Rs. ${item.taxable}'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                ...() {
                  final cgstD = double.tryParse(item.cgst ?? '0') ?? 0.0;
                  final sgstD = double.tryParse(item.sgst ?? '0') ?? 0.0;
                  final igstD = double.tryParse(item.igst ?? '0') ?? 0.0;
                  final taxAmtD = double.tryParse(item.tax ?? '0') ?? 0.0;
                  double cg = cgstD, sg = sgstD, ig = igstD;
                  if (cg == 0 && sg == 0 && ig == 0 && taxAmtD > 0) {
                    if (mtaxType == '1') {
                      cg = taxAmtD / 2;
                      sg = taxAmtD / 2;
                    } else if (mtaxType == '2') {
                      ig = taxAmtD;
                    }
                  }
                  return [
                    if (cg > 0) ...[
                      _row('CGST', 'Rs. ${cg.toStringAsFixed(2)}'),
                      const Divider(height: 1, color: AppColors.border),
                    ],
                    if (sg > 0) ...[
                      _row('SGST', 'Rs. ${sg.toStringAsFixed(2)}'),
                      const Divider(height: 1, color: AppColors.border),
                    ],
                    if (ig > 0) ...[
                      _row('IGST', 'Rs. ${ig.toStringAsFixed(2)}'),
                      const Divider(height: 1, color: AppColors.border),
                    ],
                  ];
                }(),
                if (item.tax != null) ...[
                  _row('Tax Amount', 'Rs. ${item.tax}'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.dis != null && item.dis != '0') ...[
                  _row('Discount %', '${item.dis}%'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.disc != null && item.disc != '0') ...[
                  _row('Discount Amt', 'Rs. ${item.disc}'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if ((item.discount ?? '0') != '0' && item.discount != null) ...[
                  _row('Overall Disc', '${item.discount}'),
                  const Divider(height: 1, color: AppColors.border),
                ],
                if (item.dtime != null) _row('Created At', item.dtime),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickCell(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMid),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    ),
  );
}
