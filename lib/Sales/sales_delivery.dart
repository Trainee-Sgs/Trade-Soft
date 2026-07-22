import 'dart:async';

import '../Services/http_service.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Provider/sales_delivery_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';
import 'package:trade_soft/shared_preference.dart';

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

class LocationData {
  final String id;
  final String name;

  LocationData({required this.id, required this.name});

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

// ── Delivery Item Model ───────────────────────────────────────────────────────
class DeliveryItem {
  ProductModel? product;
  final priceCtrl = TextEditingController();
  final discCtrl = TextEditingController(text: '0');
  final qtyCtrl = TextEditingController(text: '1');
  final snImeCtrl = TextEditingController();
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
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
    snImeCtrl.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SALES DELIVERY PAGE
// ─────────────────────────────────────────────────────────────────────────────
class SalesDeliveryPage extends StatefulWidget {
  const SalesDeliveryPage({super.key});
  @override
  State<SalesDeliveryPage> createState() => _SalesDeliveryPageState();
}

class _SalesDeliveryPageState extends State<SalesDeliveryPage> {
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

  // Customer
  CustomerModel? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _customerFieldKey = GlobalKey();
  OverlayEntry? _customerOverlay;
  Timer? _searchDebounce;

  final _customerPhone = TextEditingController();
  final _customerAddress = TextEditingController();
  final _reference = TextEditingController();
  final _vehicleNo = TextEditingController();
  final _dispatchLoc = TextEditingController();
  final _shipToLoc = TextEditingController();
  final _transporterName = TextEditingController();
  final _field1 = TextEditingController();
  final _location = TextEditingController();
  final _distance = TextEditingController();
  final _documentNo = TextEditingController();
  final _documentDate = TextEditingController();

  final _discount = TextEditingController(text: '0.00');
  final _round = TextEditingController(text: '0');
  String _itemsDeliveryOn = 'Immediate Delivery On';

  List<LocationData> _locations = [];
  bool _loadingLocations = false;
  String? _selectedLocationId;

  String get _selectedLocationName {
    if (_locations.isEmpty) return 'Main Location';
    if (_selectedLocationId == null) return _locations.first.name;
    return _locations
        .firstWhere((l) => l.id == _selectedLocationId, orElse: () => _locations.first)
        .name;
  }

  String _taxTypeId = '1';
  String _taxModeId = '1';
  String _vehicleType = 'Own';
  DateTime _deliveryDate = DateTime.now();
  DateTime _dueDate = DateTime.now();

  bool _showDispatch = false;
  bool _showShipTo = false;
  bool _showVehicle = false;

  int _sdNumber = 5;
  String get _sdLabel => 'SD-${_sdNumber.toString().padLeft(4, '0')}';

  bool get _isIncludeTax => _taxModeId == '1';
  void _updateTaxMode(String valId) {
    setState(() {
      _taxModeId = valId;
      for (final item in _items) {
        item.isIncludeTax = _isIncludeTax;
      }
    });
  }

  final List<DeliveryItem> _items = [DeliveryItem()];

  double get _grandTotal {
    final itemsSum = _items.fold(0.0, (s, i) => s + i.total);
    final disc = double.tryParse(_discount.text) ?? 0.0;
    final rnd = double.tryParse(_round.text) ?? 0.0;
    return itemsSum - disc + rnd;
  }
  double get _totalTax => _items.fold(0.0, (s, i) => s + i.taxAmt);
  double get _subTotal => _grandTotal - _totalTax;

  final _searchCtrl = TextEditingController();
  String _query = '';

  bool _fetchTriggered = false;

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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_fetchTriggered) {
      _fetchTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final provider = context.read<SalesDeliveryProvider>();
          provider.fetchDeliveries();
          provider.fetchTaxTypes();
          provider.fetchTaxModes();
          _fetchLocations();
        }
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
    _searchDebounce?.cancel();
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    _reference.dispose();
    _vehicleNo.dispose();
    _dispatchLoc.dispose();
    _shipToLoc.dispose();
    _round.dispose();
    _searchCtrl.dispose();
    _transporterName.dispose();
    _field1.dispose();
    _location.dispose();
    _distance.dispose();
    _documentNo.dispose();
    _documentDate.dispose();
    _discount.dispose();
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

  void _showCustomerOverlay() {
    _removeCustomerOverlay();
    final provider = context.read<SalesDeliveryProvider>();
    final results = provider.customerResults;
    if (!provider.customerSearching && results.isEmpty) return;

    _customerOverlay = OverlayEntry(builder: (ctx) {
      final box =
      _customerFieldKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return const SizedBox.shrink();
      final size = box.size;
      final offset = box.localToGlobal(Offset.zero);

      return Stack(children: [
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
                constraints: const BoxConstraints(maxHeight: 260),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: provider.customerSearching
                      ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  )
                      : results.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No customers found',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textLight),
                    ),
                  )
                      : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (_, i) {
                      final c = results[i];
                      final isSelected =
                          _selectedCustomer?.id == c.id;
                      return InkWell(
                        onTap: () {
                          _onCustomerSelected(c);
                          _customerSearchCtrl.text = c.name;
                          _removeCustomerOverlay();
                          _customerFocusNode.unfocus();
                          context
                              .read<SalesDeliveryProvider>()
                              .clearCustomerResults();
                        },
                        child: Container(
                          color: isSelected
                              ? AppColors.primaryLight.withOpacity(0.15)
                              : const Color(0xFFEEF0F3),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.primaryLight
                                        : AppColors.textDark,
                                  )),
                              if (c.mobile.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Row(children: [
                                  const Icon(Icons.phone_outlined,
                                      size: 11, color: AppColors.textMid),
                                  const SizedBox(width: 4),
                                  Text(c.mobile,
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMid)),
                                ]),
                              ],
                              if (c.address.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  c.address
                                      .replaceAll('\r\n', ', ')
                                      .replaceAll('\n', ', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textLight),
                                ),
                              ],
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
      ]);
    });
    Overlay.of(context).insert(_customerOverlay!);
  }

  void _onCustomerSelected(CustomerModel c) {
    _selectedCustomer = c;
    _customerPhone.text = c.mobile;
    _customerAddress.text =
        c.address.replaceAll('\r\n', ', ').replaceAll('\n', ', ');
    setState(() {});
  }

  void _onProductSelected(DeliveryItem item, ProductModel product) {
    item.product = product;
    item.priceCtrl.text = '0';
    item.qtyCtrl.text = '1';
    item.tax = _resolveValidTax(product.tax);
    setState(() {});
  }

  String _resolveValidTax(double tax) {
    const validTaxes = [0.0, 5.0, 12.0, 18.0, 28.0];
    double closest = validTaxes.reduce(
          (a, b) => (a - tax).abs() <= (b - tax).abs() ? a : b,
    );
    return closest.toStringAsFixed(0);
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDate(bool isDue) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? _dueDate : _deliveryDate,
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
      setState(() => isDue ? _dueDate = picked : _deliveryDate = picked);
    }
  }

  void _openApiDetail(SdDeliveryModel model) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SdDetailSheet(model: model),
    );
  }

  List<DeliveryItemData> _buildItemDataList() {
    return _items
        .where((item) => item.product != null)
        .map((item) => DeliveryItemData(
      productId: item.product!.id,
      productName: item.product!.name,
      batch: item.snImeCtrl.text.trim().isNotEmpty
          ? item.snImeCtrl.text.trim()
          : 'N/A',
      batchId: item.snImeCtrl.text.trim().isNotEmpty
          ? item.snImeCtrl.text.trim()
          : '0',
      price: item.price,
      qty: item.qty,
      discountPct: item.discType == '%' ? item.disc : 0.0,
      discAmt: item.discAmt,
      taxPct: item.taxPct,
      taxAmt: item.taxAmt,
      total: item.total,
    ))
        .toList();
  }

  String? _validate() {
    if (_selectedCustomer == null && _customerPhone.text.trim().isEmpty) {
      return 'Please select a customer or enter phone number.';
    }
    final hasItems = _items.any((i) => i.product != null);
    if (!hasItems) return 'Please add at least one delivery item.';
    return null;
  }

  Future<void> _onSaveDelivery() async {
    final error = _validate();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error),
        backgroundColor: AppColors.red,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    final provider = context.read<SalesDeliveryProvider>();
    final success = await provider.saveDelivery(
      customerId: _selectedCustomer?.id ?? '',
      customerName: _selectedCustomer?.name ?? _customerSearchCtrl.text.trim(),
      customerMobile: _selectedCustomer?.mobile ?? _customerPhone.text.trim(),
      customerAddress: _selectedCustomer?.address ?? _customerAddress.text.trim(),
      reference: _reference.text.trim(),
      deliveryDate: _deliveryDate,
      dueDate: _dueDate,
      grandTotal: _grandTotal,
      taxTotal: _totalTax,
      taxTypeId: _taxTypeId,
      taxModeId: _taxModeId,
      items: _buildItemDataList(),
      dispatchLoc: _dispatchLoc.text.trim(),
      shipLoc: _shipToLoc.text.trim(),
      vehicleNo: _vehicleNo.text.trim(),
      vehicleType: _vehicleType,
      discount: _discount.text.trim(),
      mainLocation: _selectedLocationName,
      itemDeliveryOn: _itemsDeliveryOn,
    );
    if (!mounted) return;
    if (success) {
      final result = provider.lastResponse;
      final lastId = result?.lastId;
      if (result != null && result.debugHints.isNotEmpty) {
        final skipped = result.debugHints.length;
        final itemWord = skipped == 1 ? 'item' : 'items';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(lastId != null
              ? 'Delivery #$lastId saved! ($skipped $itemWord skipped by server)'
              : '${result.message} ($skipped $itemWord skipped)'),
          backgroundColor: AppColors.yellow,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(lastId != null
              ? 'Delivery saved! ID: $lastId'
              : result?.message ?? 'Delivery saved successfully!'),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ));
      }
      _removeCustomerOverlay();
      final oldItems = List<DeliveryItem>.from(_items);
      setState(() {
        // ── FIX: Switch to VIEW LIST tab after successful save ──────────────
        _tab = 1;
        _sdNumber++;
        _selectedCustomer = null;
        _customerSearchCtrl.clear();
        _customerPhone.clear();
        _customerAddress.clear();
        _reference.clear();
        _deliveryDate = DateTime.now();
        _dueDate = DateTime.now();
        _taxTypeId = '1';
        _taxModeId = '1';
        _showDispatch = false;
        _showShipTo = false;
        _showVehicle = false;
        _items
          ..clear()
          ..add(DeliveryItem());
      });
      Future.microtask(() {
        for (final item in oldItems) {
          item.dispose();
        }
      });
      provider.resetState();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(provider.errorMessage.isNotEmpty
            ? provider.errorMessage
            : 'Failed to save delivery. Please try again.'),
        backgroundColor: AppColors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ));
    }
  }

  // ── Shared UI Helpers ─────────────────────────────────────────────────────
  Widget _lbl(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(children: [
      Text(t,
          style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMid)),
      if (trailing != null) ...[
        const SizedBox(width: 6),
        Flexible(child: trailing)
      ],
    ]),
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
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.border)),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.border)),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.primaryLight,
            width: 1.5)),
  );

  Widget _tf(TextEditingController c, String hint,
      {TextInputType kb = TextInputType.text, int lines = 1, VoidCallback? onChange}) =>
      TextField(
        controller: c,
        keyboardType: kb,
        maxLines: lines,
        onChanged: onChange != null ? (_) => onChange() : null,
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(hint),
      );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val,
        onChanged: fn,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: AppColors.textMid),
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(''),
        items:
        opts.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))).toList(),
      );

  Widget _dateFld(DateTime dt, bool isDue) => GestureDetector(
    onTap: () => _pickDate(isDue),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border)),
      child: Row(children: [
        const Icon(Icons.calendar_today_rounded,
            size: 14, color: AppColors.textMid),
        const SizedBox(width: 8),
        Text(_fmt(dt),
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textDark)),
      ]),
    ),
  );

  Future<void> _fetchLocations() async {
    if (_loadingLocations) return;
    setState(() => _loadingLocations = true);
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

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final locs = data.map((e) => LocationData.fromJson(e as Map<String, dynamic>)).toList();
          setState(() {
            _locations = locs;
            if (_locations.isNotEmpty) {
              _selectedLocationId = _locations.first.id;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('MAIN LOCATION ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  Widget _mainLocationDropdown() {
    if (_loadingLocations) {
      return Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryLight)),
        ),
      );
    }
    if (_locations.isEmpty) {
      return _dd('Main Location', ['Main Location'], (v) {});
    }
    return _apiDropdown(
      selectedId: _selectedLocationId ?? _locations.first.id,
      items: _locations.map((e) => (id: e.id, name: e.name)).toList(),
      isLoading: _loadingLocations,
      fallback: const [],
      onChanged: (v) => setState(() => _selectedLocationId = v),
    );
  }

  Widget _row2(Widget a, Widget b) => Row(children: [
    Expanded(child: a),
    const SizedBox(width: 12),
    Expanded(child: b),
  ]);

  Widget _apiDropdown({
    required String selectedId,
    required List<({String id, String name})> items,
    required bool isLoading,
    required List<({String id, String name})> fallback,
    required ValueChanged<String> onChanged,
  }) {
    if (isLoading) {
      return Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primaryLight),
          ),
        ),
      );
    }
    final resolvedItems = items.isNotEmpty ? items : fallback;
    final validIds = resolvedItems.map((e) => e.id).toList();
    final effectiveId =
    validIds.contains(selectedId) ? selectedId : validIds.first;
    if (effectiveId != selectedId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onChanged(effectiveId);
      });
    }
    return DropdownButtonFormField<String>(
      initialValue: effectiveId,
      onChanged: (v) => onChanged(v!),
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded,
          size: 18, color: AppColors.textMid),
      style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
      decoration: _dec(''),
      items: resolvedItems
          .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
          .toList(),
    );
  }

  Widget _taxTypeDropdown() => Consumer<SalesDeliveryProvider>(
    builder: (context, provider, _) => _apiDropdown(
      selectedId: _taxTypeId,
      items: provider.taxTypes.map((e) => (id: e.id, name: e.name)).toList(),
      isLoading: provider.taxTypesLoading,
      fallback: const [
        (id: '1', name: 'CGST/SGST'),
        (id: '2', name: 'IGST')
      ],
      onChanged: (v) => setState(() => _taxTypeId = v),
    ),
  );

  Widget _taxModeDropdown() => Consumer<SalesDeliveryProvider>(
    builder: (context, provider, _) => _apiDropdown(
      selectedId: _taxModeId,
      items: provider.taxModes.map((e) => (id: e.id, name: e.name)).toList(),
      isLoading: provider.taxModesLoading,
      fallback: const [
        (id: '1', name: 'Include Tax'),
        (id: '2', name: 'Exclude Tax')
      ],
      onChanged: (v) => _updateTaxMode(v),
    ),
  );

  Widget _customerSearchField() => Consumer<SalesDeliveryProvider>(
    builder: (context, provider, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_customerFocusNode.hasFocus &&
            _customerSearchCtrl.text.trim().isNotEmpty) {
          _showCustomerOverlay();
        }
      });
      return TextField(
        key: _customerFieldKey,
        controller: _customerSearchCtrl,
        focusNode: _customerFocusNode,
        style:
        const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec('Search by name, phone, ID...').copyWith(
          prefixIcon: provider.customerSearching
              ? const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryLight)),
          )
              : const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: Icon(Icons.search_rounded,
                size: 18, color: AppColors.textMid),
          ),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: _customerSearchCtrl.text.isNotEmpty
              ? GestureDetector(
            onTap: () {
              _searchDebounce?.cancel();
              setState(() {
                _selectedCustomer = null;
                _customerSearchCtrl.clear();
                _customerPhone.clear();
                _customerAddress.clear();
              });
              _removeCustomerOverlay();
              _customerFocusNode.unfocus();
              context
                  .read<SalesDeliveryProvider>()
                  .clearCustomerResults();
            },
            child: const Icon(Icons.close_rounded,
                size: 17, color: AppColors.textLight),
          )
              : const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: AppColors.textMid),
        ),
        onChanged: (v) {
          setState(() {});
          _searchDebounce?.cancel();
          if (v.trim().isEmpty) {
            _removeCustomerOverlay();
            context.read<SalesDeliveryProvider>().clearCustomerResults();
            return;
          }
          _showCustomerOverlay();
          _searchDebounce = Timer(const Duration(milliseconds: 400), () {
            context.read<SalesDeliveryProvider>().searchCustomers(v.trim());
          });
        },
      );
    },
  );

  // ── Accordion ─────────────────────────────────────────────────────────────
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
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: 0.3)),
                  const Spacer(),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: AppColors.textMid),
                  ),
                ]),
              ),
            ),
            if (isOpen)
              const Divider(height: 1, thickness: 1, color: AppColors.border),
            if (isOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: body,
              ),
          ]),
    );
  }

  // ── Item Preview Card ──────────────────────────────────────────────────────
  Widget _itemPreviewCard(int i) {
    final item = _items[i];
    if (item.product == null) return const SizedBox.shrink();
    final hasSn = item.snImeCtrl.text.trim().isNotEmpty;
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
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(12)),
            border:
            const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(children: [
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withOpacity(0.12),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text('${i + 1}',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryLight)),
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Text(item.product!.name,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
            if (item.product!.tax > 0)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(4),
                  border:
                  Border.all(color: AppColors.cyan.withOpacity(0.30)),
                ),
                child: Text(
                    '${item.product!.tax.toStringAsFixed(0)}% tax',
                    style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.cyan)),
              ),
          ]),
        ),
        if (hasSn) ...[
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(5),
                  border:
                  Border.all(color: AppColors.cyan.withOpacity(0.30)),
                ),
                child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_rounded,
                          size: 11, color: AppColors.cyan),
                      SizedBox(width: 4),
                      Text('SN/IME/Lot',
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.cyan)),
                    ]),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(item.snImeCtrl.text.trim(),
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis)),
            ]),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
        IntrinsicHeight(
            child: Row(children: [
              Expanded(
                  child: _previewCell(
                      'Price', 'Rs. ${item.price.toStringAsFixed(2)}')),
              const VerticalDivider(
                  width: 1, thickness: 1, color: AppColors.border),
              Expanded(
                  child:
                  _previewCell('Qty', item.qty.toStringAsFixed(0))),
            ])),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
            child: Row(children: [
              Expanded(
                  child: _previewCell(
                      'Discount',
                      item.discAmt > 0
                          ? 'Rs. ${item.discAmt.toStringAsFixed(2)}'
                          : '–')),
              const VerticalDivider(
                  width: 1, thickness: 1, color: AppColors.border),
              Expanded(child: _previewCell('Tax', '${item.tax}%')),
            ])),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tax Amt',
                  style:
                  TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('Rs. ${item.taxAmt.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMid)),
            ]),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Total',
                  style:
                  TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('Rs. ${item.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ]),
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
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        GestureDetector(
          onTap: () => _showItemFormSheet(existingIndex: i),
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: const BoxDecoration(
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(12))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_outlined,
                  size: 14, color: AppColors.primaryLight),
              SizedBox(width: 5),
              Text('Edit',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _previewCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 10.5, color: AppColors.textMid)),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark)),
    ]),
  );

  // ── Add / Edit Item Sheet ──────────────────────────────────────────────────
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit ? _items[existingIndex] : (DeliveryItem()..isIncludeTax = _isIncludeTax);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _ItemFormSheet(
        workItem: workItem,
        isEdit: isEdit,
        discountOptions: _discountOptions,
        onSave: (savedItem) {
          if (!isEdit) {
            setState(() => _items.add(savedItem));
          } else {
            setState(() {});
          }
        },
        onProductSelected: (item, product) {
          _onProductSelected(item, product);
        },
      ),
    );
  }

  // ── Tab Bar ────────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final r = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: sw * 0.035, vertical: sh * 0.005),
      child: Row(children: [
        Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(r),
                      bottomLeft: Radius.circular(r)),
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
                    ]),
              ),
            )),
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
                      bottomRight: Radius.circular(r)),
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
                    ]),
              ),
            )),
      ]),
    );
  }

  Widget _sdNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(
          left: sw * 0.035, right: sw * 0.035, bottom: sh * 0.008),
      child: Row(children: [
        Container(
          padding: EdgeInsets.symmetric(
              horizontal: sw * 0.030, vertical: sh * 0.008),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            borderRadius: BorderRadius.circular(sw * 0.010),
            border:
            Border.all(color: AppColors.primary.withOpacity(0.15)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.local_shipping_outlined,
                size: sw * 0.035, color: AppColors.primaryLight),
            SizedBox(width: sw * 0.015),
            Text('Delivery No: ',
                style: TextStyle(
                    fontSize: sw * 0.031,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500)),
            Text(_sdLabel,
                style: TextStyle(
                    fontSize: sw * 0.033,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4)),
          ]),
        ),
      ]),
    );
  }

  // ── ADD NEW BODY ───────────────────────────────────────────────────────────
  Widget _addNewBody() {
    return Consumer<SalesDeliveryProvider>(
      builder: (context, provider, _) {
        return SingleChildScrollView(
          key: const ValueKey('addNew'),
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                              _taxTypeDropdown(),
                            ]),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _lbl('Tax Mode'),
                              _taxModeDropdown(),
                            ]),
                      ),
                    ])),
            _accordion(
                'Customer Details',
                1,
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('Name *', style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
                          const Spacer(),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const LedgerPage(initialTab: 1, initialCategory: '1', showAppBar: true)),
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
                      _customerSearchField(),
                      const SizedBox(height: 10),
                      _lbl('Phone *'),
                      _tf(_customerPhone, 'Phone number',
                          kb: TextInputType.phone),
                      const SizedBox(height: 10),
                      _lbl('Address'),
                      _tf(_customerAddress, 'Address', lines: 2),
                    ])),
            _accordion(
                'Delivery Info',
                2,
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row2(
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _lbl('Date'),
                              _dateFld(_deliveryDate, false),
                            ]),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _lbl('Due Date'),
                              _dateFld(_dueDate, true),
                            ]),
                      ),
                      const SizedBox(height: 10),
                      _lbl('Reference No (Sales Order)'),
                      _tf(_reference, 'e.g. SO-0001'),
                    ])),
            _accordion(
                'Delivery Items',
                3,
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => _showItemFormSheet(),
                        child: Container(
                          padding:
                          const EdgeInsets.symmetric(vertical: 11),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                              color:
                              AppColors.primaryLight.withOpacity(0.06),
                              border: Border.all(
                                  color: AppColors.primaryLight),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_rounded,
                                    size: 17,
                                    color: AppColors.primaryLight),
                                SizedBox(width: 6),
                                Text('Add Item',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryLight)),
                              ]),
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
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color:
                                  AppColors.primary.withOpacity(0.12))),
                          child: Column(children: [
                            Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Sub Total',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMid)),
                                  Text(
                                      'Rs. ${_subTotal.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMid)),
                                ]),
                            const SizedBox(height: 4),
                            Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Tax',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMid)),
                                  Text(
                                      'Rs. ${_totalTax.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMid)),
                                ]),
                            const Divider(
                                height: 16,
                                thickness: 1,
                                color: AppColors.border),
                            Row(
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
                                              color: AppColors.primary))),
                                ]),
                          ]),
                        ),
                      ],
                    ])),
            _accordion(
                'Additional',
                4,
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row2(
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _lbl('Vehicle No'),
                              _tf(_vehicleNo, 'e.g. TN01AB1234'),
                            ]),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _lbl('Vehicle Type'),
                              _dd(
                                  _vehicleType,
                                  ['Own', 'Hired', 'Other'],
                                      (v) => setState(
                                          () => _vehicleType = v!)),
                            ]),
                      ),
                      const SizedBox(height: 10),
                      _lbl('Dispatch Location'),
                      _tf(_dispatchLoc, 'Dispatch location'),
                      const SizedBox(height: 10),
                      _lbl('Ship To Location'),
                      _tf(_shipToLoc, 'Ship to location'),
                      const SizedBox(height: 10),
                      _lbl('Main Location'),
                      _mainLocationDropdown(),
                      const SizedBox(height: 10),
                      // _row2(
                      //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      //     _lbl('Discount (₹)'),
                      //     _tf(_discount, '0.00', kb: const TextInputType.numberWithOptions(decimal: true), onChange: () => setState(() {})),
                      //   ]),
                      //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      //     _lbl('Round'),
                      //     _tf(_round, '0', kb: const TextInputType.numberWithOptions(signed: true, decimal: true), onChange: () => setState(() {})),
                      //   ]),
                      // ),
                      const SizedBox(height: 10),
                      _row2(
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _lbl('Items Delivery'),
                          DropdownButtonFormField<String>(
                            initialValue: _itemsDeliveryOn,
                            isExpanded: true,
                            onChanged: (v) => setState(() => _itemsDeliveryOn = v!),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
                            style: const TextStyle(fontSize: 13, color: AppColors.textDark),
                            decoration: _dec(''),
                            items: ['Immediate Delivery On', 'Immediate Delivery Off']
                                .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                .toList(),
                          ),
                        ]),
                        const SizedBox.shrink(),
                      ),
                    ])),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: provider.isLoading ? null : _onSaveDelivery,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  AppColors.primaryLight.withOpacity(0.6),
                  disabledForegroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: provider.isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                    AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : const Text('Save Delivery',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
          ]),
        );
      },
    );
  }

  // ── VIEW LIST BODY ─────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Consumer<SalesDeliveryProvider>(
      builder: (context, provider, _) {
        final q = _query.toLowerCase().trim();
        final filteredByDate = provider.deliveries.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
        final list = q.isEmpty
            ? filteredByDate
            : filteredByDate
            .where((d) =>
        d.displayName.toLowerCase().contains(q) ||
            d.id.contains(q) ||
            d.mobile.contains(q) ||
            d.refr.toLowerCase().contains(q) ||
            d.statusLabel.toLowerCase().contains(q) ||
            d.sno.contains(q) ||
            d.cusId.contains(q))
            .toList();

        return Column(key: const ValueKey('viewList'), children: [
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
                sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
            child: Row(children: [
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
                          color: AppColors.textDark),
                      decoration: InputDecoration(
                        hintText: 'Search name, ref, status...',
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
                  )),
              SizedBox(width: sw * 0.020),
              GestureDetector(
                onTap: () => provider.fetchDeliveries(),
                child: Container(
                  padding: EdgeInsets.all(sw * 0.022),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(sw * 0.022),
                    border: Border.all(
                        color:
                        AppColors.primaryLight.withOpacity(0.30)),
                  ),
                  child: provider.listLoading
                      ? SizedBox(
                    width: sw * 0.042,
                    height: sw * 0.042,
                    child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryLight),
                  )
                      : Icon(Icons.refresh_rounded,
                      size: sw * 0.042,
                      color: AppColors.primaryLight),
                ),
              ),
            ]),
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
                      provider.fetchDeliveries();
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
                      provider.fetchDeliveries();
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
            child: Row(children: [
              Text(
                provider.listLoading
                    ? 'Loading...'
                    : '${list.length} deliver${list.length == 1 ? 'y' : 'ies'}',
                style: TextStyle(
                    fontSize: sw * 0.030, color: AppColors.textLight),
              ),
            ]),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(child: _buildListContent(provider, list, sw)),
        ]);
      },
    );
  }

  Widget _buildListContent(SalesDeliveryProvider provider,
      List<SdDeliveryModel> list, double sw) {
    if (provider.listLoading && provider.deliveries.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primaryLight));
    }
    if (provider.listError != null && provider.deliveries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppColors.textLight),
            const SizedBox(height: 12),
            Text(provider.listError!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: sw * 0.032, color: AppColors.textMid)),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => provider.fetchDeliveries(),
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.primaryLight),
              label: const Text('Retry',
                  style: TextStyle(
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      );
    }
    if (list.isEmpty) {
      return Center(
          child: Text('No deliveries found',
              style: TextStyle(
                  fontSize: sw * 0.034, color: AppColors.textLight)));
    }
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _SdDeliveryCard(
        model: list[i],
        onTap: () => _openApiDetail(list[i]),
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
        child: Column(children: [
          _toggleTabBar(),
          if (_tab == 0) _sdNumberRow(),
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
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  API DELIVERY CARD
// ─────────────────────────────────────────────────────────────────────────────
class _SdDeliveryCard extends StatelessWidget {
  final SdDeliveryModel model;
  final VoidCallback onTap;
  const _SdDeliveryCard({required this.model, required this.onTap});

  static const _barColors = [
    Color(0xFF185FA5),
    Color(0xFF3B6D11),
    Color(0xFF534AB7),
    Color(0xFFA0522D),
  ];

  Color get _statusColor {
    switch (model.statusLabel) {
      case 'Delivered':
        return AppColors.green;
      case 'In Transit':
        return AppColors.blue;
      case 'Pending':
        return AppColors.yellow;
      case 'Cancelled':
        return AppColors.red;
      default:
        return AppColors.textMid;
    }
  }

  Color get _statusBg {
    switch (model.statusLabel) {
      case 'Delivered':
        return const Color(0xFFE8F5E9);
      case 'In Transit':
        return const Color(0xFFE3F2FD);
      case 'Pending':
        return const Color(0xFFFFF8E1);
      case 'Cancelled':
        return const Color(0xFFFFEBEE);
      default:
        return AppColors.bg;
    }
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

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final idNum = int.tryParse(model.id) ?? 0;
    final barColor = _barColors[(idNum - 1).abs() % _barColors.length];
    final radius = sw * 0.030;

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
                // Accent bar
                Container(
                  width: sw * 0.012,
                  color: barColor,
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
                        model.displayName,
                        style: TextStyle(
                          fontSize: sw * 0.034,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: sh * 0.005),
                      // Delivery No + Mobile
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
                              '#${model.id}',
                              style: TextStyle(
                                fontSize: sw * 0.028,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryLight,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          if (model.mobile.isNotEmpty && model.mobile != 'null')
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
                                model.mobile,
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
                          if (model.refr.isNotEmpty && model.refr != 'null')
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
                                'Ref: ${model.refr}',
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
                                  model.date.isNotEmpty && model.date != 'null'
                                      ? model.formattedDate
                                      : '—',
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
              // Right side — total + status badge + chevron
              Padding(
                padding: EdgeInsets.only(right: sw * 0.030),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      model.totalAmount > 0 ? _fmtAmt(model.totalAmount) : '—',
                      style: TextStyle(
                        fontSize: sw * 0.036,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: sh * 0.004),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.014,
                        vertical: sw * 0.004,
                      ),
                      decoration: BoxDecoration(
                        color: _statusBg,
                        borderRadius: BorderRadius.circular(sw * 0.012),
                        border: Border.all(
                          color: _statusColor.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        model.statusLabel,
                        style: TextStyle(
                          fontSize: sw * 0.026,
                          fontWeight: FontWeight.w700,
                          color: _statusColor,
                        ),
                      ),
                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  FULL DETAIL BOTTOM SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _SdDetailSheet extends StatelessWidget {
  final SdDeliveryModel model;
  const _SdDetailSheet({required this.model});

  void _shareDelivery(BuildContext context, SdDeliveryModel record) {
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
      'Delivery No: SD-${record.id.padLeft(4, '0')}\nView details here: ${record.printUrl}',
      subject: 'Sales Delivery SD-${record.id.padLeft(4, '0')}',
    );
  }

  void _downloadAndOpenDelivery(BuildContext context, SdDeliveryModel record) {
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
          title: 'SD-${record.id.padLeft(4, '0')}',
        ),
      ),
    );
  }

  Color get _statusColor {
    switch (model.statusLabel) {
      case 'Delivered':
        return AppColors.green;
      case 'In Transit':
        return AppColors.blue;
      case 'Pending':
        return AppColors.yellow;
      case 'Cancelled':
        return AppColors.red;
      default:
        return AppColors.textMid;
    }
  }

  Widget _gridCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark)),
      ],
    ),
  );

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
    child: Row(children: [
      Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(t,
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textMid,
              letterSpacing: 0.9)),
    ]),
  );

  Widget _infoRow(String label, String value,
      {bool accent = false, bool showEmpty = false}) {
    final v = value.trim();
    if (!showEmpty && (v.isEmpty || v == 'null')) {
      return const SizedBox.shrink();
    }
    final display = (v.isEmpty || v == 'null') ? '—' : v;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 140,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textMid))),
        Expanded(
            child: Text(display,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: accent
                        ? AppColors.primaryLight
                        : AppColors.textDark))),
      ]),
    );
  }

  Widget _infoBox(List<Widget> rows) {
    final visible = rows
        .where((w) => w is! SizedBox || (w).height != 0)
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border)),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(children: [
        for (int i = 0; i < visible.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          visible[i],
        ],
      ]),
    );
  }

  Widget _chip(String label, Color color, Color bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3))),
    child: Text(label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color)),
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
          child:
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: sw * 0.042, color: color),
            SizedBox(width: sw * 0.018),
            Text(label,
                style: TextStyle(
                    fontSize: sw * 0.031,
                    fontWeight: FontWeight.w700,
                    color: color)),
          ]),
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, SalesDeliveryProvider provider, int recordId, int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Item', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: const Text('Are you sure you want to delete this item? This action will update the totals.', style: TextStyle(color: AppColors.textMid)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.textMid))),
          ElevatedButton(
            onPressed: () { provider.deleteSalesDeliverySubItem(recordId, itemIndex); Navigator.pop(ctx); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, SalesDeliveryProvider provider, int recordId, int itemIndex, SdSubItemRecord item) {
    final priceCtrl = TextEditingController(text: double.tryParse(item.price)?.toStringAsFixed(2) ?? '0.00');
    final discCtrl = TextEditingController(text: double.tryParse(item.disc)?.toStringAsFixed(2) ?? '0.00');
    final taxCtrl = TextEditingController(text: double.tryParse(item.taxPer)?.toStringAsFixed(0) ?? '0');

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
                width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                child: Text(item.pname, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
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
              double price = double.tryParse(priceCtrl.text) ?? 0;
              double disc = double.tryParse(discCtrl.text) ?? 0;
              double taxPer = double.tryParse(taxCtrl.text) ?? 0;
              provider.editSalesDeliverySubItem(recordId, itemIndex, price, disc, taxPer);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryLight, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SalesDeliveryProvider>(
      builder: (context, provider, child) {
        final recordIndex = provider.deliveries.indexWhere((r) => r.id == this.model.id);
        if (recordIndex == -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) { Navigator.of(context).pop(); });
          return const SizedBox.shrink();
        }
        final model = provider.deliveries[recordIndex];

        return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.97,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius:
              BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                    color: Colors.white,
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
                            borderRadius: BorderRadius.circular(6)),
                        child: Text('#${model.id}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(model.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                                const SizedBox(height: 2),
                                if (model.refr.isNotEmpty &&
                                    model.refr != 'null')
                                  Text('Ref: ${model.refr}',
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.white
                                              .withOpacity(0.75))),
                              ])),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                                model.totalAmount > 0
                                    ? 'Rs. ${model.totalAmount.toStringAsFixed(2)}'
                                    : '—',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color: _statusColor.withOpacity(0.25),
                                  borderRadius:
                                  BorderRadius.circular(5)),
                              child: Text(model.statusLabel,
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                          ]),
                    ]),
              ),
            ]),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: ListView(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
              children: [
                _sectionLabel('CUSTOMER DETAILS'),
                _infoBox([
                  _infoRow('Customer ID', model.cusId,
                      accent: true, showEmpty: true),
                  _infoRow('Name', model.displayName, showEmpty: true),
                  _infoRow('Mobile', model.mobile),
                  _infoRow(
                      'Address',
                      model.address
                          .replaceAll('\r\n', ', ')
                          .replaceAll('\n', ', ')),
                ]),
                _sectionLabel('DELIVERY INFO'),
                _infoBox([
                  _infoRow('Date', model.formattedDate, showEmpty: true),
                  _infoRow('Due Date', model.formattedDueDate),
                  _infoRow('Reference', model.refr),
                  _infoRow('PO Reference', model.poRefr),
                  _infoRow('DC Reference', model.dcRefr),
                  _infoRow('LR Reference', model.lrRefr),
                  _infoRow('Representative', model.repres),
                  _infoRow('S Type', model.sType),
                  _infoRow('MS Type', model.msType),
                ]),
                // _sectionLabel('TAX CONFIGURATION'),
                // _infoBox([
                //   _infoRow('MTax (Tax Type ID)', model.mtax,
                //       showEmpty: true),
                //   _infoRow('MTax Type (Tax Mode ID)', model.mtaxType,
                //       showEmpty: true),
                //   _infoRow('Taxable Amount', model.taxable),
                // ]),
                if (model.hasTransportInfo) ...[
                  _sectionLabel('TRANSPORT'),
                  _infoBox([
                    _infoRow('Transport Mode', model.tMode),
                    _infoRow('Vehicle No', model.vNo),
                    _infoRow('Location', model.location),
                  ]),
                ],
                if (model.hasCropInfo) ...[
                  _sectionLabel('CROP INFO'),
                  _infoBox([
                    _infoRow('Crop Name', model.cropName),
                    _infoRow('Crop Age', model.cropAge),
                    _infoRow('Crop Spec', model.cropSpec),
                  ]),
                ],
                if (model.items.isNotEmpty) ...[
                  _sectionLabel('ITEMS (${model.items.length})'),
                  for (int i = 0; i < model.items.length; i++) ...() {
                    final item = model.items[i];
                    final name = item.pname.isNotEmpty ? item.pname : 'Product #${item.pid}';
                    final priceVal = double.tryParse(item.price) ?? 0.0;
                    final qtyVal = double.tryParse(item.qty) ?? 0.0;
                    final discVal = double.tryParse(item.dis) ?? 0.0;
                    final taxPerVal = double.tryParse(item.taxPer) ?? 0.0;
                    final taxVal = double.tryParse(item.tax) ?? 0.0;
                    final totalVal = double.tryParse(item.total) ?? 0.0;

                    return [
                      Container(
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
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                border: const Border(bottom: BorderSide(color: AppColors.border)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
                                      name,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (item.pid.isNotEmpty) ...[
                                    Text(
                                      '#${item.pid}',
                                      style: const TextStyle(fontSize: 10, color: AppColors.textLight),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
                                    onPressed: () => _showEditDialog(context, provider, int.tryParse(model.id) ?? 0, i, item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                                    onPressed: () => _showDeleteDialog(context, provider, int.tryParse(model.id) ?? 0, i),
                                  ),
                                  Text(
                                    'Rs. ${totalVal.toStringAsFixed(2)}',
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
                                  Expanded(child: _gridCell('Price', 'Rs. ${priceVal.toStringAsFixed(2)}')),
                                  const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                                  Expanded(child: _gridCell('Qty', qtyVal.toStringAsFixed(0))),
                                ],
                              ),
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.border),
                            IntrinsicHeight(
                              child: Row(
                                children: [
                                  Expanded(child: _gridCell('Discount', discVal > 0 ? '${discVal.toStringAsFixed(0)}%' : '—')),
                                  const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                                  Expanded(child: _gridCell('Tax', '${taxPerVal.toStringAsFixed(0)}%')),
                                ],
                              ),
                            ),
                            const Divider(height: 1, thickness: 1, color: AppColors.border),
                            ...() {
                              final cgstD = double.tryParse(item.cgst) ?? 0.0;
                              final sgstD = double.tryParse(item.sgst) ?? 0.0;
                              final igstD = double.tryParse(item.igst) ?? 0.0;
                              double cg = cgstD, sg = sgstD, ig = igstD;
                              if (cg == 0 && sg == 0 && ig == 0 && taxVal > 0) {
                                final taxType = model.msType.toUpperCase();
                                if (taxType.contains('CGST') || taxType.contains('SGST') || model.mtax == '1') {
                                  cg = taxVal / 2;
                                  sg = taxVal / 2;
                                } else if (taxType.contains('IGST') || model.mtax == '2') {
                                  ig = taxVal;
                                }
                              }
                              if (cg > 0 || sg > 0 || ig > 0) {
                                return [
                                  IntrinsicHeight(
                                    child: Row(
                                      children: [
                                        if (cg > 0)
                                          Expanded(child: _gridCell('CGST', 'Rs. ${cg.toStringAsFixed(2)}')),
                                        if (cg > 0 && sg > 0)
                                          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                                        if (sg > 0)
                                          Expanded(child: _gridCell('SGST', 'Rs. ${sg.toStringAsFixed(2)}')),
                                        if (ig > 0)
                                          Expanded(child: _gridCell('IGST', 'Rs. ${ig.toStringAsFixed(2)}')),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                                ];
                              }
                              return <Widget>[];
                            }(),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Tax Amount', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text('Rs. ${taxVal.toStringAsFixed(2)}', style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMid)),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('Item Total', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text('Rs. ${totalVal.toStringAsFixed(2)}', style: const TextStyle(
                                          fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ];
                  }(),
                ] else if (model.hasProductInfo) ...[
                  _sectionLabel('PRODUCT DETAILS'),
                  _infoBox([
                    _infoRow('Product ID', model.pid, accent: true),
                    _infoRow('Product Name', model.pname),
                    _infoRow('Category', model.pcat),
                    _infoRow('Stock Type', model.pstockType),
                    _infoRow('HSN', model.hsn),
                    _infoRow('Batch', model.batch),
                    _infoRow('Batch ID', model.batchid),
                    _infoRow('Price',
                        model.price.isNotEmpty ? 'Rs. ${model.price}' : ''),
                    _infoRow('Final Price',
                        model.fprice.isNotEmpty
                            ? 'Rs. ${model.fprice}'
                            : ''),
                    _infoRow('Quantity', model.qty),
                    _infoRow('Discount', model.dis),
                    _infoRow('Disc Amount', model.disc),
                    _infoRow('Tax %', model.taxPer),
                    _infoRow('Tax Amt', model.tax),
                    _infoRow('CGST', model.cgst),
                    _infoRow('SGST', model.sgst),
                    _infoRow('IGST', model.igst),
                    _infoRow('Total',
                        model.total.isNotEmpty ? 'Rs. ${model.total}' : ''),
                  ]),
                ],
                _sectionLabel('PAYMENT & AMOUNTS'),
                _infoBox([
                  _infoRow('Tax Total',
                      'Rs. ${model.taxAmount.toStringAsFixed(2)}',
                      showEmpty: true),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total After Tax',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid)),
                          Text(
                              model.totalAmount > 0
                                  ? 'Rs. ${model.totalAmount.toStringAsFixed(2)}'
                                  : '—',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary)),
                        ]),
                  ),
                  _infoRow('Discount', model.discount),
                  _infoRow('Round Off', model.round),
                  _infoRow('SD Type', model.sdtype),
                  _infoRow('Stock Location', model.stockLoc),
                  _infoRow('Payment Type', model.payType),
                  _infoRow('Payment Account', model.payAcc),
                  _infoRow(
                      'Amount Paid',
                      model.amountPaid.isNotEmpty &&
                          model.amountPaid != 'null'
                          ? 'Rs. ${model.amountPaid}'
                          : ''),
                  _infoRow(
                      'Amount Due',
                      model.amountDue.isNotEmpty &&
                          model.amountDue != 'null'
                          ? 'Rs. ${model.amountDue}'
                          : ''),
                ]),
                _sectionLabel('STATUS & META'),
                _infoBox([
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [
                      const Text('Status',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textMid)),
                      const Spacer(),
                      _chip(
                        model.statusLabel,
                        _statusColor,
                        _statusColor.withOpacity(0.12),
                      ),
                    ]),
                  ),
                  _infoRow('Status Code', model.status),
                  _infoRow('DEL', model.del),
                  _infoRow('IS_D', model.isD),
                  _infoRow('ACT', model.act),
                  _infoRow('Created At', model.dtime, showEmpty: true),
                ]),
                const SizedBox(height: 20),
                Row(children: [
                  _actionButton(
                    context: context,
                    icon: Icons.download_rounded,
                    label: 'Download',
                    color: AppColors.primaryLight,
                    bgColor: const Color(0xFFE3F2FD),
                    onTap: () => _downloadAndOpenDelivery(context, model),
                  ),
                  const SizedBox(width: 12),
                  _actionButton(
                    context: context,
                    icon: Icons.share_rounded,
                    label: 'Share',
                    color: Colors.white,
                    bgColor: AppColors.primaryLight,
                    onTap: () => _shareDelivery(context, model),
                  ),
                ]),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ]),
      ),
    );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ITEM FORM SHEET WIDGET (lifecycle-safe implementation)
// ─────────────────────────────────────────────────────────────────────────────
class _ItemFormSheet extends StatefulWidget {
  final DeliveryItem workItem;
  final bool isEdit;
  final ValueChanged<DeliveryItem> onSave;
  final Function(DeliveryItem, ProductModel) onProductSelected;
  final List<Map<String, String>> discountOptions;

  const _ItemFormSheet({
    required this.workItem,
    required this.isEdit,
    required this.onSave,
    required this.onProductSelected,
    this.discountOptions = const [],
  });

  @override
  State<_ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends State<_ItemFormSheet> {
  late final TextEditingController productSearchCtrl;
  late final FocusNode productFocusNode;
  bool showDropdown = false;

  @override
  void initState() {
    super.initState();
    productSearchCtrl =
        TextEditingController(text: widget.workItem.product?.name ?? '');
    productFocusNode = FocusNode();
  }

  @override
  void dispose() {
    productSearchCtrl.dispose();
    productFocusNode.dispose();
    super.dispose();
  }

  void rebuild() => setState(() {});

  InputDecoration _dec(String hint, {bool hasError = false}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: hasError ? const Color(0xFFFFF0F0) : Colors.white,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.border)),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.border)),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.primaryLight,
            width: 1.5)),
  );

  Widget lbl(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(children: [
      Text(t,
          style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMid)),
      if (trailing != null) ...[
        const SizedBox(width: 6),
        Flexible(child: trailing)
      ],
    ]),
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

  Widget productField() {
    return Consumer<SalesDeliveryProvider>(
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
                        setState(() => showDropdown = true);
                        provider.searchProductsOnline(
                            query: productSearchCtrl.text);
                      },
                      onChanged: (v) {
                        setState(() => showDropdown = true);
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
                        if (widget.workItem.product != null ||
                            productSearchCtrl.text.isNotEmpty) {
                          widget.workItem.product = null;
                          widget.workItem.priceCtrl.clear();
                          widget.workItem.qtyCtrl.text = '1';
                          productSearchCtrl.clear();
                          provider.clearProductSearch();
                          setState(
                              () => showDropdown = false);
                          rebuild();
                        } else {
                          setState(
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
                        child: widget.workItem.product != null ||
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
                          widget.workItem.product?.id == p.id;
                      return InkWell(
                        onTap: () {
                          widget.onProductSelected(widget.workItem, p);
                          productSearchCtrl.text = p.name;
                          productFocusNode.unfocus();
                          provider.clearProductSearch();
                          setState(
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
                                      'Tax: ${p.tax.toStringAsFixed(0)}%',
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

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return WillPopScope(
      onWillPop: () async {
        if (!widget.isEdit) widget.workItem.dispose();
        context.read<SalesDeliveryProvider>().clearProductSearch();
        return true;
      },
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: () {
            if (showDropdown) {
              productFocusNode.unfocus();
              setState(() => showDropdown = false);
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
                  MediaQuery.of(context).size.height * 0.92),
              decoration: const BoxDecoration(
                color: Color(0xFFF4F6F9),
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(20)),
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
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Row(
                      children: [
                        Text(widget.isEdit ? 'Edit Item' : 'Add Item',
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            if (!widget.isEdit) widget.workItem.dispose();
                            context.read<SalesDeliveryProvider>().clearProductSearch();
                            Navigator.pop(context);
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          lbl('Product *'),
                          productField(),
                          const SizedBox(height: 12),
                          lbl('SN / IME / Lot'),
                          TextField(
                            controller: widget.workItem.snImeCtrl,
                            maxLines: 1,
                            onChanged: (_) => rebuild(),
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textDark),
                            decoration: _dec(
                                'SN123456 / IMEI 490154203237518 / Lot-A1'),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    lbl('Price (Rs.)'),
                                    tf(widget.workItem.priceCtrl, '0.00',
                                        kb: const TextInputType
                                            .numberWithOptions(
                                            decimal: true)),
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
                                    tf(widget.workItem.qtyCtrl, '1',
                                        kb: const TextInputType
                                            .numberWithOptions(
                                            decimal: true)),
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
                                              color: AppColors.border)),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 72,
                                            child: DropdownButtonFormField<String>(
                                              value: (widget.discountOptions.isNotEmpty && widget.discountOptions.any((o) => o['label'] == widget.workItem.discType || o['value'] == widget.workItem.discType))
                                                  ? (widget.discountOptions.firstWhere((o) => o['label'] == widget.workItem.discType || o['value'] == widget.workItem.discType, orElse: () => widget.discountOptions.first)['label'])
                                                  : (widget.discountOptions.isNotEmpty ? widget.discountOptions.first['label'] : widget.workItem.discType),
                                              isExpanded: true,
                                              onChanged: (v) {
                                                widget.workItem.discType = v!;
                                                rebuild();
                                              },
                                              icon: const Icon(
                                                  Icons.arrow_drop_down_rounded,
                                                  size: 16,
                                                  color: AppColors.textMid),
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  color: AppColors.textDark),
                                              decoration: const InputDecoration(
                                                contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 12),
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                                filled: false,
                                              ),
                                              items: (widget.discountOptions.isNotEmpty
                                                      ? widget.discountOptions.map((e) => e['label']!).toList()
                                                      : ['%', 'Rs.'])
                                                  .map((e) => DropdownMenuItem(
                                                  value: e,
                                                  child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                                  .toList(),
                                            ),
                                          ),
                                          Container(
                                              width: 1,
                                              height: 38,
                                              color: AppColors.border),
                                          Expanded(
                                            child: TextField(
                                              controller: widget.workItem.discCtrl,
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                  decimal: true),
                                              onChanged: (_) => rebuild(),
                                              style: const TextStyle(
                                                  fontSize: 13.5,
                                                  color: AppColors.textDark),
                                              decoration: const InputDecoration(
                                                hintText: '0',
                                                hintStyle: TextStyle(
                                                    color: AppColors.textLight,
                                                    fontSize: 13),
                                                contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 12),
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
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
                                      initialValue: widget.workItem.tax,
                                      isExpanded: true,
                                      onChanged: (v) {
                                        widget.workItem.tax = v!;
                                        rebuild();
                                      },
                                      icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: AppColors.textMid),
                                      style: const TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.textDark),
                                      decoration: _dec(''),
                                      items: ['0', '5', '12', '18', '28']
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
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: AppColors.border)),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      const Text('Tax Amt',
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text(
                                          'Rs. ${widget.workItem.taxAmt.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textMid)),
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
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: AppColors.primary
                                              .withOpacity(0.18))),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      const Text('Total',
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text(
                                          'Rs. ${widget.workItem.total.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary)),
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
                              onPressed: widget.workItem.product == null
                                  ? null
                                  : () {
                                widget.onSave(widget.workItem);
                                Navigator.pop(context);
                              },
                              icon: const Icon(Icons.check_rounded,
                                  size: 18),
                              label: Text(
                                  widget.isEdit
                                      ? 'Update Item'
                                      : 'Save Item',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLight,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors
                                    .primaryLight
                                    .withOpacity(0.4),
                                disabledForegroundColor: Colors.white70,
                                minimumSize:
                                const Size(double.infinity, 50),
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
  }
}
