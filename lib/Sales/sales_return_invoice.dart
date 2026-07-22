import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'pdf_viewer_screen.dart';
import '../Provider/sales_return_invoice_provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';
import 'sales_invoice.dart' show SaleType;
// ── Colors ────────────────────────────────────────────────────────────────────
class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const white = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
  static const yellow = Color(0xFFFFC107);
  static const stockGreen = Color(0xFF1B5E20);
  static const stockBg = Color(0xFFE8F5E9);
}

// ── Return Item Model ─────────────────────────────────────────────────────────
class ReturnItem {
  SalesReturnProductModel? product;
  final snCtrl = TextEditingController();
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
  double get subtotal => price * qty;
  bool get isDiscPercent {
    final t = discType.trim().toLowerCase();
    if (t == '2' || t == '₹' || t == 'rs' || t == 'inr' || t.contains('rupee') || t.contains('amt') || t.contains('amount') || t.contains('flat') || t.contains('fixed')) {
      return false;
    }
    return t == '%' || t == '1' || t.contains('%') || t.contains('percent') || t.contains('per') || t.contains('p');
  }

  double get discAmt => isDiscPercent ? subtotal * disc / 100 : disc;

  double get taxableSubTotal {
    if (isIncludeTax) {
      return (subtotal - discAmt) / (1 + taxPct / 100);
    } else {
      return subtotal - discAmt;
    }
  }

  double get taxAmt {
    if (isIncludeTax) {
      return (subtotal - discAmt) * taxPct / (100 + taxPct);
    } else {
      return (subtotal - discAmt) * taxPct / 100;
    }
  }

  double get total {
    if (isIncludeTax) {
      return subtotal - discAmt;
    } else {
      return (subtotal - discAmt) * (1 + taxPct / 100);
    }
  }

  void dispose() {
    snCtrl.dispose();
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

// ── Saved Return Item (immutable snapshot) ────────────────────────────────────
class SavedReturnItem {
  final String productName;
  final String productId;
  final String snImei;
  double price;
  double qty;
  double discAmt;
  String tax;
  double taxAmt;
  double total;

  SavedReturnItem({
    required this.productName,
    required this.productId,
    required this.snImei,
    required this.price,
    required this.qty,
    required this.discAmt,
    required this.tax,
    required this.taxAmt,
    required this.total,
  });

  factory SavedReturnItem.fromReturnItem(ReturnItem i) => SavedReturnItem(
    productName: i.product!.name,
    productId: i.product!.id,
    snImei: i.snCtrl.text,
    price: i.price,
    qty: i.qty,
    discAmt: i.discAmt,
    tax: i.tax,
    taxAmt: i.taxAmt,
    total: i.total,
  );

  /// Build from a flat item row returned by type 70 JOIN query
  factory SavedReturnItem.fromApiRow(Map<String, dynamic> row) =>
      SavedReturnItem(
        productName: row['pname']?.toString() ?? '',
        productId: row['pid']?.toString() ?? '',
        snImei: row['batch']?.toString() ?? '',
        price: double.tryParse(row['price']?.toString() ?? '0') ?? 0.0,
        qty: double.tryParse(row['qty']?.toString() ?? '0') ?? 0.0,
        discAmt:
            double.tryParse((row['disc'] ?? row['dis'])?.toString() ?? '0') ??
            0.0,
        tax: row['tax_per']?.toString() ?? '0',
        taxAmt: double.tryParse(row['tax']?.toString() ?? '0') ?? 0.0,
        total:
            double.tryParse(
              (row['total'] ?? row['totalaftertax'])?.toString() ?? '0',
            ) ??
            0.0,
      );
}

// ── Sales Return Record ───────────────────────────────────────────────────────
class SalesReturnRecord {
  final int id;
  final String invoiceNo;
  final String customerName;
  final String phone;
  final String date;
  final String type;
  double total;
  final String address;
  final String taxType;
  final String taxMode;
  final String referenceNo;
  final List<SavedReturnItem> _items;
  List<SavedReturnItem> get items => _items;
  double globalDiscount;
  double totalDiscount; // items discount + global discount
  double totalTax;
  double round;
  final String printUrl;

  SalesReturnRecord({
    required this.id,
    required this.invoiceNo,
    required this.customerName,
    required this.phone,
    required this.date,
    required this.type,
    required this.total,
    this.address = '',
    this.taxType = 'CGST/SGST',
    this.taxMode = 'Include Tax',
    this.referenceNo = '',
    List<SavedReturnItem>? items,
    this.globalDiscount = 0,
    this.totalDiscount = 0,
    this.totalTax = 0,
    this.round = 0,
    this.printUrl = '',
  }) : _items = items != null ? List<SavedReturnItem>.from(items) : [];

  // ── Build from grouped API response (type 70) ─────────────────────────────
  // Provider._groupRowsById() already merged flat JOIN rows into:
  //   { ...parentFields..., 'items': [ {...itemFields...}, ... ] }
  factory SalesReturnRecord.fromApi(Map<String, dynamic> json) {
    // s_type raw ID
    String sType = json['s_type']?.toString() ?? '1';

    // Format date from yyyy-MM-dd → dd/MM/yyyy
    String dateStr = '';
    final rawDate = json['date']?.toString() ?? '';
    if (rawDate.isNotEmpty && rawDate.contains('-')) {
      final parts = rawDate.split('-');
      if (parts.length == 3) {
        dateStr = '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    }

    // tax type: mtax_type "1"=CGST/SGST, "2"=IGST, "3"=None
    String taxTypeName;
    switch (json['mtax_type']?.toString()) {
      case '2':
        taxTypeName = 'IGST';
        break;
      case '3':
        taxTypeName = 'None';
        break;
      default:
        taxTypeName = 'CGST/SGST';
    }

    // tax mode: mtax "1"=Include Tax, "2"=Exclude Tax
    String taxModeName;
    switch (json['mtax']?.toString()) {
      case '2':
        taxModeName = 'Exclude Tax';
        break;
      default:
        taxModeName = 'Include Tax';
    }

    final globalDiscount =
        double.tryParse((json['discount'] ?? json['disc'] ?? json['dis'])?.toString() ?? '0') ??
        0.0;
    final roundAmount = double.tryParse(json['round']?.toString() ?? '0') ?? 0.0;

    final id = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
    final invoiceNo = (() {
      final invNo = json['invoice_no']?.toString() ?? '';
      if (invNo.isNotEmpty) return invNo;
      final sno = json['sno']?.toString() ?? '';
      if (sno.isNotEmpty) return 'R-${sno.padLeft(4, '0')}';
      return 'R-${id.toString().padLeft(4, '0')}';
    })();

    // ── Parse items from the 'items' key ────────────────────────────────────
    final List<SavedReturnItem> items = [];

    final rawItems = json['items'];
    if (rawItems is List && rawItems.isNotEmpty) {
      for (final row in rawItems) {
        if (row is Map) {
          final normalizedRow = Map<String, dynamic>.from(
            row.map((k, v) => MapEntry(k.toString().toLowerCase(), v)),
          );
          final pid = normalizedRow['pid']?.toString() ?? '';
          final pname = normalizedRow['pname']?.toString() ?? '';
          if (pid.isNotEmpty && pname.isNotEmpty) {
            items.add(SavedReturnItem.fromApiRow(normalizedRow));
          }
        }
      }
    } else {
      // Fallback: no subtable items — try single flat row fields
      final normalizedJson = json.map((k, v) => MapEntry(k.toString().toLowerCase(), v));
      final pname = normalizedJson['pname']?.toString() ?? '';
      final pid = normalizedJson['pid']?.toString() ?? '';
      if (pname.isNotEmpty && pid.isNotEmpty) {
        items.add(SavedReturnItem.fromApiRow(normalizedJson));
      }
    }

    double itemsTotal = 0.0;
    double calculatedTotalTax = 0.0;

    for (var i in items) {
      final subtotal = i.price * i.qty;
      final discAmt = i.discAmt;
      final taxPct = double.tryParse(i.tax) ?? 0.0;

      if (taxModeName == 'Include Tax') {
        itemsTotal += (subtotal - discAmt);
        final base = (subtotal - discAmt) / (1 + taxPct / 100);
        calculatedTotalTax += ((subtotal - discAmt) - base);
      } else {
        itemsTotal += (subtotal - discAmt) * (1 + taxPct / 100);
        calculatedTotalTax += (subtotal - discAmt) * taxPct / 100;
      }
    }

    final totalDiscount = items.fold(0.0, (s, i) => s + i.discAmt) + globalDiscount;

    return SalesReturnRecord(
      id: id,
      invoiceNo: invoiceNo,
      customerName: json['name']?.toString().trim() ?? '',
      phone: json['mobile']?.toString() ?? '',
      date: dateStr,
      type: sType,
      total: double.tryParse(json['totalaftertax']?.toString() ?? '') ?? (itemsTotal - globalDiscount + roundAmount),
      address: json['address']?.toString().trim() ?? '',
      taxType: taxTypeName,
      taxMode: taxModeName,
      referenceNo: json['refr']?.toString() ?? '',
      items: items,
      globalDiscount: globalDiscount,
      totalDiscount: totalDiscount,
      totalTax: calculatedTotalTax,
      round: roundAmount,
      printUrl: json['print_url']?.toString() ?? '',
    );
  }

  /// Build a local record immediately after save (before API refresh)
  factory SalesReturnRecord.fromLocal({
    required int id,
    required String customerName,
    required String phone,
    required String address,
    required DateTime date,
    required String referenceNo,
    required String saleType,
    required String taxType,
    required String taxMode,
    required double discount,
    required double round,
    required List<SavedReturnItem> items,
  }) {
    final invoiceNo = 'SR-${id.toString().padLeft(4, '0')}';
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final itemsTotal = items.fold(0.0, (s, i) => s + i.total);
    final total = itemsTotal - discount + round;
    final totalDiscount = items.fold(0.0, (s, i) => s + i.discAmt) + discount;
    final totalTax = items.fold(0.0, (s, i) => s + i.taxAmt);

    return SalesReturnRecord(
      id: id,
      invoiceNo: invoiceNo,
      customerName: customerName,
      phone: phone,
      date: dateStr,
      type: saleType,
      total: total,
      address: address,
      taxType: taxType,
      taxMode: taxMode,
      referenceNo: referenceNo,
      items: items,
      globalDiscount: discount,
      totalDiscount: totalDiscount,
      totalTax: totalTax,
      round: round,
      printUrl: '',
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
String fmtAmt(double amt) {
  final parts = amt.toStringAsFixed(2).split('.');
  final intPart = parts[0];
  String result = '';
  int count = 0;
  for (int i = intPart.length - 1; i >= 0; i--) {
    if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
    result = intPart[i] + result;
    count++;
  }
  return '$result.${parts[1]}';
}

// ── Previous Price lookup ─────────────────────────────────────────────────────
const kPreviousPrices = <String, double>{
  'C001_P001': 50000,
  'C001_P002': 46000,
  'C001_P003': 37000,
  'C001_P004': 41000,
  'C001_P005': 112000,
  'C001_P008': 25000,
  'C001_P010': 8500,
  'C002_P001': 51000,
  'C002_P002': 47000,
  'C002_P003': 36000,
  'C002_P004': 42000,
  'C002_P005': 113000,
  'C002_P011': 17500,
  'C002_P013': 3200,
  'C003_P001': 49500,
  'C003_P002': 45000,
  'C003_P003': 37500,
  'C003_P004': 40000,
  'C003_P005': 112000,
  'C003_P006': 70000,
  'C004_P001': 50500,
  'C004_P002': 46000,
  'C004_P003': 36500,
  'C004_P004': 41500,
  'C004_P005': 111000,
  'C004_P014': 2600,
  'C005_P001': 51500,
  'C005_P002': 47500,
  'C005_P003': 38000,
  'C005_P004': 43000,
  'C005_P005': 114000,
  'C005_P007': 43000,
  'C005_P012': 30000,
  'C005_P015': 1500,
};

// ══════════════════════════════════════════════════════════════════════════════
//  SALES RETURN INVOICE PAGE
// ══════════════════════════════════════════════════════════════════════════════
class SalesReturnInvoicePage extends StatefulWidget {
  const SalesReturnInvoicePage({super.key});
  @override
  State<SalesReturnInvoicePage> createState() => _SalesReturnInvoicePageState();
}

class _SalesReturnInvoicePageState extends State<SalesReturnInvoicePage> {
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

  bool _disposed = false;

  int _tab = 1;
  final List<bool> _expanded = [false, true, false, false, false];

  int _srNumber = 60;
  String get _srLabel => 'SR-${_srNumber.toString().padLeft(4, '0')}';

  String _type = '1';
  String _taxType = 'CGST/SGST';
  String _taxMode = 'Include Tax';

  // ── Sale Type API (type: 48) ───────────────────────────────────────────────
  static const int _apiSaleTypeType = 48;
  List<SaleType> _saleTypes    = [];
  bool           _loadingTypes = false;

  Future<void> _fetchSaleTypes() async {
    if (_loadingTypes) return;
    setState(() => _loadingTypes = true);

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'type': _apiSaleTypeType.toString(),
        'device_id': deviceId.toString(),
        'lt': lt.toString(),
        'ln': ln.toString(),
      };

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final types = data.map((e) => SaleType.fromJson(e as Map<String, dynamic>)).toList();
          if (mounted) {
            setState(() {
              _saleTypes = types;
              if (_saleTypes.isNotEmpty && !types.map((e)=>e.id).contains(_type)) {
                _type = _saleTypes.first.id;
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint('SALE TYPES ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingTypes = false);
    }
  }

  // ── Customer search ───────────────────────────────────────────────────────
  SalesReturnCustomerModel? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _customerFieldKey = GlobalKey();
  OverlayEntry? _customerOverlay;

  final _custPhone = TextEditingController();
  final _custAddress = TextEditingController();

  DateTime _date = DateTime.now();
  final _refCtrl = TextEditingController();
  final _discount = TextEditingController(text: '0');
  final _round = TextEditingController(text: '0');

  final List<ReturnItem> _items = [];

  bool get _isIncludeTax {
    final mode = _taxMode.toLowerCase();
    if (mode.isEmpty) return true;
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

  final _searchCtrl = TextEditingController();
  String _query = '';

  // ── View List state ───────────────────────────────────────────────────────
  final List<SalesReturnRecord> _apiRecords = [];
  bool _listLoading = false;
  String? _listError;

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

  @override
  void initState() {
    super.initState();
    _fetchDiscountOptions();
    _discount.addListener(() => setState(() {}));
    _round.addListener(() => setState(() {}));
    _customerFocusNode.addListener(() {
      if (!_customerFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (!mounted || _disposed) return;
          _removeCustomerOverlay();
          if (_selectedCustomer != null &&
              _customerSearchCtrl.text != _selectedCustomer!.name) {
            _customerSearchCtrl.text = _selectedCustomer!.name;
          }
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _disposed) return;
      _fetchSaleTypes();
      final provider = context.read<SalesReturnInvoiceProvider>();

      if (provider.taxTypes.isEmpty && !provider.taxTypesLoading) {
        provider.fetchTaxTypes().then((_) {
          if (!mounted || _disposed) return;
          final names = provider.taxTypeNames;
          if (names.isNotEmpty && !names.contains(_taxType)) {
            setState(() => _taxType = names.first);
          }
        });
      } else {
        final names = provider.taxTypeNames;
        if (names.isNotEmpty && !names.contains(_taxType)) {
          setState(() => _taxType = names.first);
        }
      }

      if (provider.taxModes.isEmpty && !provider.taxModesLoading) {
        provider.fetchTaxModes().then((_) {
          if (!mounted || _disposed) return;
          final modes = provider.taxModeNames;
          if (modes.isNotEmpty && !modes.contains(_taxMode)) {
            _updateTaxMode(modes.first);
          }
        });
      } else {
        final modes = provider.taxModeNames;
        if (modes.isNotEmpty && !modes.contains(_taxMode)) {
          _updateTaxMode(modes.first);
        }
      }

      _fetchReturnList();
    });
  }

  // ── Fetch Return List ─────────────────────────────────────────────────────
  Future<void> _fetchReturnList() async {
    if (_listLoading) return;
    setState(() {
      _listLoading = true;
      _listError = null;
    });
    try {
      final provider = context.read<SalesReturnInvoiceProvider>();
      final records = await provider.fetchSalesReturnList();
      if (!mounted || _disposed) return;
      setState(() {
        _apiRecords
          ..clear()
          ..addAll(records.map((e) => SalesReturnRecord.fromApi(e)));
        _listLoading = false;
      });
    } catch (e) {
      if (!mounted || _disposed) return;
      setState(() {
        _listError = 'Failed to load records: $e';
        _listLoading = false;
      });
    }
  }

  @override
  void deactivate() {
    _removeCustomerOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    _disposed = true;
    _removeCustomerOverlay();
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _custPhone.dispose();
    _custAddress.dispose();
    _refCtrl.dispose();
    _discount.dispose();
    _round.dispose();
    _searchCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ── Customer Overlay ──────────────────────────────────────────────────────
  void _removeCustomerOverlay() {
    if (_customerOverlay != null) {
      final entry = _customerOverlay;
      _customerOverlay = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (entry != null && entry.mounted) {
          entry.remove();
          entry.dispose();
        }
      });
    }
  }

  void _showCustomerOverlay(String query) {
    _removeCustomerOverlay();
    if (query.trim().isEmpty) return;

    context.read<SalesReturnInvoiceProvider>().searchCustomers(query);

    _customerOverlay = OverlayEntry(
      builder: (ctx) {
        final rb =
            _customerFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (rb == null) return const SizedBox.shrink();
        final sz = rb.size;
        final off = rb.localToGlobal(Offset.zero);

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
              left: off.dx,
              top: off.dy + sz.height + 4,
              width: sz.width,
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
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ListenableBuilder(
                        listenable: ctx.read<SalesReturnInvoiceProvider>(),
                        builder: (_, _) {
                          final p = ctx.read<SalesReturnInvoiceProvider>();
                          final results = p.customerResults;
                          final loading = p.customerSearchLoading;

                          if (loading) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (results.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Text(
                                'No customers found',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMid,
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: results.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: AppColors.border,
                            ),
                            itemBuilder: (_, i) {
                              final c = results[i];
                              final isSel = _selectedCustomer?.id == c.id;
                              return InkWell(
                                onTap: () {
                                  _onCustomerSelected(c);
                                  _customerSearchCtrl.text = c.name;
                                  _removeCustomerOverlay();
                                  _customerFocusNode.unfocus();
                                },
                                child: Container(
                                  color: isSel
                                      ? AppColors.primaryLight.withOpacity(0.15)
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
                                          fontWeight: isSel
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSel
                                              ? AppColors.primaryLight
                                              : AppColors.textDark,
                                        ),
                                      ),
                                      if (c.mobile.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          c.mobile,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMid,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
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

  void _onCustomerSelected(SalesReturnCustomerModel c) {
    _selectedCustomer = c;
    _custPhone.text = c.mobile;
    _custAddress.text = c.address;
    setState(() {});
  }

  // ── Product Helpers ───────────────────────────────────────────────────────
  void _onProductSelected(ReturnItem item, SalesReturnProductModel product) {
    item.product = product;
    _applyPreviousPrice(item);
    item.qtyCtrl.text = '1';
    item.tax = product.tax.toStringAsFixed(0);
    setState(() {});
  }

  void _applyPreviousPrice(ReturnItem item) {
    if (item.product == null) return;
    final prev = _getPreviousPrice(item);
    item.priceCtrl.text = prev != null ? prev.toStringAsFixed(0) : '0';
  }

  double? _getPreviousPrice(ReturnItem item) {
    if (_selectedCustomer == null || item.product == null) return null;
    return kPreviousPrices['${_selectedCustomer!.id}_${item.product!.id}'];
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  double get _grandTotal {
    final itemsTotal = _items.fold(0.0, (s, i) => s + i.total);
    final disc = double.tryParse(_discount.text) ?? 0.0;
    final rnd = double.tryParse(_round.text) ?? 0.0;
    return itemsTotal - disc + rnd;
  }

  List<SalesReturnRecord> get _filtered {
    final dateFiltered = _apiRecords.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    if (_query.isEmpty) return dateFiltered;
    final q = _query.toLowerCase();
    return dateFiltered
        .where(
          (r) =>
              r.customerName.toLowerCase().contains(q) ||
              r.invoiceNo.toLowerCase().contains(q) ||
              r.phone.contains(q) ||
              r.type.toLowerCase().contains(q),
        )
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  SAVE — calls type 53 API
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> _saveReturn() async {
    if (_customerSearchCtrl.text.trim().isEmpty) {
      _showSnack(
        'Customer name is required',
        color: Colors.redAccent,
        icon: Icons.warning_rounded,
      );
      return;
    }

    // Snapshot current items BEFORE clearing
    final savedItems = _items
        .where((i) => i.product != null)
        .map((i) => SavedReturnItem.fromReturnItem(i))
        .toList();

    final provider = context.read<SalesReturnInvoiceProvider>();

    // ── FIXED payload: removed tax & total — not needed by API ────────────
    final payloadItems = _items
        .where((i) => i.product != null)
        .map(
          (i) => SalesReturnItemPayload(
            pid: i.product!.id,
            pname: i.product!.name,
            batch: i.snCtrl.text,
            price: i.price,
            qty: i.qty,
            dis: i.discAmt,
            disc: i.discAmt,
            taxPer: i.taxPct, // tax_per only — API calculates rest
          ),
        )
        .toList();

    // Capture form values for local record creation
    final localCustomerName = _customerSearchCtrl.text.trim();
    final localPhone = _custPhone.text.trim();
    final localAddress = _custAddress.text.trim();
    final localDate = _date;
    final localRef = _refCtrl.text.trim();
    final localType = _type;
    final localTaxType = _taxType;
    final localTaxMode = _taxMode;

    final result = await provider.saveSalesReturn(
      customerId: _selectedCustomer?.id ?? '0',
      customerName: localCustomerName,
      customerPhone: localPhone,
      customerAddress: localAddress,
      date: localDate,
      referenceNo: localRef,
      saleType: localType,
      taxTypeName: localTaxType,
      taxModeName: localTaxMode,
      discount: double.tryParse(_discount.text) ?? 0.0,
      round: double.tryParse(_round.text) ?? 0.0,
      msType: '1',
      items: payloadItems,
    );

    if (!mounted) return;

    if (result.success) {
      // ── Build a local record immediately so View List shows items ─────────
      final newId = result.lastId ?? (_srNumber + 1);
      final localRecord = SalesReturnRecord.fromLocal(
        id: newId,
        customerName: localCustomerName,
        phone: localPhone,
        address: localAddress,
        date: localDate,
        referenceNo: localRef,
        saleType: localType,
        taxType: localTaxType,
        taxMode: localTaxMode,
        discount: double.tryParse(_discount.text) ?? 0.0,
        round: double.tryParse(_round.text) ?? 0.0,
        items: savedItems,
      );

      setState(() {
        _srNumber++;
        _tab = 1; // switch to View List

        // Insert at top of list (most recent first)
        _apiRecords.insert(0, localRecord);

        // Reset form
        _customerSearchCtrl.clear();
        _custPhone.clear();
        _custAddress.clear();
        _refCtrl.clear();
        _discount.text = '0';
        _round.text = '0';
        _selectedCustomer = null;
        _date = DateTime.now();
        _type = 'Retail';
        _taxType = 'CGST/SGST';
        _taxMode = 'Include Tax';
        for (final i in _items) {
          i.dispose();
        }
        _items.clear();
        for (int k = 0; k < _expanded.length; k++) {
          _expanded[k] = false;
        }
        _expanded[1] = true;
      });

      // Also trigger background refresh to sync with server
      _fetchReturnList();

      _showSnack(
        'Sales return saved successfully!',
        color: AppColors.green,
        icon: Icons.check_circle_rounded,
      );
    } else {
      _showSnack(
        result.message,
        color: Colors.redAccent,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  void _showSnack(String msg, {required Color color, required IconData icon}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Flexible(child: Text(msg)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _editReturnItem(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  ) {
    setState(() {
      final recIdx = _apiRecords.indexWhere((r) => r.id == recordId);
      if (recIdx == -1) return;
      final record = _apiRecords[recIdx];
      if (itemIndex < 0 || itemIndex >= record.items.length) return;
      final item = record.items[itemIndex];
      double qty = item.qty;
      double subtotal = price * qty;
      bool isInclude = record.taxMode.toLowerCase().contains('include');
      double taxAmt = isInclude
          ? (subtotal - disc) * taxPer / (100 + taxPer)
          : (subtotal - disc) * taxPer / 100;
      double total = isInclude ? subtotal - disc : subtotal - disc + taxAmt;
      item.price = price;
      item.discAmt = disc;
      item.tax = taxPer.toStringAsFixed(0);
      item.taxAmt = taxAmt;
      item.total = total;

      // Recalculate totals
      record.totalDiscount = record.items.fold(0.0, (s, i) => s + i.discAmt) + record.globalDiscount;
      record.totalTax = record.items.fold(0.0, (s, i) => s + i.taxAmt);
      record.total = record.items.fold(0.0, (s, i) => s + i.total) - record.globalDiscount + record.round;
    });
  }

  void _deleteReturnItem(int recordId, int itemIndex) {
    setState(() {
      final recIdx = _apiRecords.indexWhere((r) => r.id == recordId);
      if (recIdx == -1) return;
      final record = _apiRecords[recIdx];
      if (itemIndex < 0 || itemIndex >= record.items.length) return;
      record.items.removeAt(itemIndex);

      // Recalculate totals
      record.totalDiscount = record.items.fold(0.0, (s, i) => s + i.discAmt) + record.globalDiscount;
      record.totalTax = record.items.fold(0.0, (s, i) => s + i.taxAmt);
      record.total = record.items.fold(0.0, (s, i) => s + i.total) - record.globalDiscount + record.round;
    });
  }

  void _openDetail(SalesReturnRecord record) {
    final match = _saleTypes.where((st) => st.id == record.type);
    final displayType = match.isNotEmpty ? match.first.name : record.type;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SalesReturnDetailSheet(
        record: record,
        displayType: displayType,
        onEdit: _editReturnItem,
        onDelete: _deleteReturnItem,
      ),
    );
  }

  // ── UI Helpers ────────────────────────────────────────────────────────────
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
    fillColor: AppColors.white,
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

  Widget _row2(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 10),
      Expanded(child: b),
    ],
  );

  Widget _dateFld() => GestureDetector(
    onTap: _pickDate,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.white,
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
            _fmt(_date),
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          ),
        ],
      ),
    ),
  );

  Widget _customerSearchField() => TextField(
    key: _customerFieldKey,
    controller: _customerSearchCtrl,
    focusNode: _customerFocusNode,
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec('Search by name, phone, ID...').copyWith(
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 12, right: 6),
        child: Icon(Icons.search_rounded, size: 18, color: AppColors.textMid),
      ),
      prefixIconConstraints: const BoxConstraints(),
      suffixIcon: _customerSearchCtrl.text.isNotEmpty
          ? GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCustomer = null;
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
      v.trim().isEmpty ? _removeCustomerOverlay() : _showCustomerOverlay(v);
    },
  );

  Widget _prevPriceBadge(ReturnItem item) {
    final prev = _getPreviousPrice(item);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
      ),
      child: Text(
        prev != null ? 'Prev: ₹${prev.toStringAsFixed(0)}' : 'Prev: Nil',
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryLight,
        ),
      ),
    );
  }

  // ── Item Preview Card ─────────────────────────────────────────────────────
  Widget _itemPreviewCard(int i) {
    final item = _items[i];
    if (item.product == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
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
              color: AppColors.red.withOpacity(0.05),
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
                    color: AppColors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.red,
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
          if (item.snCtrl.text.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Text(
                    'SN / IMEI',
                    style: TextStyle(fontSize: 10.5, color: AppColors.textMid),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.snCtrl.text,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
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
                    '₹ ${item.price.toStringAsFixed(2)}',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _previewCell(
                    'Return Qty',
                    item.qty.toStringAsFixed(0),
                  ),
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
                        ? '₹ ${item.discAmt.toStringAsFixed(2)}'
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
                      '₹ ${item.taxAmt.toStringAsFixed(2)}',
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
                      'Return Total',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMid,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹ ${item.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.red,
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

  // ══════════════════════════════════════════════════════════════════════════
  //  ADD / EDIT RETURN ITEM SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit ? _items[existingIndex] : ReturnItem();
    workItem.isIncludeTax = _isIncludeTax;

    bool itemConfirmed = false;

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
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          void rebuild() => setSheetState(() {});

          InputDecoration sheetDec(String hint) => InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textLight,
              fontSize: 13,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            filled: true,
            fillColor: AppColors.white,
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
              borderSide: const BorderSide(
                color: AppColors.primaryLight,
                width: 1.5,
              ),
            ),
          );

          Widget lbl(String t, {Widget? trailing}) => Padding(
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

          Widget tf(
            TextEditingController c,
            String hint, {
            TextInputType kb = TextInputType.text,
          }) => TextField(
            controller: c,
            keyboardType: kb,
            onChanged: (_) => rebuild(),
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
            decoration: sheetDec(hint),
          );

          Widget productField() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: showDropdown
                      ? const BorderRadius.vertical(top: Radius.circular(8))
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
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                          filled: false,
                        ),
                        onTap: () {
                          context
                              .read<SalesReturnInvoiceProvider>()
                              .searchProductsOnline(
                                query: productSearchCtrl.text,
                              );
                          setSheetState(() => showDropdown = true);
                        },
                        onChanged: (v) {
                          context
                              .read<SalesReturnInvoiceProvider>()
                              .searchProductsOnline(query: v);
                          setSheetState(() => showDropdown = true);
                        },
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (workItem.product != null ||
                            productSearchCtrl.text.isNotEmpty) {
                          workItem.product = null;
                          workItem.priceCtrl.clear();
                          workItem.qtyCtrl.text = '1';
                          workItem.discCtrl.text = '0';
                          workItem.tax = '0';
                          productSearchCtrl.clear();
                          context
                              .read<SalesReturnInvoiceProvider>()
                              .clearProductSearch();
                          productFocusNode.unfocus();
                          setSheetState(() => showDropdown = false);
                          rebuild();
                        } else {
                          context
                              .read<SalesReturnInvoiceProvider>()
                              .searchProductsOnline(query: '');
                          setSheetState(() => showDropdown = !showDropdown);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12, left: 6),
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
                  child: ListenableBuilder(
                    listenable: context.read<SalesReturnInvoiceProvider>(),
                    builder: (_, _) {
                      final p = context.read<SalesReturnInvoiceProvider>();
                      final results = p.productSearchResults;
                      final loading = p.productSearchLoading;
                      final error = p.productSearchError;

                      if (loading) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      if (error != null) {
                        return Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            error,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.red,
                            ),
                          ),
                        );
                      }
                      if (results.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(8),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          physics: const ClampingScrollPhysics(),
                          itemCount: results.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, i) {
                            final prod = results[i];
                            final isSel = workItem.product?.id == prod.id;
                            return InkWell(
                              onTap: () {
                                _onProductSelected(workItem, prod);
                                productSearchCtrl.text = prod.name;
                                productFocusNode.unfocus();
                                p.clearProductSearch();
                                setSheetState(() => showDropdown = false);
                                rebuild();
                              },
                              child: Container(
                                color: isSel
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
                                            prod.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: isSel
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSel
                                                  ? AppColors.primaryLight
                                                  : AppColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Tax: ${prod.tax}%',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textMid,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSel)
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
                      );
                    },
                  ),
                ),
            ],
          );

          final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

          return WillPopScope(
            onWillPop: () async {
              if (!isEdit && !itemConfirmed) workItem.dispose();
              return true;
            },
            child: SafeArea(
              top: false,
              child: GestureDetector(
                onTap: () {
                  if (showDropdown) {
                    productFocusNode.unfocus();
                    setSheetState(() => showDropdown = false);
                  }
                },
                behavior: HitTestBehavior.translucent,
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
                        // Header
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
                                isEdit ? 'Edit Return Item' : 'Add Return Item',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () {
                                  if (!isEdit && !itemConfirmed) {
                                    workItem.dispose();
                                  }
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

                        // Scrollable body
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                lbl('Product'),
                                productField(),
                                const SizedBox(height: 12),
                                lbl('SN / IMEI / Lot'),
                                tf(
                                  workItem.snCtrl,
                                  'Serial / IMEI / Lot number',
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          lbl(
                                            'Price (₹)',
                                            trailing: workItem.product != null
                                                ? _prevPriceBadge(workItem)
                                                : null,
                                          ),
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
                                          lbl('Return Qty'),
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
                                              color: AppColors.white,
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
                                                            : ['%', '₹'])
                                                        .map(
                                                          (e) =>
                                                              DropdownMenuItem(
                                                                value: e,
                                                                child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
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
                                                            fontSize: 14,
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
                                            initialValue: workItem.tax,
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
                                            decoration: sheetDec(''),
                                            items: ['0', '5', '12', '18', '28']
                                                .map(
                                                  (e) => DropdownMenuItem(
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
                                              '₹ ${workItem.taxAmt.toStringAsFixed(2)}',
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
                                          color: AppColors.red.withOpacity(
                                            0.06,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.red.withOpacity(
                                              0.18,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Return Total',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.textMid,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '₹ ${workItem.total.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.red,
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
                                      if (workItem.product == null) return;
                                      itemConfirmed = true;
                                      if (!isEdit) {
                                        setState(() => _items.add(workItem));
                                      } else {
                                        setState(() {});
                                      }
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
            ),
          );
        },
      ),
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 500), () {
        productSearchCtrl.dispose();
        productFocusNode.dispose();
      });
    });
  }

  // ── Accordion ─────────────────────────────────────────────────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 6, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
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
                  if (mounted && !_disposed) _customerFocusNode.requestFocus();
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

  // ── Toggle Tab Bar ────────────────────────────────────────────────────────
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
                if (_apiRecords.isEmpty && !_listLoading) _fetchReturnList();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : AppColors.white,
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
                  color: _tab == 0 ? AppColors.primaryLight : AppColors.white,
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

  Widget _srNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(
        left: sw * 0.035,
        right: sw * 0.035,
        bottom: sh * 0.008,
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.030,
              vertical: sh * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(sw * 0.010),
              border: Border.all(color: AppColors.primary.withOpacity(0.15)),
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
                  'Return Invoice No: ',
                  style: TextStyle(
                    fontSize: sw * 0.031,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _srLabel,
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
        ],
      ),
    );
  }

  // ── Sale Type Dropdown ─────────────────────────────────────────────────────
  Widget _saleTypeDropdown() {
    if (_loadingTypes) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(children: [
          SizedBox(width: 14, height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryLight)),
          SizedBox(width: 10),
          Text('Loading...', style: TextStyle(fontSize: 13, color: AppColors.textLight)),
        ]),
      );
    }
    if (_saleTypes.isEmpty) {
      return _dd('1', ['1', '2', '3'], (_) {});
    }
    return DropdownButtonFormField<String>(
      initialValue: _type,
      isExpanded: true,
      onChanged: (id) => setState(() => _type = id!),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _saleTypes
          .map((t) => DropdownMenuItem(
          value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis)))
          .toList(),
    );
  }

  // ── ADD NEW Body ──────────────────────────────────────────────────────────
  Widget _addNewBody() {
    final provider = context.watch<SalesReturnInvoiceProvider>();
    final isSaving = provider.saving;

    return SingleChildScrollView(
      key: const ValueKey('addNew'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _accordion(
            'Return Settings',
            0,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row2(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _lbl('Type'),
                      _saleTypeDropdown(),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _lbl('Tax Type'),
                      Builder(
                        builder: (ctx) {
                          final p = ctx.watch<SalesReturnInvoiceProvider>();
                          final names = p.taxTypeNames;
                          if (p.taxTypesLoading && names.isEmpty) {
                            return const SizedBox(
                              height: 48,
                              child: Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          final items = names.isEmpty
                              ? ['CGST/SGST', 'IGST', 'None']
                              : names;
                          final current = items.contains(_taxType)
                              ? _taxType
                              : items.first;
                          return _dd(
                            current,
                            items,
                            (v) => setState(() => _taxType = v!),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _lbl('Tax Mode'),
                Builder(
                  builder: (ctx) {
                    final p = ctx.watch<SalesReturnInvoiceProvider>();
                    final modes = p.taxModeNames;
                    if (p.taxModesLoading && modes.isEmpty) {
                      return const SizedBox(
                        height: 48,
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final items = modes.isEmpty
                        ? ['Include Tax', 'Exclude Tax']
                        : modes;
                    final current = items.contains(_taxMode)
                        ? _taxMode
                        : items.first;
                    return _dd(current, items, (v) => _updateTaxMode(v!));
                  },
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
                _lbl('Phone'),
                _tf(_custPhone, 'Phone number', kb: TextInputType.phone),
                const SizedBox(height: 10),
                _lbl('Address'),
                _tf(_custAddress, 'Customer address', lines: 2),
              ],
            ),
          ),

          _accordion(
            'Return Info',
            2,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row2(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_lbl('Return Date'), _dateFld()],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _lbl('Reference No'),
                      _tf(_refCtrl, 'e.g. SI-001'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.yellow.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.yellow.withOpacity(0.30),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.yellow,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Enter the original Sales Invoice No in "Reference No" for proper return tracking.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMid,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          _accordion(
            'Return Items',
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
                      color: AppColors.primaryLight.withOpacity(0.05),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.6),
                      ),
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
                          'Add Return Item',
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
                    .map((e) => _itemPreviewCard(e.key))
                    ,

                if (_items.any((i) => i.product != null)) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.red.withOpacity(0.15),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Items',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMid,
                              ),
                            ),
                            Text(
                              '${_items.where((i) => i.product != null).length}',
                              style: const TextStyle(
                                fontSize: 12,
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
                              'Items Discount',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMid,
                              ),
                            ),
                            Text(
                              '- ₹ ${_items.fold(0.0, (s, i) => s + i.discAmt).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.redAccent,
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
                                fontSize: 12,
                                color: AppColors.textMid,
                              ),
                            ),
                            Text(
                              '₹ ${_items.fold(0.0, (s, i) => s + i.taxAmt).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMid,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 14, color: AppColors.border),
                        // Row(
                        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        //   children: [
                        //     const Text(
                        //       'Overall Discount',
                        //       style: TextStyle(
                        //         fontSize: 12,
                        //         color: AppColors.textMid,
                        //       ),
                        //     ),
                        //     Text(
                        //       '- ₹ ${(double.tryParse(_discount.text) ?? 0.0).toStringAsFixed(2)}',
                        //       style: const TextStyle(
                        //         fontSize: 12,
                        //         fontWeight: FontWeight.w600,
                        //         color: Colors.redAccent,
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        // const SizedBox(height: 6),
                        // Row(
                        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        //   children: [
                        //     const Text(
                        //       'Round Off',
                        //       style: TextStyle(
                        //         fontSize: 12,
                        //         color: AppColors.textMid,
                        //       ),
                        //     ),
                        //     Text(
                        //       '+ ₹ ${(double.tryParse(_round.text) ?? 0.0).toStringAsFixed(2)}',
                        //       style: const TextStyle(
                        //         fontSize: 12,
                        //         fontWeight: FontWeight.w600,
                        //         color: AppColors.green,
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        const Divider(height: 14, color: AppColors.border),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Return Total',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMid,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                '₹ ${fmtAmt(_grandTotal)}',
                                textAlign: TextAlign.end,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.red,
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

          const SizedBox(height: 4),

          // _accordion(
          //   'Discount & Round Off',
          //   4,
          //   Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       _row2(
          //         Column(
          //           crossAxisAlignment: CrossAxisAlignment.start,
          //           children: [
          //             _lbl('Overall Discount (₹)'),
          //             _tf(_discount, '0.00', kb: const TextInputType.numberWithOptions(decimal: true)),
          //           ],
          //         ),
          //         Column(
          //           crossAxisAlignment: CrossAxisAlignment.start,
          //           children: [
          //             _lbl('Round Off (₹)'),
          //             _tf(_round, '0.00', kb: const TextInputType.numberWithOptions(decimal: true)),
          //           ],
          //         ),
          //       ),
          //     ],
          //   ),
          // ),

          const SizedBox(height: 4),

          _row2(
            OutlinedButton(
              onPressed: isSaving ? null : () {},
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
              onPressed: isSaving ? null : _saveReturn,
              style: ElevatedButton.styleFrom(
                backgroundColor: isSaving
                    ? AppColors.primaryLight.withOpacity(0.7)
                    : AppColors.primaryLight,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  // ── VIEW LIST Body ────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final list = _filtered;

    return SizedBox.expand(
      child: Column(
        key: const ValueKey('viewList'),
        children: [
          Container(
            color: AppColors.white,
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
                        hintText: 'Search by name, invoice no, phone...',
                        hintStyle: TextStyle(
                          fontSize: sw * 0.030,
                          color: AppColors.textLight,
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
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: sw * 0.020),
                GestureDetector(
                  onTap: _listLoading ? null : _fetchReturnList,
                  child: Container(
                    padding: EdgeInsets.all(sw * 0.022),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(sw * 0.022),
                      border: Border.all(
                        color: AppColors.primaryLight.withOpacity(0.25),
                      ),
                    ),
                    child: _listLoading
                        ? SizedBox(
                            width: sw * 0.040,
                            height: sw * 0.040,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryLight,
                            ),
                          )
                        : Icon(
                            Icons.refresh_rounded,
                            size: sw * 0.040,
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
                      _fetchReturnList();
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
                      _fetchReturnList();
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
            color: AppColors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
            child: Row(
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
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
            child: _listLoading && _apiRecords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: AppColors.primaryLight,
                        ),
                        SizedBox(height: sh * 0.015),
                        Text(
                          'Loading sales returns...',
                          style: TextStyle(
                            fontSize: sw * 0.032,
                            color: AppColors.textMid,
                          ),
                        ),
                      ],
                    ),
                  )
                : _listError != null && _apiRecords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: sw * 0.12,
                          color: AppColors.textLight,
                        ),
                        SizedBox(height: sh * 0.010),
                        Text(
                          'Failed to load records',
                          style: TextStyle(
                            fontSize: sw * 0.034,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMid,
                          ),
                        ),
                        SizedBox(height: sh * 0.006),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: sw * 0.10),
                          child: Text(
                            _listError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: sw * 0.028,
                              color: AppColors.textLight,
                            ),
                          ),
                        ),
                        SizedBox(height: sh * 0.018),
                        ElevatedButton.icon(
                          onPressed: _fetchReturnList,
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: sw * 0.12,
                          color: AppColors.textLight,
                        ),
                        SizedBox(height: sh * 0.010),
                        Text(
                          _query.isNotEmpty
                              ? 'No records found'
                              : 'No sales returns yet',
                          style: TextStyle(
                            fontSize: sw * 0.034,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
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
                    itemBuilder: (_, i) {
                      final r = list[i];
                      final match = _saleTypes.where((st) => st.id == r.type);
                      final displayType = match.isNotEmpty ? match.first.name : r.type;
                      return _SalesReturnCard(
                        record: r,
                        displayType: displayType,
                        onTap: () => _openDetail(r),
                        onViewDetails: () => _openDetail(r),
                      );
                    },
                  ),
          ),
        ],
      ),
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
            if (_tab == 0) _srNumberRow(),
            const Divider(height: 0, thickness: 1, color: AppColors.border),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    ...previousChildren,
                    ?currentChild,
                  ],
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

// ══════════════════════════════════════════════════════════════════════════════
//  SALES RETURN CARD
// ══════════════════════════════════════════════════════════════════════════════
class _SalesReturnCard extends StatelessWidget {
  final SalesReturnRecord record;
  final String displayType;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;
  const _SalesReturnCard({
    required this.record,
    required this.displayType,
    required this.onTap,
    required this.onViewDetails,
  });

  Color get _barColor {
    switch (displayType) {
      case 'Wholesale':
        return const Color(0xFF3B6D11);
      case 'Export':
        return const Color(0xFF0F6E56);
      default:
        return const Color(0xFFA32D2D);
    }
  }

  Color get _typeFill {
    switch (displayType) {
      case 'Wholesale':
        return const Color(0xFFEAF3DE);
      case 'Export':
        return const Color(0xFFE1F5EE);
      default:
        return const Color(0xFFFCEBEB);
    }
  }

  Color get _typeBorder {
    switch (displayType) {
      case 'Wholesale':
        return const Color(0xFFC0DD97);
      case 'Export':
        return const Color(0xFF9FE1CB);
      default:
        return const Color(0xFFF7C1C1);
    }
  }

  Color get _typeText {
    switch (record.type) {
      case 'Wholesale':
        return const Color(0xFF27500A);
      case 'Export':
        return const Color(0xFF085041);
      default:
        return const Color(0xFF791F1F);
    }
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
    return '₹ $result';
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
              // Main content
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sh * 0.016),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer name
                      Text(
                        record.customerName.isNotEmpty ? record.customerName : '—',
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
                              color: AppColors.primary.withOpacity(0.07),
                              borderRadius: BorderRadius.circular(sw * 0.012),
                              border: Border.all(
                                color: AppColors.primary.withOpacity(0.18),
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
                        ],
                      ),
                      SizedBox(height: sh * 0.004),
                      // Ref + Date
                      Wrap(
                        spacing: sw * 0.012,
                        children: [
                          if (record.referenceNo.isNotEmpty)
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
                                'Ref: ${record.referenceNo}',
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
              // Right side — total + type badge + view details chevron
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
                        color: AppColors.red,
                      ),
                    ),
                    SizedBox(height: sh * 0.004),
                    // Type Badge
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.012,
                        vertical: sw * 0.007,
                      ),
                      decoration: BoxDecoration(
                        color: _typeFill,
                        borderRadius: BorderRadius.circular(sw * 0.012),
                        border: Border.all(color: _typeBorder),
                      ),
                      child: Text(
                        record.type,
                        style: TextStyle(
                          fontSize: sw * 0.026,
                          fontWeight: FontWeight.w700,
                          color: _typeText,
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

// ══════════════════════════════════════════════════════════════════════════════
//  DETAIL BOTTOM SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _SalesReturnDetailSheet extends StatefulWidget {
  final SalesReturnRecord record;
  final String displayType;
  final Function(
    int recordId,
    int itemIndex,
    double price,
    double disc,
    double taxPer,
  )
  onEdit;
  final Function(int recordId, int itemIndex) onDelete;

  const _SalesReturnDetailSheet({
    required this.record,
    required this.displayType,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_SalesReturnDetailSheet> createState() =>
      _SalesReturnDetailSheetState();
}

class _SalesReturnDetailSheetState extends State<_SalesReturnDetailSheet> {
  Color get _typeColor {
    switch (widget.displayType) {
      case 'Wholesale':
        return const Color(0xFF3B6D11);
      case 'Export':
        return const Color(0xFF0F6E56);
      default:
        return const Color(0xFFA32D2D);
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

  Widget _infoRow(
    String label,
    String value, {
    bool accent = false,
    bool danger = false,
    bool strikethrough = false,
  }) => Padding(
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
              decoration: strikethrough ? TextDecoration.lineThrough : null,
              color: danger
                  ? AppColors.red
                  : accent
                  ? AppColors.primaryLight
                  : AppColors.textDark,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          rows[i],
        ],
      ],
    ),
  );

  void _showDeleteDialog(BuildContext context, int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Item',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        content: const Text(
          'Are you sure you want to delete this item? Totals will be updated.',
          style: TextStyle(color: AppColors.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMid),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onDelete(widget.record.id, itemIndex);
              setState(() {});
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
    BuildContext context,
    int itemIndex,
    SavedReturnItem item,
  ) {
    final priceCtrl = TextEditingController(
      text: item.price.toStringAsFixed(2),
    );
    final discCtrl = TextEditingController(
      text: item.discAmt.toStringAsFixed(2),
    );
    final taxCtrl = TextEditingController(
      text: double.tryParse(item.tax)?.toStringAsFixed(0) ?? '0',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Edit Item',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product Name',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMid,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  item.productName,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Price (Rs.)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMid,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Discount (Rs.)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMid,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: discCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tax (%)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMid,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: taxCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMid),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(priceCtrl.text) ?? 0.0;
              final disc = double.tryParse(discCtrl.text) ?? 0.0;
              final taxPer = double.tryParse(taxCtrl.text) ?? 0.0;
              widget.onEdit(widget.record.id, itemIndex, price, disc, taxPer);
              setState(() {});
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _savedItemCard(int index, SavedReturnItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.red.withOpacity(0.05),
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
                    color: AppColors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.red,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.productName,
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
                  item.productId,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 18,
                    color: AppColors.primaryLight,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showEditDialog(context, index, item),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.red,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _showDeleteDialog(context, index),
                ),
              ],
            ),
          ),

          // SN / IMEI row
          if (item.snImei.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const Text(
                    'SN / IMEI',
                    style: TextStyle(fontSize: 10.5, color: AppColors.textMid),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.snImei,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),

          // Price | Qty
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _detailCell(
                    'Price',
                    '₹ ${item.price.toStringAsFixed(2)}',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _detailCell('Return Qty', item.qty.toStringAsFixed(0)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),

          // Discount | Tax %
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _detailCell(
                    'Discount',
                    item.discAmt > 0
                        ? '- ₹ ${item.discAmt.toStringAsFixed(2)}'
                        : '–',
                    valueColor: item.discAmt > 0 ? Colors.redAccent : null,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(child: _detailCell('Tax', '${item.tax}%')),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),

          // Tax Amt | Item Total
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _detailCell(
                    'Tax Amt',
                    '₹ ${item.taxAmt.toStringAsFixed(2)}',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _detailCell(
                    'Item Total',
                    '₹ ${item.total.toStringAsFixed(2)}',
                    valueColor: AppColors.red,
                    bold: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailCell(
    String label,
    String value, {
    Color? valueColor,
    bool bold = false,
  }) => Padding(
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
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.textDark,
          ),
        ),
      ],
    ),
  );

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
  Widget build(BuildContext context) {
    final hasItems = widget.record.items.isNotEmpty;
    final hasRef = widget.record.referenceNo.isNotEmpty;
    final hasAddress = widget.record.address.isNotEmpty;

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
            // ── Header ────────────────────────────────────────────────────────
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
                            '#${widget.record.id}',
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
                                widget.record.customerName.isNotEmpty
                                    ? widget.record.customerName
                                    : '—',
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
                                widget.record.invoiceNo,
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
                              '₹ ${widget.record.total.toStringAsFixed(2)}',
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
                                color: _typeColor.withOpacity(0.35),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                widget.displayType,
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

            // ── Body ──────────────────────────────────────────────────────────
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children: [
                  _sectionLabel('RETURN SETTINGS'),
                  _infoBox([
                    _infoRow('Type', widget.displayType),
                    _infoRow('Tax Type', widget.record.taxType, accent: true),
                    _infoRow('Tax Mode', widget.record.taxMode),
                  ]),

                  _sectionLabel('CUSTOMER DETAILS'),
                  _infoBox([
                    _infoRow(
                      'Customer Name',
                      widget.record.customerName.isNotEmpty
                          ? widget.record.customerName
                          : '—',
                    ),
                    _infoRow(
                      'Phone',
                      widget.record.phone.isNotEmpty
                          ? widget.record.phone
                          : '—',
                      accent: true,
                    ),
                    if (hasAddress) _infoRow('Address', widget.record.address),
                  ]),

                  _sectionLabel('RETURN INFO'),
                  _infoBox([
                    _infoRow(
                      'Return Invoice No',
                      widget.record.invoiceNo,
                      accent: true,
                    ),
                    _infoRow(
                      'Date',
                      widget.record.date.isNotEmpty ? widget.record.date : '—',
                    ),
                    if (hasRef)
                      _infoRow(
                        'Reference No',
                        widget.record.referenceNo,
                        accent: true,
                      ),
                  ]),

                  // ── ITEMS SECTION ──────────────────────────────────────────
                  if (hasItems) ...[
                    _sectionLabel(
                      'RETURN ITEMS  (${widget.record.items.length})',
                    ),
                    ...widget.record.items
                        .asMap()
                        .entries
                        .map((e) => _savedItemCard(e.key, e.value))
                        ,
                  ] else ...[
                    // Empty state for items
                    _sectionLabel('RETURN ITEMS'),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 32,
                            color: AppColors.textLight,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No item details available',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // ── SUMMARY ───────────────────────────────────────────────
                  _sectionLabel('RETURN SUMMARY'),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    child: Column(
                      children: [
                        if (hasItems) ...[
                          _infoRow(
                            'Total Items',
                            widget.record.items.length.toString(),
                          ),
                          const Divider(height: 1, color: AppColors.border),
                        ],
                        if (widget.record.totalDiscount > 0) ...[
                          _infoRow(
                            'Total Discount',
                            '- ₹ ${widget.record.totalDiscount.toStringAsFixed(2)}',
                            danger: true,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                        ],
                        if (widget.record.totalTax > 0) ...[
                          _infoRow(
                            'Total Tax',
                            '₹ ${widget.record.totalTax.toStringAsFixed(2)}',
                          ),
                          const Divider(height: 1, color: AppColors.border),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Return Total',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid,
                                ),
                              ),
                              Text(
                                '₹ ${widget.record.total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.red,
                                ),
                              ),
                            ],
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
                        onTap: () {
                          if (widget.record.printUrl.isEmpty) {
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
                                url: widget.record.printUrl,
                                title: widget.record.invoiceNo,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      _actionButton(
                        context: context,
                        icon: Icons.share_rounded,
                        label: 'Share',
                        color: Colors.white,
                        bgColor: AppColors.primaryLight,
                        onTap: () {
                          if (widget.record.printUrl.isEmpty) {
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
                            'Sales Return Invoice No: ${widget.record.invoiceNo}\nView details here: ${widget.record.printUrl}',
                            subject: 'Sales Return Invoice ${widget.record.invoiceNo}',
                          );
                        },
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
}
