import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'package:provider/provider.dart';
import 'package:trade_soft/Provider/sales_order_provider.dart';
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

class ProductData {
  final String id;
  final String name;
  final String category;
  final double basePrice;
  final int stock;
  final int tax;
  const ProductData({
    required this.id,
    required this.name,
    required this.category,
    required this.basePrice,
    required this.stock,
    required this.tax,
  });
}

const kProducts = [
  ProductData(id: 'P001', name: 'Dell Inspiron 15', category: 'Laptop', basePrice: 52000, stock: 8, tax: 0),
  ProductData(id: 'P002', name: 'HP Pavilion 14', category: 'Laptop', basePrice: 47500, stock: 5, tax: 0),
  ProductData(id: 'P003', name: 'Lenovo IdeaPad Slim 3', category: 'Laptop', basePrice: 38000, stock: 12, tax: 0),
  ProductData(id: 'P004', name: 'ASUS VivoBook 15', category: 'Laptop', basePrice: 43000, stock: 3, tax: 0),
  ProductData(id: 'P005', name: 'Apple MacBook Air M2', category: 'Laptop', basePrice: 114900, stock: 2, tax: 0),
  ProductData(id: 'P006', name: 'Samsung Galaxy Tab S9', category: 'Tablet', basePrice: 72000, stock: 6, tax: 0),
  ProductData(id: 'P007', name: 'iPad 10th Gen', category: 'Tablet', basePrice: 44900, stock: 4, tax: 0),
  ProductData(id: 'P008', name: 'Sony WH-1000XM5', category: 'Headphones', basePrice: 26990, stock: 15, tax: 0),
  ProductData(id: 'P009', name: 'boAt Rockerz 550', category: 'Headphones', basePrice: 1799, stock: 30, tax: 0),
  ProductData(id: 'P010', name: 'Logitech MX Master 3', category: 'Accessories', basePrice: 8995, stock: 20, tax: 0),
  ProductData(id: 'P011', name: 'Dell 24" Monitor P2422H', category: 'Monitor', basePrice: 18500, stock: 7, tax: 0),
  ProductData(id: 'P012', name: 'LG 27" 4K Monitor', category: 'Monitor', basePrice: 32000, stock: 4, tax: 0),
  ProductData(id: 'P013', name: 'Seagate 1TB External HDD', category: 'Storage', basePrice: 3499, stock: 25, tax: 0),
  ProductData(id: 'P014', name: 'Kingston 16GB RAM DDR4', category: 'Storage', basePrice: 2800, stock: 18, tax: 0),
  ProductData(id: 'P015', name: 'TP-Link WiFi Router AC750', category: 'Networking', basePrice: 1599, stock: 22, tax: 0),
];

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
}

const kCustomers = [
  CustomerData(id: 'C001', name: 'Ravi Kumar', phone: '98421 10234', address: 'Anna Nagar, Chennai'),
  CustomerData(id: 'C002', name: 'Meena Stores', phone: '94432 88712', address: 'RS Puram, Coimbatore'),
  CustomerData(id: 'C003', name: 'Karthik & Co', phone: '97891 23445', address: 'Madurai Main Rd, Madurai'),
  CustomerData(id: 'C004', name: 'Sri Ram Traders', phone: '99001 56712', address: 'Gandhipuram, Coimbatore'),
  CustomerData(id: 'C005', name: 'Priya Electronics', phone: '93845 67123', address: 'T Nagar, Chennai'),
];

const kPreviousPrices = <String, double>{
  'C001_P001': 50000, 'C001_P002': 46000, 'C001_P003': 37000,
  'C001_P004': 41000, 'C001_P005': 112000, 'C001_P008': 25000,
  'C001_P010': 8500,  'C002_P001': 51000,  'C002_P002': 47000,
  'C002_P003': 36000, 'C002_P004': 42000,  'C002_P005': 113000,
  'C002_P011': 17500, 'C002_P013': 3200,   'C003_P001': 49500,
  'C003_P002': 45000, 'C003_P003': 37500,  'C003_P004': 40000,
  'C003_P005': 112000,'C003_P006': 70000,  'C004_P001': 50500,
  'C004_P002': 46000, 'C004_P003': 36500,  'C004_P004': 41500,
  'C004_P005': 111000,'C004_P014': 2600,   'C005_P001': 51500,
  'C005_P002': 47500, 'C005_P003': 38000,  'C005_P004': 43000,
  'C005_P005': 114000,'C005_P007': 43000,  'C005_P012': 30000,
  'C005_P015': 1500,
};

// ─────────────────────────────────────────────────────────────────────────────
//  ORDER ITEM MODEL
// ─────────────────────────────────────────────────────────────────────────────
class OrderItem {
  ProductModel? product;
  final priceCtrl = TextEditingController();
  final discCtrl  = TextEditingController(text: '0');
  final qtyCtrl   = TextEditingController(text: '1');
  String discType    = 'Rs.';
  String tax         = '0';
  bool   isIncludeTax = true;       // synced from page _taxMode
  String taxType     = 'CGST/SGST'; // synced from page _taxType

  double get price    => double.tryParse(priceCtrl.text) ?? 0;
  double get qty      => double.tryParse(qtyCtrl.text)   ?? 1;
  double get disc     => double.tryParse(discCtrl.text)  ?? 0;
  double get taxPct   => double.tryParse(tax)            ?? 0;
  double get subtotal => price * qty;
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
    return subtotal > 0 ? (discAmt / subtotal) * 100 : 0.0;
  }

  /// Taxable base:
  ///   Include Tax → price already has tax baked in → back-calculate base
  ///   Exclude Tax → price is base, tax added on top
  double get taxableSubTotal {
    if (isIncludeTax) {
      return double.parse(
          ((subtotal - discAmt) / (1 + taxPct / 100)).toStringAsFixed(2));
    } else {
      return double.parse((subtotal - discAmt).toStringAsFixed(2));
    }
  }

  /// Tax amount split by type (CGST/SGST or IGST)
  double get taxAmt {
    final tVal = taxableSubTotal;
    final isCgstSgst = taxType.toLowerCase().contains('cgst') ||
        taxType.toLowerCase().contains('local') ||
        taxType == '1';
    if (isCgstSgst) {
      final cgst =
          double.parse((tVal * (taxPct / 2) / 100).toStringAsFixed(2));
      final sgst =
          double.parse((tVal * (taxPct / 2) / 100).toStringAsFixed(2));
      return cgst + sgst;
    } else {
      return double.parse((tVal * taxPct / 100).toStringAsFixed(2));
    }
  }

  /// Line total:
  ///   Include Tax → total stays as (subtotal - discAmt) since tax is inside
  ///   Exclude Tax → base + tax
  double get total {
    if (isIncludeTax) {
      return double.parse((subtotal - discAmt).toStringAsFixed(2));
    } else {
      return double.parse((taxableSubTotal + taxAmt).toStringAsFixed(2));
    }
  }

  void dispose() {
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES ORDER RECORD  — enriched with all ADD NEW fields
// ─────────────────────────────────────────────────────────────────────────────
class SalesOrderRecord {
  final int id;
  final String orderNo;
  final String customerName;
  final String phone;
  final String date;
  final String dueDate;
  final String reference;
  final double total;
  final double discount;
  final double taxTotal;
  final double round;
  final String address;
  final String cusId;
  // Tax settings
  final String taxType;
  final String taxMode;
  // Additional
  final String dispatchLoc;
  final String shipLoc;
  final String vehicleNo;
  final String vehicleType;
  // Items
  final List<SalesOrderItemModel> items;
  final String printUrl;

  const SalesOrderRecord({
    required this.id,
    required this.orderNo,
    required this.customerName,
    required this.phone,
    required this.date,
    this.dueDate = '',
    required this.reference,
    required this.total,
    this.discount = 0,
    this.taxTotal = 0,
    this.round = 0,
    this.address = '',
    this.cusId = '',
    this.taxType = '',
    this.taxMode = '',
    this.dispatchLoc = '',
    this.shipLoc = '',
    this.vehicleNo = '',
    this.vehicleType = '',
    this.items = const [],
    this.printUrl = '',
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES ORDER PAGE
// ─────────────────────────────────────────────────────────────────────────────
class SalesOrderPage extends StatefulWidget {
  const SalesOrderPage({super.key});
  @override
  State<SalesOrderPage> createState() => _SalesOrderPageState();
}

class _SalesOrderPageState extends State<SalesOrderPage> {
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

  final List<bool> _expanded = [false, true, false, false, false];

  CustomerModel? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _customerFieldKey = GlobalKey();
  OverlayEntry? _customerOverlay;

  final _customerPhone = TextEditingController();
  final _customerAddress = TextEditingController();
  final _reference = TextEditingController();
  final _vehicleNo = TextEditingController();
  final _dispatchLoc = TextEditingController();
  final _shipToLoc = TextEditingController();
  final _discount = TextEditingController(text: '0.00');
  final _round = TextEditingController(text: '0');

  String _taxType = 'CGST/SGST';
  String _taxMode = 'Include Tax';
  bool get _isIncludeTax => _taxMode == 'Include Tax' || _taxMode == '1' || _taxMode.toLowerCase().contains('include');

  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      final isInc = val == 'Include Tax' || val == '1' || val.toLowerCase().contains('include');
      for (final item in _items) {
        item.isIncludeTax = isInc;
      }
    });
  }

  void _updateTaxType(String val) {
    setState(() {
      _taxType = val;
      for (final item in _items) {
        item.taxType = val;
      }
    });
  }
  final String _vehicleType = 'Own';
  DateTime _orderDate = DateTime.now();
  DateTime _dueDate = DateTime.now();

  final bool _showDispatch = false;
  final bool _showShipTo = false;
  final bool _showVehicle = false;

  final int _soNumber = 5;
  String get _soLabel => 'SO-${_soNumber.toString().padLeft(4, '0')}';

  final List<OrderItem> _items = [OrderItem()..isIncludeTax = true];
  double get _grandTotal {
    final itemsSum = _items.fold(0.0, (s, i) => s + i.total);
    final disc = double.tryParse(_discount.text) ?? 0.0;
    final rnd = double.tryParse(_round.text) ?? 0.0;
    return itemsSum - disc + rnd;
  }

  final _searchCtrl = TextEditingController();
  String _query = '';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaxTypeProvider>().fetchTaxTypes();
      context.read<TaxTypeProvider>().fetchTaxModes();
      context.read<TaxTypeProvider>().fetchProducts();
      context.read<TaxTypeProvider>().fetchSalesOrdersByAppUid();
    });
  }

  @override
  void deactivate() {
    _removeCustomerOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    _reference.dispose();
    _vehicleNo.dispose();
    _dispatchLoc.dispose();
    _shipToLoc.dispose();
    _searchCtrl.dispose();
    _discount.dispose();
    _round.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ── Customer overlay ───────────────────────────────────────────────────────
  void _removeCustomerOverlay() {
    _customerOverlay?.remove();
    _customerOverlay = null;
  }

  void _showCustomerOverlay() {
    _removeCustomerOverlay();
    final provider = context.read<TaxTypeProvider>();
    final results = provider.customerSearchResults;
    if (results.isEmpty && !provider.customerSearchLoading) return;

    _customerOverlay = OverlayEntry(
      builder: (ctx) {
        final box =
        _customerFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null) return const SizedBox.shrink();
        final size = box.size;
        final offset = box.localToGlobal(Offset.zero);

        final prov = context.read<TaxTypeProvider>();
        final items = prov.customerSearchResults;
        final loading = prov.customerSearchLoading;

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
              left: offset.dx,
              top: offset.dy + size.height + 4,
              width: size.width,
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
                      child: loading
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
                          : items.isEmpty
                          ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Text(
                            'No customers found',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textMid,
                            ),
                          ),
                        ),
                      )
                          : ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: AppColors.border,
                        ),
                        itemBuilder: (_, i) {
                          final c = items[i];
                          final isSelected =
                              _selectedCustomer?.id == c.id;
                          return InkWell(
                            onTap: () {
                              _onCustomerSelected(c);
                              _customerSearchCtrl.text = c.name;
                              _removeCustomerOverlay();
                              _customerFocusNode.unfocus();
                              prov.clearCustomerSearch();
                            },
                            child: Container(
                              color: isSelected
                                  ? AppColors.primaryLight
                                  .withOpacity(0.15)
                                  : const Color(0xFFEEF0F3),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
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
                                          : FontWeight.w500,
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

  void _onCustomerSelected(CustomerModel c) {
    _selectedCustomer = c;
    _customerPhone.text = c.phone;
    _customerAddress.text = c.address;
    for (final item in _items) {
      if (item.product != null) _applyPreviousPrice(item);
    }
    setState(() {});
  }

  // ── Product helpers ────────────────────────────────────────────────────────
  void _onProductSelected(OrderItem item, ProductModel product) {
    item.product = product;
    _applyPreviousPrice(item);
    item.qtyCtrl.text = '1';
    item.tax         = product.tax.toStringAsFixed(0);
    item.isIncludeTax = _isIncludeTax;
    item.taxType     = _taxType;
    setState(() {});
  }

  void _applyPreviousPrice(OrderItem item) {
    if (item.product == null) return;
    final prev = _getPreviousPrice(item);
    item.priceCtrl.text = prev != null
        ? prev.toStringAsFixed(0)
        : item.product!.basePrice.toStringAsFixed(0);
  }

  double? _getPreviousPrice(OrderItem item) {
    if (_selectedCustomer == null || item.product == null) return null;
    return kPreviousPrices['${_selectedCustomer!.id}_${item.product!.id}'];
  }

  // ── Date & misc ────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDate(bool isDue) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? _dueDate : _orderDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
          const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isDue ? _dueDate = picked : _orderDate = picked);
    }
  }

  void _openDetail(SalesOrderRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SalesOrderDetailSheet(record: record),
    );
  }

  // ── Shared UI helpers ──────────────────────────────────────────────────────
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
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: hasError ? const Color(0xFFFFF0F0) : Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide:
      BorderSide(color: hasError ? AppColors.red : AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide:
      BorderSide(color: hasError ? AppColors.red : AppColors.border),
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
      }) =>
      TextField(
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

  Widget _dateFld(DateTime dt, bool isDue) => GestureDetector(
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
          const Icon(Icons.calendar_today_rounded,
              size: 14, color: AppColors.textMid),
          const SizedBox(width: 8),
          Text(
            _fmt(dt),
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textDark),
          ),
        ],
      ),
    ),
  );

  Widget _row2(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  // ── Badges ─────────────────────────────────────────────────────────────────
  Widget _prevPriceBadge(OrderItem item) {
    final prev = _getPreviousPrice(item);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(20),
        border:
        Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
      ),
      child: Text(
        prev != null
            ? 'Prev: Rs.${prev.toStringAsFixed(0)}'
            : 'Prev: Nil',
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryLight,
        ),
      ),
    );
  }

  Widget _stockBadge(int stock) {
    final isLow = stock <= 3;
    final color = isLow ? AppColors.red : AppColors.stockGreen;
    final bgColor = isLow ? const Color(0xFFFFEBEE) : AppColors.stockBg;
    final icon =
    isLow ? Icons.warning_amber_rounded : Icons.inventory_2_rounded;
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

  // ── Customer search field ──────────────────────────────────────────────────
  Widget _customerSearchField() => TextField(
    key: _customerFieldKey,
    controller: _customerSearchCtrl,
    focusNode: _customerFocusNode,
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec('Search by name, phone, ID...').copyWith(
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 12, right: 6),
        child: Icon(Icons.search_rounded,
            size: 18, color: AppColors.textMid),
      ),
      prefixIconConstraints: const BoxConstraints(),
      suffixIcon: _customerSearchCtrl.text.isNotEmpty
          ? GestureDetector(
        onTap: () {
          context.read<TaxTypeProvider>().clearCustomerSearch();
          setState(() {
            _selectedCustomer = null;
            _customerSearchCtrl.clear();
            _customerPhone.clear();
            _customerAddress.clear();
          });
          _removeCustomerOverlay();
          _customerFocusNode.unfocus();
        },
        child: const Icon(Icons.close_rounded,
            size: 17, color: AppColors.textLight),
      )
          : const Icon(Icons.keyboard_arrow_down_rounded,
          size: 18, color: AppColors.textMid),
    ),
    onChanged: (v) {
      setState(() {});
      final q = v.trim();
      if (q.isEmpty) {
        _removeCustomerOverlay();
        context.read<TaxTypeProvider>().clearCustomerSearch();
        return;
      }
      context
          .read<TaxTypeProvider>()
          .searchCustomers(query: q)
          .then((_) {
        if (mounted && _customerFocusNode.hasFocus) {
          _showCustomerOverlay();
        }
      });
      _showCustomerOverlay();
    },
  );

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
              if (index == 1 && willOpen) {
                Future.delayed(const Duration(milliseconds: 50), () {
                  if (mounted) _customerFocusNode.requestFocus();
                });
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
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

  // ── Item preview card ──────────────────────────────────────────────────────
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
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(12)),
              border: const Border(
                  bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 2),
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
                        'Price', 'Rs. ${item.price.toStringAsFixed(2)}')),
                const VerticalDivider(
                    width: 1, thickness: 1, color: AppColors.border),
                Expanded(
                    child: _previewCell(
                        'Qty', item.qty.toStringAsFixed(0))),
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
                            ? 'Rs. ${item.discAmt.toStringAsFixed(2)}'
                            : '–')),
                const VerticalDivider(
                    width: 1, thickness: 1, color: AppColors.border),
                Expanded(child: _previewCell('Tax', '${item.tax}%')),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tax Amt',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.textMid)),
                    const SizedBox(height: 2),
                    Text('Rs. ${item.taxAmt.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMid)),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Total',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.textMid)),
                    const SizedBox(height: 2),
                    Text('Rs. ${item.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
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
                          color: AppColors.red.withOpacity(0.25)),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        size: 16, color: AppColors.red),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          GestureDetector(
            onTap: () => _showItemFormSheet(existingIndex: i),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 9),
              decoration: const BoxDecoration(
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_outlined,
                      size: 14, color: AppColors.primaryLight),
                  SizedBox(width: 5),
                  Text('Edit',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryLight)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewCell(String label, String value) => Padding(
    padding:
    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 10.5, color: AppColors.textMid)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark)),
      ],
    ),
  );

  // ── ADD / EDIT ITEM SHEET ──────────────────────────────────────────────────
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit
        ? _items[existingIndex]
        : (OrderItem()
          ..isIncludeTax = _isIncludeTax
          ..taxType = _taxType);

    final productSearchCtrl =
    TextEditingController(text: workItem.product?.name ?? '');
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

          Widget productField() {
            return Consumer<TaxTypeProvider>(
              builder: (ctx, provider, _) {
                final allProducts = provider.productSearchResults;
                final isLoading = provider.productSearchLoading;
                final hasError = provider.productSearchError != null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: showDropdown
                            ? const BorderRadius.vertical(
                            top: Radius.circular(8))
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
                            padding:
                            EdgeInsets.only(left: 12, right: 8),
                            child: Icon(Icons.search_rounded,
                                size: 18, color: AppColors.textMid),
                          ),
                          Expanded(
                            child: TextField(
                              controller: productSearchCtrl,
                              focusNode: productFocusNode,
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textDark),
                              decoration: const InputDecoration(
                                hintText: 'Search product...',
                                hintStyle: TextStyle(
                                    color: AppColors.textLight,
                                    fontSize: 13),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding:
                                EdgeInsets.symmetric(vertical: 12),
                                filled: false,
                              ),
                              onTap: () {
                                setSheetState(() => showDropdown = true);
                                provider.searchProductsOnline(
                                    query: productSearchCtrl.text);
                              },
                              onChanged: (v) {
                                setSheetState(() => showDropdown = true);
                                provider.searchProductsOnline(query: v);
                              },
                            ),
                          ),
                          if (hasError && !isLoading)
                            GestureDetector(
                              onTap: () => provider.searchProductsOnline(
                                  query: productSearchCtrl.text),
                              child: const Padding(
                                padding: EdgeInsets.only(right: 10, left: 4),
                                child: Icon(Icons.refresh_rounded,
                                    size: 18, color: AppColors.red),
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
                                  productSearchCtrl.clear();
                                  provider.clearProductSearch();
                                  setSheetState(
                                          () => showDropdown = false);
                                  rebuild();
                                } else {
                                  setSheetState(
                                          () => showDropdown = !showDropdown);
                                  if (showDropdown) {
                                    provider.searchProductsOnline(
                                        query: productSearchCtrl.text);
                                  }
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(
                                    right: 12, left: 6),
                                child: workItem.product != null ||
                                    productSearchCtrl.text.isNotEmpty
                                    ? const Icon(Icons.close_rounded,
                                    size: 17,
                                    color: AppColors.textLight)
                                    : AnimatedRotation(
                                  turns: showDropdown ? 0.5 : 0,
                                  duration: const Duration(
                                      milliseconds: 200),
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
                        constraints:
                        const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF0F3),
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(8)),
                          border: Border.all(
                              color: AppColors.primaryLight, width: 1.5),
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
                                  color: AppColors.primaryLight),
                            ),
                          ),
                        )
                            : hasError
                            ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  size: 22, color: AppColors.red),
                              const SizedBox(height: 6),
                              Text(
                                provider.productSearchError ??
                                    'Failed to load products',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMid),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () =>
                                    provider.searchProductsOnline(
                                        query: productSearchCtrl.text),
                                child: const Text(
                                  'Tap to retry',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                            : allProducts.isEmpty
                            ? const SizedBox.shrink()
                            : ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(8)),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: allProducts.length,
                            separatorBuilder: (_, _) =>
                            const Divider(
                                height: 1,
                                color: AppColors.border),
                            itemBuilder: (_, idx) {
                              final p = allProducts[idx];
                              final isSelected =
                                  workItem.product?.id == p.id;
                              return InkWell(
                                onTap: () {
                                  _onProductSelected(workItem, p);
                                  productSearchCtrl.text = p.name;
                                  productFocusNode.unfocus();
                                  provider.clearProductSearch();
                                  setSheetState(
                                          () => showDropdown = false);
                                  rebuild();
                                },
                                child: Container(
                                  color: isSelected
                                      ? AppColors.primaryLight
                                      .withOpacity(0.15)
                                      : const Color(0xFFEEF0F3),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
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
                                              overflow:
                                              TextOverflow.ellipsis,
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
                                            const SizedBox(height: 3),
                                            Text(
                                              'Rs. ${p.basePrice.toStringAsFixed(2)}  •  Stock: ${p.stock}',
                                              style: const TextStyle(
                                                  fontSize: 10.5,
                                                  color: AppColors.textMid),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(Icons.check_rounded,
                                            size: 16,
                                            color: AppColors.primaryLight),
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

          Widget lbl(String t, {Widget? trailing}) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                Text(t,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMid)),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  Flexible(child: trailing),
                ],
              ],
            ),
          );

          Widget tf(TextEditingController c, String hint,
              {TextInputType kb = TextInputType.text}) =>
              TextField(
                controller: c,
                keyboardType: kb,
                onChanged: (_) => rebuild(),
                style: const TextStyle(
                    fontSize: 13.5, color: AppColors.textDark),
                decoration: _dec(hint),
              );

          final keyboardHeight =
              MediaQuery.of(sheetCtx).viewInsets.bottom;

          return WillPopScope(
            onWillPop: () async {
              if (!isEdit) workItem.dispose();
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
                      maxHeight:
                      MediaQuery.of(sheetCtx).size.height * 0.92,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF4F6F9),
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(20)),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                              16, 14, 16, 14),
                          child: Row(
                            children: [
                              Text(
                                isEdit ? 'Edit Item' : 'Add Item',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () {
                                  if (!isEdit) workItem.dispose();
                                  Navigator.pop(sheetCtx);
                                },
                                child: const Icon(Icons.close_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                lbl('Product'),
                                productField(),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          lbl('Price (Rs.)',
                                              trailing:
                                              workItem.product != null
                                                  ? _prevPriceBadge(
                                                  workItem)
                                                  : null),
                                          tf(
                                            workItem.priceCtrl,
                                            '0.00',
                                            kb: const TextInputType
                                                .numberWithOptions(
                                                decimal: true),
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
                                          lbl('Quantity',
                                              trailing:
                                              workItem.product != null
                                                  ? _stockBadge(
                                                  workItem
                                                      .product!
                                                      .stock)
                                                  : null),
                                          tf(
                                            workItem.qtyCtrl,
                                            '1',
                                            kb: const TextInputType
                                                .numberWithOptions(
                                                decimal: true),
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
                                              BorderRadius.circular(
                                                  8),
                                              border: Border.all(
                                                  color: AppColors.border),
                                            ),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 72,
                                                  child:
                                                  DropdownButtonFormField<
                                                      String>(
                                                    value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == workItem.discType || o['value'] == workItem.discType))
                                                        ? (_discountOptions.firstWhere((o) => o['label'] == workItem.discType || o['value'] == workItem.discType, orElse: () => _discountOptions.first)['label'])
                                                        : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : workItem.discType),
                                                    isExpanded: true,
                                                    onChanged: (v) {
                                                      workItem.discType =
                                                      v!;
                                                      rebuild();
                                                    },
                                                    icon: const Icon(
                                                        Icons
                                                            .arrow_drop_down_rounded,
                                                        size: 16,
                                                        color: AppColors
                                                            .textMid),
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        color: AppColors
                                                            .textDark),
                                                    decoration:
                                                    const InputDecoration(
                                                      contentPadding:
                                                      EdgeInsets
                                                          .symmetric(
                                                          horizontal:
                                                          10,
                                                          vertical:
                                                          12),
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
                                                            : ['Rs.', '%'])
                                                        .map((e) =>
                                                        DropdownMenuItem(
                                                            value: e,
                                                            child: Text(
                                                                e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                                        .toList(),
                                                  ),
                                                ),
                                                Container(
                                                    width: 1,
                                                    height: 38,
                                                    color: AppColors.border),
                                                Expanded(
                                                  child: TextField(
                                                    controller:
                                                    workItem.discCtrl,
                                                    keyboardType: const TextInputType
                                                        .numberWithOptions(
                                                        decimal: true),
                                                    onChanged: (_) =>
                                                        rebuild(),
                                                    style: const TextStyle(
                                                        fontSize: 13.5,
                                                        color: AppColors
                                                            .textDark),
                                                    decoration:
                                                    const InputDecoration(
                                                      hintText: '0',
                                                      hintStyle: TextStyle(
                                                          color: AppColors
                                                              .textLight,
                                                          fontSize: 13),
                                                      contentPadding:
                                                      EdgeInsets
                                                          .symmetric(
                                                          horizontal:
                                                          10,
                                                          vertical:
                                                          12),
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
                                                Icons
                                                    .keyboard_arrow_down_rounded,
                                                size: 18,
                                                color: AppColors.textMid),
                                            style: const TextStyle(
                                                fontSize: 13.5,
                                                color: AppColors.textDark),
                                            decoration: _dec(''),
                                            items: [
                                              '0',
                                              '5',
                                              '12',
                                              '18',
                                              '28'
                                            ]
                                                .map((e) => DropdownMenuItem(
                                                value: e,
                                                child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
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
                                            horizontal: 10, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF4F6F9),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                          border: Border.all(
                                              color: AppColors.border),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            const Text('Tax Amt',
                                                style: TextStyle(
                                                    fontSize: 10.5,
                                                    color:
                                                    AppColors.textMid)),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Rs. ${workItem.taxAmt.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textMid),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withOpacity(0.06),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                          border: Border.all(
                                              color: AppColors.primary
                                                  .withOpacity(0.18)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            const Text('Total',
                                                style: TextStyle(
                                                    fontSize: 10.5,
                                                    color:
                                                    AppColors.textMid)),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Rs. ${workItem.total.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.primary),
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
                                        setState(
                                                () => _items.add(workItem));
                                      } else {
                                        setState(() {});
                                      }
                                      Navigator.pop(sheetCtx);
                                    },
                                    icon: const Icon(Icons.check_rounded,
                                        size: 18),
                                    label: Text(
                                      isEdit ? 'Update Item' : 'Save Item',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                      AppColors.primaryLight,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(
                                          double.infinity, 50),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(12)),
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

  // ── Tab bar ────────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final r = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: sw * 0.035, vertical: sh * 0.005),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color:
                  _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(r),
                    bottomLeft: Radius.circular(r),
                  ),
                  border: Border.all(
                      color: _tab == 1
                          ? AppColors.primaryLight
                          : AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.list_alt_rounded,
                        size: sw * 0.038,
                        color: _tab == 1
                            ? Colors.white
                            : AppColors.textMid),
                    SizedBox(width: sw * 0.015),
                    Text('VIEW LIST',
                        style: TextStyle(
                            fontSize: sw * 0.030,
                            fontWeight: FontWeight.w700,
                            color: _tab == 1
                                ? Colors.white
                                : AppColors.textMid)),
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
                  color:
                  _tab == 0 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(r),
                    bottomRight: Radius.circular(r),
                  ),
                  border: Border.all(
                      color: _tab == 0
                          ? AppColors.primaryLight
                          : AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_rounded,
                        size: sw * 0.038,
                        color: _tab == 0
                            ? Colors.white
                            : AppColors.textMid),
                    SizedBox(width: sw * 0.015),
                    Text('ADD NEW',
                        style: TextStyle(
                            fontSize: sw * 0.030,
                            fontWeight: FontWeight.w700,
                            color: _tab == 0
                                ? Colors.white
                                : AppColors.textMid)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _soNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(
          left: sw * 0.035, right: sw * 0.035, bottom: sh * 0.008),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: sw * 0.030, vertical: sh * 0.008),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(sw * 0.010),
              border:
              Border.all(color: AppColors.primary.withOpacity(0.15)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tag_rounded,
                    size: sw * 0.035, color: AppColors.primaryLight),
                SizedBox(width: sw * 0.015),
                Text(
                  'Sales Order No: ',
                  style: TextStyle(
                      fontSize: sw * 0.031,
                      color: AppColors.textMid,
                      fontWeight: FontWeight.w500),
                ),
                Text(
                  _soLabel,
                  style: TextStyle(
                      fontSize: sw * 0.033,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── ADD NEW body ───────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _accordion(
          'Tax Settings',
          0,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Tax Type'),
                    Consumer<TaxTypeProvider>(
                      builder: (context, provider, child) {
                        final opts = provider.taxTypeNames.isNotEmpty
                            ? provider.taxTypeNames
                            : ['CGST/SGST', 'IGST'];
                        if (!opts.contains(_taxType)) {
                          _taxType = opts.first;
                        }
                        return _dd(_taxType, opts,
                                (v) => _updateTaxType(v!));
                      },
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Tax Mode'),
                    Consumer<TaxTypeProvider>(
                      builder: (context, provider, child) {
                        final opts = provider.taxModeNames.isNotEmpty
                            ? provider.taxModeNames
                            : ['Include Tax', 'Exclude Tax'];
                        if (!opts.contains(_taxMode)) {
                          final matched = opts.firstWhere(
                                (opt) =>
                            opt.replaceAll(' ', '') ==
                                _taxMode.replaceAll(' ', ''),
                            orElse: () => opts.first,
                          );
                          _taxMode = matched;
                        }
                        return _dd(_taxMode, opts,
                                (v) => _updateTaxMode(v!));
                      },
                    ),
                  ],
                ),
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
              _tf(_customerPhone, 'Phone number',
                  kb: TextInputType.phone),
              const SizedBox(height: 10),
              _lbl('Address'),
              _tf(_customerAddress, 'Address', lines: 2),
            ],
          ),
        ),
        _accordion(
          'Order Info',
          2,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Order Date'),
                    _dateFld(_orderDate, false)
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Due Date'),
                    _dateFld(_dueDate, true)
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _lbl('Reference No'),
              _tf(_reference, 'e.g. PO-001'),
            ],
          ),
        ),
        // _accordion(
        //   'Additional',
        //   3,
        //   Column(
        //     crossAxisAlignment: CrossAxisAlignment.start,
        //     children: [
        //       Row(
        //         children: [
        //           const Text('Dispatch Location',
        //               style: TextStyle(
        //                   fontSize: 13, color: AppColors.textDark)),
        //           const Spacer(),
        //           Switch.adaptive(
        //             value: _showDispatch,
        //             onChanged: (v) =>
        //                 setState(() => _showDispatch = v),
        //             activeColor: AppColors.primaryLight,
        //           ),
        //         ],
        //       ),
        //       if (_showDispatch) ...[
        //         const SizedBox(height: 8),
        //         _tf(_dispatchLoc, 'Dispatch location'),
        //       ],
        //       Row(
        //         children: [
        //           const Text('Ship To Location',
        //               style: TextStyle(
        //                   fontSize: 13, color: AppColors.textDark)),
        //           const Spacer(),
        //           Switch.adaptive(
        //             value: _showShipTo,
        //             onChanged: (v) => setState(() => _showShipTo = v),
        //             activeColor: AppColors.primaryLight,
        //           ),
        //         ],
        //       ),
        //       if (_showShipTo) ...[
        //         const SizedBox(height: 8),
        //         _tf(_shipToLoc, 'Ship to location'),
        //       ],
        //       Row(
        //         children: [
        //           const Text('Vehicle Details',
        //               style: TextStyle(
        //                   fontSize: 13, color: AppColors.textDark)),
        //           const Spacer(),
        //           Switch.adaptive(
        //             value: _showVehicle,
        //             onChanged: (v) =>
        //                 setState(() => _showVehicle = v),
        //             activeColor: AppColors.primaryLight,
        //           ),
        //         ],
        //       ),
        //       if (_showVehicle) ...[
        //         const SizedBox(height: 10),
        //         _row2(
        //           Column(
        //             crossAxisAlignment: CrossAxisAlignment.start,
        //             children: [
        //               _lbl('Vehicle No'),
        //               _tf(_vehicleNo, 'e.g. TN01AB1234'),
        //             ],
        //           ),
        //           Column(
        //             crossAxisAlignment: CrossAxisAlignment.start,
        //             children: [
        //               _lbl('Vehicle Type'),
        //               _dd(
        //                   _vehicleType,
        //                   ['Own', 'Hired', 'Other'],
        //                       (v) =>
        //                       setState(() => _vehicleType = v!)),
        //             ],
        //           ),
        //         ),
        //       ],
        //     ],
        //   ),
        // ),
        _accordion(
          'Order Items',
          4,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _showItemFormSheet(),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color:
                    AppColors.primaryLight.withOpacity(0.06),
                    border: Border.all(color: AppColors.primaryLight),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_rounded,
                          size: 17, color: AppColors.primaryLight),
                      SizedBox(width: 6),
                      Text('Add Item',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryLight)),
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

                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color:
                        AppColors.primary.withOpacity(0.12)),
                  ),
                  child: Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Grand Total',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMid)),
                      Flexible(
                        child: Text(
                          'Rs. ${_grandTotal.toStringAsFixed(2)}',
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        if (_items.any((i) => i.product != null)) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _row2(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Discount (₹)'),
                _tf(_discount, '0.00', kb: const TextInputType.numberWithOptions(decimal: true), onChange: () => setState(() {})),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Round'),
                _tf(_round, '0', kb: const TextInputType.numberWithOptions(signed: true, decimal: true), onChange: () => setState(() {})),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Consumer<TaxTypeProvider>(
          builder: (context, provider, child) {
            return SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: provider.isSaving
                    ? null
                    : () async {
                  if (_selectedCustomer == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                        Text('Please select a customer'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  final validItems = _items
                      .where((i) => i.product != null)
                      .toList();
                  if (validItems.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Please add at least one item'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final date =
                      '${_orderDate.day.toString().padLeft(2, '0')}-${_orderDate.month.toString().padLeft(2, '0')}-${_orderDate.year}';
                  final dueDate =
                      '${_dueDate.day.toString().padLeft(2, '0')}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.year}';
                  final discountTotal = validItems.fold(
                      0.0, (s, i) => s + i.discAmt);
                  final taxTotal = validItems.fold(
                      0.0, (s, i) => s + i.taxAmt);
                  final itemsData = validItems
                      .map((i) {
                    // For CGST/SGST split half-half; for IGST full tax
                    final isCgstSgst = i.taxType.toLowerCase().contains('cgst') ||
                        i.taxType.toLowerCase().contains('local') ||
                        i.taxType == '1';
                    final cgst = isCgstSgst
                        ? double.parse((i.taxableSubTotal * (i.taxPct / 2) / 100).toStringAsFixed(2))
                        : 0.0;
                    final sgst = cgst;
                    final igst = isCgstSgst
                        ? 0.0
                        : double.parse((i.taxableSubTotal * i.taxPct / 100).toStringAsFixed(2));
                    return {
                      "pid"          : i.product!.id.toString(),
                      "pname"        : i.product!.name,
                      "qty"          : i.qty.toStringAsFixed(0),
                      "dis"          : i.disc.toStringAsFixed(2),
                      "disc"         : i.discAmt.toStringAsFixed(2),
                      "tax"          : i.taxAmt.toStringAsFixed(2),
                      "price"        : i.price.toStringAsFixed(2),
                      "tax_per"      : i.taxPct.toStringAsFixed(2),
                      "taxable"      : i.taxableSubTotal.toStringAsFixed(2),
                      "total"        : i.total.toStringAsFixed(2),
                      "totalaftertax": i.total.toStringAsFixed(2),
                      "cgst"         : cgst.toStringAsFixed(2),
                      "sgst"         : sgst.toStringAsFixed(2),
                      "igst"         : igst.toStringAsFixed(2),
                    };
                  }).toList();

                  final res = await provider.saveSalesOrder(
                    cusId: _selectedCustomer!.id,
                    name: _customerSearchCtrl.text.trim(),
                    mobile: _customerPhone.text.trim(),
                    address: _customerAddress.text.trim(),
                    date: date,
                    dueDate: dueDate,
                    reference: _reference.text,
                    discount: _discount.text.trim().isEmpty ? '0' : _discount.text.trim(),
                    totalAfterTax: _grandTotal.toStringAsFixed(2),
                    taxTotal: taxTotal.toStringAsFixed(2),
                    dispatchLoc: _dispatchLoc.text,
                    shipLoc: _shipToLoc.text,
                    vNo: _vehicleNo.text,
                    vType: _vehicleType,
                    taxTypeName: _taxType,
                    taxModeName: _taxMode,
                    round: _round.text.trim().isEmpty ? '0' : _round.text.trim(),
                    items: itemsData,
                  );

                  if (!context.mounted) return;

                  if (res.success) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(
                      content: Text(res.message),
                      backgroundColor: Colors.green,
                    ));
                    setState(() {
                      _selectedCustomer = null;
                      _customerSearchCtrl.clear();
                      _reference.clear();
                      _dispatchLoc.clear();
                      _shipToLoc.clear();
                      _vehicleNo.clear();
                      _items.clear();
                      _items.add(OrderItem());
                    });
                    provider.fetchSalesOrdersByAppUid();
                  } else {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(
                      content: Text(res.message),
                      backgroundColor: Colors.red,
                    ));
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: provider.isSaving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
                    : const Text('Save Order',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
      ],
    ),
  );

  // ── VIEW LIST body ─────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final provider = context.watch<TaxTypeProvider>();

    if (provider.salesOrdersLoading) {
      return const Center(
          child: CircularProgressIndicator(
              color: AppColors.primaryLight));
    }

    if (provider.salesOrdersError != null &&
        provider.salesOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 42, color: AppColors.textLight),
            const SizedBox(height: 10),
            Text(provider.salesOrdersError!,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textMid)),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => provider.fetchSalesOrdersByAppUid(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryLight),
            ),
          ],
        ),
      );
    }

    // ── Map SalesOrderListModel → SalesOrderRecord (all fields) ──────────────
    // Recalculate totals on-the-fly — DB-stored values may be wrong
    final mapped = provider.salesOrders.map((o) {
      final isIncTax = o.taxMode == '1' || o.taxMode.toLowerCase().contains('include');
      final isCgst   = o.taxType == '1' || o.taxType.toLowerCase().contains('cgst') ||
                        o.taxType.toLowerCase().contains('local');
      final calcGrandTotal = o.items.fold<double>(
        0.0, (s, it) => s + it.calcTotal(isIncludeTax: isIncTax, isCgstSgst: isCgst)) - o.discount + o.round;
      final calcTaxTotal = o.items.fold<double>(
        0.0, (s, it) => s + it.calcTaxAmt(isIncludeTax: isIncTax, isCgstSgst: isCgst));
      final calcDiscount = o.items.fold<double>(0.0, (s, it) => s + it.disc) + o.discount;

      return SalesOrderRecord(
        id: o.id,
        orderNo: 'SO-${o.id.toString().padLeft(4, '0')}',
        customerName: o.cusName.isNotEmpty
            ? o.cusName
            : (o.cusId.isNotEmpty ? 'Customer #${o.cusId}' : 'Unknown'),
        phone: o.cusPhone,
        date: o.date,
        dueDate: o.dueDate,
        reference: o.reference.isNotEmpty ? o.reference : '-',
        total: calcGrandTotal,
        discount: calcDiscount,
        taxTotal: calcTaxTotal,
        round: o.round,
        address: o.cusAddress,
        cusId: o.cusId,
        taxType: o.taxType,
        taxMode: o.taxMode,
        dispatchLoc: '',   // API type 70 doesn't return these; kept empty
        shipLoc: '',
        vehicleNo: '',
        vehicleType: '',
        items: o.items,
        printUrl: o.printUrl,
      );
    }).toList();

    List<SalesOrderRecord> list = mapped.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where((o) =>
      o.customerName.toLowerCase().contains(q) ||
          o.orderNo.toLowerCase().contains(q) ||
          o.phone.contains(q) ||
          o.reference.toLowerCase().contains(q))
          .toList();
    }

    return Column(
      key: const ValueKey('viewList'),
      children: [
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: sh * 0.045,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius:
                    BorderRadius.circular(sw * 0.022),
                    border: Border.all(color: AppColors.border),
                  ),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(
                        fontSize: sw * 0.033,
                        color: AppColors.textDark),
                    decoration: InputDecoration(
                      hintText: 'Search name, order no, phone...',
                      hintStyle: TextStyle(
                          color: AppColors.textLight,
                          fontSize: sw * 0.030),
                      prefixIcon: Icon(Icons.search_rounded,
                          size: sw * 0.042,
                          color: AppColors.textLight),
                      suffixIcon: _query.isNotEmpty
                          ? GestureDetector(
                        onTap: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                        }),
                        child: Icon(Icons.close_rounded,
                            size: sw * 0.038,
                            color: AppColors.textLight),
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
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => provider.fetchSalesOrdersByAppUid(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                    AppColors.primaryLight.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.primaryLight
                            .withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.refresh_rounded,
                      size: 20, color: AppColors.primaryLight),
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
                      provider.fetchSalesOrdersByAppUid();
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
                      provider.fetchSalesOrdersByAppUid();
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
              sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            children: [
              Text(
                '${list.length} order${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                    fontSize: sw * 0.030,
                    color: AppColors.textLight),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Expanded(
          child: list.isEmpty
              ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.receipt_long_outlined,
                    size: 48,
                    color:
                    AppColors.textLight.withOpacity(0.5)),
                const SizedBox(height: 12),
                Text('No orders found',
                    style: TextStyle(
                        fontSize: sw * 0.034,
                        color: AppColors.textLight)),
                const SizedBox(height: 8),
                if (provider.salesOrders.isEmpty)
                  TextButton.icon(
                    onPressed: () =>
                        provider.fetchSalesOrdersByAppUid(),
                    icon: const Icon(Icons.refresh_rounded,
                        size: 16),
                    label: const Text('Retry'),
                    style: TextButton.styleFrom(
                        foregroundColor:
                        AppColors.primaryLight),
                  ),
              ],
            ),
          )
              : ListView.separated(
            padding: EdgeInsets.fromLTRB(sw * 0.035,
                sh * 0.015, sw * 0.035, sh * 0.020),
            itemCount: list.length,
            separatorBuilder: (_, _) =>
                SizedBox(height: sh * 0.012),
            itemBuilder: (_, i) => _SalesOrderCard(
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
            if (_tab == 0) _soNumberRow(),
            const Divider(
                height: 0, thickness: 1, color: AppColors.border),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                layoutBuilder: (currentChild, previousChildren) =>
                    Stack(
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

// ─────────────────────────────────────────────────────────────────────────────
//  SALES ORDER CARD
// ─────────────────────────────────────────────────────────────────────────────
class _SalesOrderCard extends StatelessWidget {
  final SalesOrderRecord record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;

  const _SalesOrderCard({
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
    return colors[(record.id - 1) % colors.length];
  }

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(0).split('.');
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
    return 'Rs. $result';
  }

  String _fmtDate(String d) {
    if (d.isEmpty || d == 'null') return '—';
    try {
      final parts = d.split('-');
      if (parts.length == 3) return '${parts[2]}-${parts[1]}-${parts[0]}';
    } catch (_) {}
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final radius = sw * 0.030;

    // Dynamically calculate grandTotal for card list based on isIncludeTax
    final isIncTax = record.taxMode == '1' || record.taxMode.toLowerCase().contains('include');
    final isCgstSgst = record.taxType == '1' || record.taxType.toLowerCase().contains('cgst') ||
        record.taxType.toLowerCase().contains('local');
    final calcGrandTotal = record.total;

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
                // Accent bar (Full height)
                Container(
                  width: sw * 0.012,
                  color: _barColor,
                ),
                SizedBox(width: sw * 0.030),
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
                      // Order No + Mobile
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
                          if (record.phone.isNotEmpty && record.phone != 'null')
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
                      // Ref + Date
                      Wrap(
                        spacing: sw * 0.012,
                        children: [
                          if (record.reference.isNotEmpty && record.reference != 'null')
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
                                  _fmtDate(record.date),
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
              // Right side — total + due date + chevron
              Padding(
                padding: EdgeInsets.only(right: sw * 0.030),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _fmtAmt(calcGrandTotal),
                      style: TextStyle(
                        fontSize: sw * 0.036,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    if (record.dueDate.isNotEmpty && record.dueDate != '—' && record.dueDate != 'null') ...[
                      SizedBox(height: sh * 0.004),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.010,
                          vertical: sw * 0.005,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(sw * 0.012),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: sw * 0.026,
                              color: AppColors.yellow.withOpacity(0.9),
                            ),
                            SizedBox(width: sw * 0.005),
                            Text(
                              _fmtDate(record.dueDate),
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                fontWeight: FontWeight.w600,
                                color: AppColors.yellow.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: sh * 0.004),
                    Row(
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
                  ],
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

// ─────────────────────────────────────────────────────────────────────────────
//  SALES ORDER DETAIL SHEET  — all ADD NEW fields shown
// ─────────────────────────────────────────────────────────────────────────────
class _SalesOrderDetailSheet extends StatelessWidget {
  final SalesOrderRecord record;
  const _SalesOrderDetailSheet({required this.record});

  // ── Helpers ─────────────────────────────────────────────────────────────────
  Widget _sectionHeader(String label, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.10),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 14, color: AppColors.primaryLight),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textMid,
            letterSpacing: 1.0,
          ),
        ),
      ],
    ),
  );

  Widget _infoBox(List<_InfoRow> rows) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          _buildInfoRow(rows[i]),
        ],
      ],
    ),
  );

  Widget _buildInfoRow(_InfoRow r) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            r.label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMid),
          ),
        ),
        Expanded(
          child: Text(
            r.value.isEmpty ? '—' : r.value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: r.accent ? AppColors.primaryLight : AppColors.textDark,
            ),
          ),
        ),
      ],
    ),
  );

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(2).split('.');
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
    return '$result.${parts[1]}';
  }

  Color get _headerColor {
    const colors = [
      Color(0xFF185FA5),
    ];
    return colors[(record.id - 1) % colors.length];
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
              Text(label,
                  style: TextStyle(
                      fontSize: sw * 0.031,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ],
          ),
        ),
      ),
    );
  }

  // ── Item card for detail view ──────────────────────────────────────────────
  Widget _itemCard(int idx, SalesOrderItemModel item) {
    // ── Recalculate on-the-fly (DB-stored tax/total may be wrong for old orders)
    final isIncludeTax = record.taxMode == '1' || record.taxMode.toLowerCase().contains('include');
    final isCgstSgst = record.taxType == '1' || record.taxType.toLowerCase().contains('cgst') ||
        record.taxType.toLowerCase().contains('local');
    final calcTax   = item.calcTaxAmt(isIncludeTax: isIncludeTax, isCgstSgst: isCgstSgst);
    final calcTotal = item.calcTotal(isIncludeTax: isIncludeTax, isCgstSgst: isCgstSgst);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── header ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(12)),
              border:
              const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '$idx',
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
                    item.pname,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'Rs. ${_fmtAmt(calcTotal)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          // ── 2-column grid ──
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                    child: _gridCell(
                        'Price', 'Rs. ${item.price.toStringAsFixed(2)}')),
                const VerticalDivider(
                    width: 1, thickness: 1, color: AppColors.border),
                Expanded(
                    child: _gridCell('Qty', item.qty.toStringAsFixed(0))),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                    child: _gridCell(
                        'Discount',
                        item.disc > 0
                            ? 'Rs. ${item.disc.toStringAsFixed(2)}'
                            : '—')),
                const VerticalDivider(
                    width: 1, thickness: 1, color: AppColors.border),
                Expanded(
                    child: _gridCell(
                        'Tax', '${item.taxPer.toStringAsFixed(0)}%')),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tax Amount',
                        style:
                        TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                    const SizedBox(height: 2),
                    Text('Rs. ${calcTax.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMid)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Item Total',
                        style:
                        TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                    const SizedBox(height: 2),
                    Text('Rs. ${calcTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
            const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark)),
      ],
    ),
  );

  // ── Summary row widget ─────────────────────────────────────────────────────
  Widget _summaryRow(String label, String value,
      {bool isTotal = false, bool accent = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: isTotal ? 13.5 : 12.5,
                    fontWeight:
                    isTotal ? FontWeight.w700 : FontWeight.w500,
                    color: isTotal ? AppColors.textDark : AppColors.textMid)),
            Text(value,
                style: TextStyle(
                    fontSize: isTotal ? 18 : 13,
                    fontWeight:
                    isTotal ? FontWeight.w800 : FontWeight.w600,
                    color: isTotal
                        ? AppColors.primary
                        : (accent
                        ? AppColors.red
                        : AppColors.textDark))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final hasItems = record.items.isNotEmpty;
    // ignore: unused_local_variable (reserved for future conditional rendering)
    final hasTaxSettings =
        record.taxType.isNotEmpty || record.taxMode.isNotEmpty;
    final hasAdditional = record.dispatchLoc.isNotEmpty ||
        record.shipLoc.isNotEmpty ||
        record.vehicleNo.isNotEmpty;

    // ── Recalculate totals on-the-fly (DB-stored values may be wrong for old orders)
    final isIncTax = record.taxMode == '1' || record.taxMode.toLowerCase().contains('include');
    final isCgstSgst = record.taxType == '1' || record.taxType.toLowerCase().contains('cgst') ||
        record.taxType.toLowerCase().contains('local');
    final calcGrandTotal = record.total;
    final calcTaxTotal = record.taxTotal;

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      maxChildSize: 0.96,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Coloured header ────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: _headerColor,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(2)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('#${record.id}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(record.customerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                              const SizedBox(height: 2),
                              Text(record.orderNo,
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      color:
                                      Colors.white.withOpacity(0.75))),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Rs. ${_fmtAmt(calcGrandTotal)}',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color:
                                  Colors.white.withOpacity(0.20),
                                  borderRadius:
                                  BorderRadius.circular(5)),
                              child: Text(
                                record.reference == '-'
                                    ? 'No Ref'
                                    : record.reference,
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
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

            // ── Scrollable body ────────────────────────────────────────────
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children: [

                  // ── 2. CUSTOMER DETAILS ───────────────────────────────────
                  _sectionHeader('CUSTOMER DETAILS', Icons.person_outline_rounded),
                  _infoBox([
                    _InfoRow('Customer ID',
                        '#${record.cusId.isNotEmpty ? record.cusId : record.id}',
                        accent: true),
                    _InfoRow('Customer Name', record.customerName),
                    if (record.phone.isNotEmpty)
                      _InfoRow('Phone Number', record.phone, accent: true),
                    if (record.address.isNotEmpty)
                      _InfoRow('Address', record.address),
                  ]),

                  // ── 3. ORDER INFO ─────────────────────────────────────────
                  _sectionHeader('ORDER INFO', Icons.info_outline_rounded),
                  _infoBox([
                    _InfoRow('Order No', record.orderNo, accent: true),
                    _InfoRow('Order Date', record.date),
                    if (record.dueDate.isNotEmpty)
                      _InfoRow('Due Date', record.dueDate),
                    _InfoRow('Reference', record.reference),
                  ]),

                  // ── 4. ADDITIONAL ─────────────────────────────────────────
                  if (hasAdditional) ...[
                    _sectionHeader('ADDITIONAL', Icons.tune_rounded),
                    _infoBox([
                      if (record.dispatchLoc.isNotEmpty)
                        _InfoRow('Dispatch Location', record.dispatchLoc),
                      if (record.shipLoc.isNotEmpty)
                        _InfoRow('Ship To Location', record.shipLoc),
                      if (record.vehicleNo.isNotEmpty)
                        _InfoRow('Vehicle No', record.vehicleNo),
                      if (record.vehicleType.isNotEmpty)
                        _InfoRow('Vehicle Type', record.vehicleType),
                    ]),
                  ],

                  // ── 5. ORDER ITEMS ────────────────────────────────────────
                  _sectionHeader(
                      'ORDER ITEMS (${record.items.length})',
                      Icons.shopping_cart_outlined),
                  if (!hasItems)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Text('No item details available',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textMid)),
                      ),
                    )
                  else
                    ...record.items.asMap().entries.map(
                          (e) => _itemCard(e.key + 1, e.value),
                    ),

                  // ── 6. SUMMARY / TOTALS ────────────────────────────────────
                  _sectionHeader('ORDER SUMMARY', Icons.summarize_outlined),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        if (record.discount > 0) ...[
                          _summaryRow(
                              'Discount',
                              '- Rs. ${_fmtAmt(record.discount)}',
                              accent: true),
                          const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.border),
                        ],
                        if (calcTaxTotal > 0) ...[
                          _summaryRow(
                              'Tax Total',
                              'Rs. ${_fmtAmt(calcTaxTotal)}'),
                          const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.border),
                        ],
                        if (record.round != 0) ...[
                          _summaryRow(
                              'Round',
                              '${record.round > 0 ? '+' : '-'} Rs. ${_fmtAmt(record.round.abs())}'),
                          const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.border),
                        ],
                        _summaryRow(
                            'Grand Total',
                            'Rs. ${_fmtAmt(calcGrandTotal)}',
                            isTotal: true),
                      ],
                    ),
                  ),

                  // ── 7. ACTION BUTTONS ──────────────────────────────────────
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _actionButton(
                        context: context,
                        icon: Icons.download_rounded,
                        label: 'Download',
                        color: AppColors.primaryLight,
                        bgColor: const Color(0xFFE3F2FD),
                        onTap: () => _downloadAndOpenOrder(context, record),
                      ),
                      const SizedBox(width: 12),
                      _actionButton(
                        context: context,
                        icon: Icons.share_rounded,
                        label: 'Share',
                        color: Colors.white,
                        bgColor: AppColors.primaryLight,
                        onTap: () => _shareOrder(context, record),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _shareOrder(BuildContext context, SalesOrderRecord record) {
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
      'Sales Order No: ${record.orderNo}\nView details here: ${record.printUrl}',
      subject: 'Sales Order ${record.orderNo}',
    );
  }

  void _downloadAndOpenOrder(BuildContext context, SalesOrderRecord record) {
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

// ─────────────────────────────────────────────────────────────────────────────
//  Helper data class for info rows
// ─────────────────────────────────────────────────────────────────────────────
class _InfoRow {
  final String label;
  final String value;
  final bool accent;
  const _InfoRow(this.label, this.value, {this.accent = false});
}