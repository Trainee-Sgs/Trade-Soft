import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Provider/sales_quotation_provider.dart';
import 'package:trade_soft/shared_preference.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';

// ═════════════════════════════════════════════════════════════════════════════
//  APP COLORS
// ═════════════════════════════════════════════════════════════════════════════
class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const cyan = Color(0xFF17A2B8);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
  static const yellow = Color(0xFFFFC107);
  static const stockGreen = Color(0xFF1B5E20);
  static const stockBg = Color(0xFFE8F5E9);
}

// ═════════════════════════════════════════════════════════════════════════════
//  SHARED DATA
// ═════════════════════════════════════════════════════════════════════════════
class CustomerData {
  final String id, name, phone, address;
  const CustomerData({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
  });
}

const kCustomers = [
  CustomerData(
    id: 'C001',
    name: 'Ravi Kumar',
    phone: '98421 10234',
    address: 'Anna Nagar, Chennai',
  ),
  CustomerData(
    id: 'C002',
    name: 'Meena Stores',
    phone: '94432 88712',
    address: 'RS Puram, Coimbatore',
  ),
  CustomerData(
    id: 'C003',
    name: 'Karthik & Co',
    phone: '97891 23445',
    address: 'Madurai Main Rd, Madurai',
  ),
  CustomerData(
    id: 'C004',
    name: 'Sri Ram Traders',
    phone: '99001 56712',
    address: 'Gandhipuram, Coimbatore',
  ),
  CustomerData(
    id: 'C005',
    name: 'Priya Electronics',
    phone: '93845 67123',
    address: 'T Nagar, Chennai',
  ),
];

// ═════════════════════════════════════════════════════════════════════════════
//  QUOTATION ITEM MODEL
// ═════════════════════════════════════════════════════════════════════════════
class QuotationItem {
  SqProductModel? apiProduct;

  final priceCtrl = TextEditingController();
  final discCtrl = TextEditingController(text: '0');
  final qtyCtrl = TextEditingController(text: '1');
  String discType = '%';
  String tax = '0';
  bool isIncludeTax = true;
  String taxType = 'CGST/SGST';

  String? get productName => apiProduct?.name;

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
      return double.parse(((subtotal - discAmt) / (1 + taxPct / 100)).toStringAsFixed(2));
    } else {
      return double.parse((subtotal - discAmt).toStringAsFixed(2));
    }
  }

  double get taxAmt {
    final tVal = taxableSubTotal;
    final isCgstSgst = taxType.toLowerCase().contains('cgst') || taxType.toLowerCase().contains('local') || taxType == '1';
    if (isCgstSgst) {
      final cgst = double.parse((tVal * (taxPct / 2) / 100).toStringAsFixed(2));
      final sgst = double.parse((tVal * (taxPct / 2) / 100).toStringAsFixed(2));
      return cgst + sgst;
    } else {
      return double.parse((tVal * taxPct / 100).toStringAsFixed(2));
    }
  }

  double get total {
    if (isIncludeTax) {
      return double.parse((subtotal - discAmt).toStringAsFixed(2));
    } else {
      return double.parse((taxableSubTotal + taxAmt).toStringAsFixed(2));
    }
  }

  double get lineTotal => total;

  void dispose() {
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  SAVED QUOTATION ITEM (immutable snapshot)
// ═════════════════════════════════════════════════════════════════════════════
class SavedQuotationItem {
  final String productName, category;
  final double price, qty, discAmt, taxAmt, lineTotal;
  final String discType, tax;
  const SavedQuotationItem({
    required this.productName,
    required this.category,
    required this.price,
    required this.qty,
    required this.discAmt,
    required this.taxAmt,
    required this.lineTotal,
    required this.discType,
    required this.tax,
  });
}

// ═════════════════════════════════════════════════════════════════════════════
//  QUOTATION RECORD  (local form snapshot — used after save)
// ═════════════════════════════════════════════════════════════════════════════
class QuotationRecord {
  final int id;
  final String quotationNo, customerName, phone, address;
  final String date, validUntil, reference, quotationTitle;
  final String taxType, taxMode;
  final double grandTotal, adjustment, addLess, roundOff, freight;
  final double amountPaid, amountDue, finalTotal;
  final String paymentMethod, pettyCash, deliveryOn, mainLocation;
  final List<SavedQuotationItem> items;

  const QuotationRecord({
    required this.id,
    required this.quotationNo,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.date,
    required this.validUntil,
    required this.reference,
    required this.quotationTitle,
    required this.taxType,
    required this.taxMode,
    required this.grandTotal,
    required this.adjustment,
    required this.addLess,
    required this.roundOff,
    required this.freight,
    required this.amountPaid,
    required this.amountDue,
    required this.finalTotal,
    required this.paymentMethod,
    required this.pettyCash,
    required this.deliveryOn,
    required this.mainLocation,
    required this.items,
  });

  double get total => finalTotal;
}

// ═════════════════════════════════════════════════════════════════════════════
//  COLLAPSIBLE SECTION
// ═════════════════════════════════════════════════════════════════════════════
class _CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final bool isExpanded;
  final VoidCallback onToggle;
  const _CollapsibleSection({
    required this.title,
    required this.child,
    required this.isExpanded,
    required this.onToggle,
  });
  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heightFactor, _iconTurn;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: widget.isExpanded ? 1.0 : 0.0,
    );
    _heightFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _iconTurn = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_CollapsibleSection old) {
    super.didUpdateWidget(old);
    if (widget.isExpanded != old.isExpanded) {
      widget.isExpanded ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Container(
      margin: EdgeInsets.only(bottom: sh * 0.012),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(sw * 0.020),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: widget.onToggle,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.040,
                vertical: sh * 0.015,
              ),
              decoration: BoxDecoration(
                color: widget.isExpanded
                    ? AppColors.primary.withOpacity(0.04)
                    : Colors.white,
                borderRadius: widget.isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(sw * 0.020))
                    : BorderRadius.circular(sw * 0.020),
                border: widget.isExpanded
                    ? const Border(bottom: BorderSide(color: AppColors.border))
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: sw * 0.034,
                        fontWeight: FontWeight.w700,
                        color: widget.isExpanded
                            ? AppColors.primary
                            : AppColors.textDark,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  RotationTransition(
                    turns: _iconTurn,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.050,
                      color: widget.isExpanded
                          ? AppColors.primaryLight
                          : AppColors.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedBuilder(
              animation: _heightFactor,
              builder: (_, child) => Align(
                alignment: Alignment.topCenter,
                heightFactor: _heightFactor.value,
                child: child,
              ),
              child: Padding(
                padding: EdgeInsets.all(sw * 0.040),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  SALES QUOTATION PAGE
// ═════════════════════════════════════════════════════════════════════════════
class SalesQuotationPage extends StatefulWidget {
  const SalesQuotationPage({super.key});
  @override
  State<SalesQuotationPage> createState() => _SalesQuotationPageState();
}

class _SalesQuotationPageState extends State<SalesQuotationPage> {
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

  int _tab = 0;
  int _openSection = 0;

  void _toggleSection(int i) =>
      setState(() => _openSection = _openSection == i ? -1 : i);

  // ── Customer ──────────────────────────────────────────────────────────────
  CustomerData? _selectedCustomer;
  final _customerSearchCtrl = TextEditingController();
  final _customerFocusNode = FocusNode();
  final _customerFieldKey = GlobalKey();
  OverlayEntry? _customerOverlay;

  final _customerPhone = TextEditingController();
  final _customerAddress = TextEditingController();
  final _reference = TextEditingController();
  final _quotationTitle = TextEditingController();

  String _taxType = 'CGST/SGST';
  String _taxMode = 'Include Tax';
  bool get _isIncludeTax => _taxMode == 'Include Tax';
  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      for (final item in _items) {
        item.isIncludeTax = val == 'Include Tax' || val == '1' || val.toLowerCase().contains('include');
      }
    });
  }
  DateTime _quotationDate = DateTime.now();
  DateTime _validUntil = DateTime.now().add(const Duration(days: 30));

  int _sqNumber = 1;
  String get _sqLabel => 'SQ-${_sqNumber.toString().padLeft(4, '0')}';

  final List<QuotationItem> _items = [QuotationItem()];
  double get _grandTotal => _items.fold(0.0, (s, i) => s + i.lineTotal);
  double get _totalTaxAmt => _items.fold(0.0, (s, i) => s + i.taxAmt);
  double get _totalDiscAmt => _items.fold(0.0, (s, i) => s + i.discAmt);

  // ── Payment & Delivery ────────────────────────────────────────────────────
  final _adjustmentCtrl = TextEditingController();
  final _addLessCtrl = TextEditingController();
  final _roundCtrl = TextEditingController();
  final _freightCtrl = TextEditingController();
  final _amountPaidCtrl = TextEditingController();
  String _paymentMethod = 'CASH';
  SqPayAccModel? _selectedPayAccount;
  String _deliveryOn = 'Items Delivery On';
  SqStockLocationModel? _selectedStockLocation;

  double get _adjustment => double.tryParse(_adjustmentCtrl.text) ?? 0;
  double get _addLess => double.tryParse(_addLessCtrl.text) ?? 0;
  double get _round => double.tryParse(_roundCtrl.text) ?? 0;
  double get _freight => double.tryParse(_freightCtrl.text) ?? 0;
  double get _amountPaid => double.tryParse(_amountPaidCtrl.text) ?? 0;
  double get _finalTotal =>
      _grandTotal + _adjustment + _addLess + _round + _freight;
  double get _amountDue => _finalTotal - _amountPaid;

  // ── Search (view list) ────────────────────────────────────────────────────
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

  // ─────────────────────────────────────────────────────────────────────────
  //  INIT
  // ─────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fetchDiscountOptions();
    for (final item in _items) {
      item.isIncludeTax = _isIncludeTax;
      item.taxType = _taxType;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sqProvider = context.read<SalesQuotationProvider>();
      sqProvider.fetchTaxTypes();
      sqProvider.fetchTaxModes();
      sqProvider.fetchStockLocations();
      sqProvider.fetchPayAccounts();
      sqProvider.fetchQuotations(); // ← NEW: load quotation list
      sqProvider.addListener(_onProviderChanged);
    });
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

  void _onProviderChanged() {
    _customerOverlay?.markNeedsBuild();
    if (!mounted) return;
    final provider = context.read<SalesQuotationProvider>();
    if (_selectedStockLocation == null && provider.stockLocations.isNotEmpty) {
      setState(() => _selectedStockLocation = provider.stockLocations.first);
    }
    if (_selectedPayAccount == null && provider.payAccounts.isNotEmpty) {
      setState(() => _selectedPayAccount = provider.payAccounts.first);
    }
  }

  @override
  void deactivate() {
    _removeCustomerOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    try {
      context.read<SalesQuotationProvider>().removeListener(_onProviderChanged);
    } catch (_) {}
    _removeCustomerOverlay();
    _customerSearchCtrl.dispose();
    _customerFocusNode.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    _reference.dispose();
    _quotationTitle.dispose();
    _searchCtrl.dispose();
    _adjustmentCtrl.dispose();
    _addLessCtrl.dispose();
    _roundCtrl.dispose();
    _freightCtrl.dispose();
    _amountPaidCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  SAVE QUOTATION  —  calls API type 61
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _saveQuotation() async {
    if (_customerSearchCtrl.text.trim().isEmpty) {
      _showSnack('Please select or enter a customer name.', isError: true);
      return;
    }
    final validItems = _items.where((i) => i.apiProduct != null).toList();
    if (validItems.isEmpty) {
      _showSnack('Please add at least one product item.', isError: true);
      return;
    }

    final provider = context.read<SalesQuotationProvider>();
    final taxTypeModel = provider.getTaxTypeByName(_taxType);
    final taxModeModel = provider.getTaxModeByName(_taxMode);
    final mtaxTypeId = taxTypeModel?.id ?? 1;
    final mtaxId = taxModeModel?.id ?? 1;
    final stockLocId = _selectedStockLocation?.id ?? 1;
    final payAccId = _selectedPayAccount?.id ?? 1;

    final saveItems = validItems.map((item) {
      return SqSaveItem(
        pid: item.apiProduct!.id.toString(),
        pname: item.apiProduct!.name,
        price: item.price.toStringAsFixed(2),
        qty: item.qty.toStringAsFixed(0),
        disc: item.discAmt.toStringAsFixed(2),
        taxPer: item.tax,
        tax: item.taxAmt.toStringAsFixed(2),
        total: item.total.toStringAsFixed(2),
      );
    }).toList();

    final uid = await SessionManager.getUid();
    final result = await provider.saveQuotation(
      uid: uid,
      cusId: _selectedCustomer?.id ?? '0',
      name: _customerSearchCtrl.text.trim(),
      mobile: _customerPhone.text.trim(),
      address: _customerAddress.text.trim(),
      date: "${_quotationDate.day.toString().padLeft(2, '0')}-${_quotationDate.month.toString().padLeft(2, '0')}-${_quotationDate.year}", // dd-MM-yyyy
      dueDate: "${_validUntil.year}-${_validUntil.month.toString().padLeft(2, '0')}-${_validUntil.day.toString().padLeft(2, '0')}", // yyyy-MM-dd
      sType: "",
      reference: _reference.text.trim(),
      mtax: mtaxId,
      mtaxType: mtaxTypeId,
      round: _round,
      totalaftertax: _finalTotal,
      taxtotal: _totalTaxAmt,
      amountpaid: _amountPaid,
      amountdue: _amountDue,
      discount: _totalDiscAmt,
      payType: SalesQuotationProvider.payTypeId(_paymentMethod),
      payAcc: payAccId,
      sdtype: _deliveryOn == 'Items Delivery On' ? 1 : 0,
      stockLoc: stockLocId,
      adjust: _addLessCtrl.text.trim(),
      adjustAmt: _adjustment,
      items: saveItems,
    );

    if (!mounted) return;

    if (result.success) {
      setState(() {
        _sqNumber++;
        _tab = 0;
        _resetForm();
      });
      _showSnack(result.message);
      // List is refreshed automatically inside provider.saveQuotation()
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  // ── Reset form fields ─────────────────────────────────────────────────────
  void _resetForm() {
    _selectedCustomer = null;
    _customerSearchCtrl.clear();
    _customerPhone.clear();
    _customerAddress.clear();
    _reference.clear();
    _quotationTitle.clear();
    _adjustmentCtrl.clear();
    _addLessCtrl.clear();
    _roundCtrl.clear();
    _freightCtrl.clear();
    _amountPaidCtrl.clear();
    _paymentMethod = 'CASH';
    _deliveryOn = 'Items Delivery On';
    _taxType = 'CGST/SGST';
    _taxMode = 'Include Tax';
    _quotationDate = DateTime.now();
    _validUntil = DateTime.now().add(const Duration(days: 30));
    final provider = context.read<SalesQuotationProvider>();
    _selectedStockLocation = provider.stockLocations.isNotEmpty
        ? provider.stockLocations.first
        : null;
    _selectedPayAccount = provider.payAccounts.isNotEmpty
        ? provider.payAccounts.first
        : null;
    for (final i in _items) {
      i.dispose();
    }
    _items
      ..clear()
      ..add(QuotationItem()
        ..isIncludeTax = _isIncludeTax
        ..taxType = _taxType);
    _openSection = 0;
  }

  // ── Snackbar helper ───────────────────────────────────────────────────────
  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? AppColors.red : AppColors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(14),
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  // ── Customer overlay ──────────────────────────────────────────────────────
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
    final provider = context.read<SalesQuotationProvider>();
    final results = provider.customerSearchResults;
    if (results.isEmpty && !provider.customerSearchLoading) return;

    _customerOverlay = OverlayEntry(
      builder: (ctx) {
        final box =
            _customerFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null) return const SizedBox.shrink();
        final size = box.size;
        final offset = box.localToGlobal(Offset.zero);

        final prov = context.read<SalesQuotationProvider>();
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
                                final SqCustomerModel c = items[i];
                                final isSelected =
                                    _selectedCustomer?.id == c.id;
                                return InkWell(
                                  onTap: () {
                                    _onCustomerSelected(
                                      CustomerData(
                                        id: c.id,
                                        name: c.name,
                                        phone: c.phone,
                                        address: c.address,
                                      ),
                                    );
                                    _customerSearchCtrl.text = c.name;
                                    _removeCustomerOverlay();
                                    _customerFocusNode.unfocus();
                                  },
                                  child: Container(
                                    color: isSelected
                                        ? AppColors.primaryLight.withOpacity(
                                            0.15,
                                          )
                                        : const Color(0xFFEEF0F3),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 13,
                                    ),
                                    child: Text(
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

  void _onCustomerSelected(CustomerData c) {
    _selectedCustomer = c;
    _customerPhone.text = c.phone;
    _customerAddress.text = c.address;
    setState(() {});
  }

  // ── Date helpers ──────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDate(bool isValid) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isValid ? _validUntil : _quotationDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isValid ? _validUntil = picked : _quotationDate = picked);
    }
  }

  void _openApiDetail(SqQuotationRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApiQuotationDetailSheet(recordId: record.id),
    );
  }

  // ── UI helpers ────────────────────────────────────────────────────────────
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
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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

  Widget _dateFld(DateTime dt, bool isValid) => GestureDetector(
    onTap: () => _pickDate(isValid),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
            _fmt(dt),
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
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
                  _customerPhone.clear();
                  _customerAddress.clear();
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
      if (v.trim().isEmpty) {
        context.read<SalesQuotationProvider>().clearCustomerSearch();
        _removeCustomerOverlay();
      } else {
        context.read<SalesQuotationProvider>().searchCustomers(query: v);
        _showCustomerOverlay();
      }
    },
  );

  // ── Stock Location Dropdown ───────────────────────────────────────────────
  Widget _stockLocationDropdown() {
    return Consumer<SalesQuotationProvider>(
      builder: (context, provider, _) {
        final locations = provider.stockLocations;
        final isLoading = provider.stockLocationsLoading;
        final hasError = provider.stockLocationsError != null;

        if (isLoading) {
          return _loadingFieldWidget('Loading locations...');
        }
        if (hasError && locations.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchStockLocations(),
          );
        }
        if (locations.isEmpty) {
          return _emptyFieldWidget('No locations available');
        }

        final validSelection =
            locations.any((l) => l.id == _selectedStockLocation?.id)
            ? _selectedStockLocation
            : locations.first;

        if (validSelection?.id != _selectedStockLocation?.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedStockLocation = validSelection);
            }
          });
        }

        return DropdownButtonFormField<int>(
          initialValue: validSelection?.id,
          isExpanded: true,
          onChanged: (id) {
            final loc = locations.firstWhere((l) => l.id == id);
            setState(() => _selectedStockLocation = loc);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: locations
              .map(
                (loc) => DropdownMenuItem<int>(
                  value: loc.id,
                  child: Text(loc.name.trim(), overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
        );
      },
    );
  }

  // ── Pay Account Dropdown ──────────────────────────────────────────────────
  Widget _payAccountDropdown() {
    return Consumer<SalesQuotationProvider>(
      builder: (context, provider, _) {
        final accounts = provider.payAccounts;
        final isLoading = provider.payAccountsLoading;
        final hasError = provider.payAccountsError != null;

        if (isLoading) {
          return _loadingFieldWidget('Loading accounts...');
        }
        if (hasError && accounts.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchPayAccounts(),
          );
        }
        if (accounts.isEmpty) {
          return _emptyFieldWidget('No accounts available');
        }

        final validSelection =
            accounts.any((a) => a.id == _selectedPayAccount?.id)
            ? _selectedPayAccount
            : accounts.first;

        if (validSelection?.id != _selectedPayAccount?.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedPayAccount = validSelection);
          });
        }

        return DropdownButtonFormField<int>(
          initialValue: validSelection?.id,
          isExpanded: true,
          onChanged: (id) {
            final acc = accounts.firstWhere((a) => a.id == id);
            setState(() => _selectedPayAccount = acc);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: accounts
              .map(
                (acc) => DropdownMenuItem<int>(
                  value: acc.id,
                  child: Text(acc.name.trim(), overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
        );
      },
    );
  }

  // ── Shared field state widgets ────────────────────────────────────────────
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

  Widget _emptyFieldWidget(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 13, color: AppColors.textLight),
    ),
  );

  // ── Item preview card ─────────────────────────────────────────────────────
  Widget _itemPreviewCard(int i) {
    final item = _items[i];
    if (item.apiProduct == null) return const SizedBox.shrink();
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
                    item.apiProduct!.name,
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
                        ? 'Rs. ${item.discAmt.toStringAsFixed(2)}'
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
                      'Rs. ${item.lineTotal.toStringAsFixed(2)}',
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

  // ═══════════════════════════════════════════════════════════════════════════
  //  ADD / EDIT ITEM SHEET
  // ═══════════════════════════════════════════════════════════════════════════
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit ? _items[existingIndex] : (QuotationItem()
      ..isIncludeTax = _isIncludeTax
      ..taxType = _taxType);
    final productSearchCtrl = TextEditingController(
      text: workItem.apiProduct?.name ?? '',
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

          Widget productField() {
            return Consumer<SalesQuotationProvider>(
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
                                provider.searchProductsOnline(
                                  query: productSearchCtrl.text,
                                );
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
                                if (workItem.apiProduct != null ||
                                    productSearchCtrl.text.isNotEmpty) {
                                  workItem.apiProduct = null;
                                  workItem.priceCtrl.clear();
                                  workItem.qtyCtrl.text = '1';
                                  workItem.tax = '0';
                                  productSearchCtrl.clear();
                                  provider.clearProductSearch();
                                  setSheetState(() => showDropdown = false);
                                  rebuild();
                                } else {
                                  setSheetState(
                                    () => showDropdown = !showDropdown,
                                  );
                                  if (showDropdown) {
                                    provider.searchProductsOnline(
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
                                    workItem.apiProduct != null ||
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
                            : hasError
                                ? Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          size: 22,
                                          color: AppColors.red,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          provider.productSearchError ??
                                              'Failed to load products',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMid,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        GestureDetector(
                                          onTap: () =>
                                              provider.searchProductsOnline(
                                            query: productSearchCtrl.text,
                                          ),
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
                                        borderRadius:
                                            const BorderRadius.vertical(
                                          bottom: Radius.circular(8),
                                        ),
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          padding: EdgeInsets.zero,
                                          itemCount: allProducts.length,
                                          separatorBuilder: (_, _) =>
                                              const Divider(
                                            height: 1,
                                            color: AppColors.border,
                                          ),
                                          itemBuilder: (_, idx) {
                                            final p = allProducts[idx];
                                            final isSelected =
                                                workItem.apiProduct?.id == p.id;
                                            return InkWell(
                                                onTap: () {
                                                 workItem.apiProduct = p;
                                                 workItem.tax = p.tax.toStringAsFixed(0);
                                                 workItem.qtyCtrl.text = '1';
                                                if (p.price > 0) {
                                                  workItem.priceCtrl.text =
                                                      p.price.toStringAsFixed(2);
                                                } else {
                                                  workItem.priceCtrl.clear();
                                                }
                                                productSearchCtrl.text = p.name;
                                                productFocusNode.unfocus();
                                                provider.clearProductSearch();
                                                setSheetState(
                                                  () => showDropdown = false,
                                                );
                                                rebuild();
                                              },
                                              child: Container(
                                                color: isSelected
                                                    ? AppColors.primaryLight
                                                        .withOpacity(0.15)
                                                    : const Color(0xFFEEF0F3),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 12,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            p.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  isSelected
                                                                      ? FontWeight
                                                                          .w700
                                                                      : FontWeight
                                                                          .w500,
                                                              color: isSelected
                                                                  ? AppColors
                                                                      .primaryLight
                                                                  : AppColors
                                                                      .textDark,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 3,
                                                          ),
                                                          Text(
                                                            'Rs. ${p.price.toStringAsFixed(2)}  •  Stock: ${p.stock}',
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 10.5,
                                                              color: AppColors
                                                                  .textMid,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    if (isSelected)
                                                      const Icon(
                                                        Icons.check_rounded,
                                                        size: 16,
                                                        color: AppColors
                                                            .primaryLight,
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

          Widget taxDropdown() {
            const validTaxes = ['0', '5', '12', '18', '28'];
            final current = workItem.tax;
            final opts = validTaxes.contains(current)
                ? validTaxes
                : [current, ...validTaxes];

            return DropdownButtonFormField<String>(
              initialValue: current,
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
              style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
              decoration: _dec(''),
              items: opts
                  .map((e) => DropdownMenuItem(value: e, child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                  .toList(),
            );
          }

          final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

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
                                isEdit ? 'Edit Item' : 'Add Item',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () {
                                  if (!isEdit) workItem.dispose();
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
                        // Form body
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                          taxDropdown(),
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
                                              'Rs. ${workItem.lineTotal.toStringAsFixed(2)}',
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
                                    onPressed: workItem.apiProduct == null
                                        ? null
                                        : () {
                                            if (!isEdit) {
                                              setState(
                                                () => _items.add(workItem),
                                              );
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
                                      disabledBackgroundColor: AppColors
                                          .primaryLight
                                          .withOpacity(0.4),
                                      disabledForegroundColor: Colors.white70,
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

  // ── Payment & Delivery body ───────────────────────────────────────────────
  Widget _paymentDeliveryBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row2(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Adjustment'),
              _tf(
                _adjustmentCtrl,
                '0.00',
                kb: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                onChange: () => setState(() {}),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Add / Less'),
              _tf(
                _addLessCtrl,
                '0.00',
                kb: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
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
              _lbl('Round Off'),
              _prefixField(
                prefixLabel: 'Round',
                controller: _roundCtrl,
                hintText: 'Round',
                onChange: () => setState(() {}),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_lbl('Main Location'), _stockLocationDropdown()],
          ),
        ),
        const SizedBox(height: 10),
        _row2(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_lbl('Petty Cash Account'), _payAccountDropdown()],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Items Delivery On'),
              _dd(_deliveryOn, [
                'Items Delivery On',
                'Items Delivery Off',
              ], (v) => setState(() => _deliveryOn = v!)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _lbl('Freight Charges'),
        _prefixField(
          prefixLabel: 'Freight',
          controller: _freightCtrl,
          hintText: 'Freight Charges',
          onChange: () => setState(() {}),
        ),
        const SizedBox(height: 10),
        _lbl('Payment Method'),
        _dd(_paymentMethod, [
          'CASH',
          'UPI',
          'Bank Transfer',
          'Cheque',
          'Card',
        ], (v) => setState(() => _paymentMethod = v!)),
        const SizedBox(height: 10),
        _lbl('Amount Paid'),
        _prefixField(
          prefixLabel: 'Paid',
          controller: _amountPaidCtrl,
          hintText: 'Amount Paid',
          onChange: () => setState(() {}),
        ),
        const SizedBox(height: 10),
        _lbl('Amount Due'),
        _prefixField(
          prefixLabel: 'Due',
          readOnly: true,
          readOnlyValue: _amountDue.toStringAsFixed(2),
          valueColor: _amountDue > 0
              ? AppColors.red
              : _amountDue < 0
              ? AppColors.green
              : AppColors.textDark,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withOpacity(0.14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMid,
                ),
              ),
              Flexible(
                child: Text(
                  'Rs. ${_finalTotal.toStringAsFixed(2)}',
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
        ),
      ],
    );
  }

  // ── ADD NEW body ──────────────────────────────────────────────────────────
  Widget _addNewBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Consumer<SalesQuotationProvider>(
      builder: (context, provider, _) {
        final isSaving = provider.isSaving;

        return Stack(
          children: [
            SingleChildScrollView(
              key: const ValueKey('addNew'),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  sw * 0.035,
                  sh * 0.008,
                  sw * 0.035,
                  sw * 0.035,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section(
                      index: 0,
                      title: 'Tax Settings',
                      child: _row2(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _lbl('Tax Type'),
                            Consumer<SalesQuotationProvider>(
                              builder: (context, provider, child) {
                                List<String> taxTypeNames = provider.taxTypes
                                    .map((t) => t.name)
                                    .toList();
                                if (taxTypeNames.isEmpty) {
                                  taxTypeNames = ['CGST/SGST', 'IGST'];
                                }
                                final value = taxTypeNames.contains(_taxType)
                                    ? _taxType
                                    : taxTypeNames.first;
                                return _dd(value, taxTypeNames, (v) {
                                   if (v != null) {
                                     setState(() {
                                       _taxType = v;
                                       for (final item in _items) {
                                         item.taxType = _taxType;
                                       }
                                     });
                                   }
                                });
                              },
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _lbl('Tax Mode'),
                            Consumer<SalesQuotationProvider>(
                              builder: (context, provider, child) {
                                List<String> taxModeNames = provider.taxModes
                                    .map((t) => t.name)
                                    .toList();
                                if (taxModeNames.isEmpty) {
                                  taxModeNames = ['Include Tax', 'Exclude Tax'];
                                }
                                final value = taxModeNames.contains(_taxMode)
                                    ? _taxMode
                                    : taxModeNames.first;
                                return _dd(value, taxModeNames, (v) {
                                  if (v != null) _updateTaxMode(v);
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    _section(
                      index: 1,
                      title: 'Customer Details',
                      child: Column(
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
                          _lbl('Phone'),
                          _tf(
                            _customerPhone,
                            'Phone number',
                            kb: TextInputType.phone,
                          ),
                          const SizedBox(height: 10),
                          _lbl('Address'),
                          _tf(_customerAddress, 'Address', lines: 2),
                        ],
                      ),
                    ),
                    _section(
                      index: 2,
                      title: 'Quotation Info',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _row2(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _lbl('Quotation Date'),
                                _dateFld(_quotationDate, false),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _lbl('Valid Until'),
                                _dateFld(_validUntil, true),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _lbl('Reference No'),
                          _tf(_reference, 'e.g. ENQ-001'),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                    _section(
                      index: 3,
                      title: 'Quotation Items',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => _showItemFormSheet(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight.withOpacity(0.06),
                                border: Border.all(
                                  color: AppColors.primaryLight,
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
                              .where((e) => e.value.apiProduct != null)
                              .map((e) => _itemPreviewCard(e.key))
                              ,
                          if (_items.any((i) => i.apiProduct != null)) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.12),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Grand Total',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMid,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      'Rs. ${_grandTotal.toStringAsFixed(2)}',
                                      textAlign: TextAlign.end,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    _section(
                      index: 4,
                      title: 'Payment & Delivery',
                      child: _paymentDeliveryBody(),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isSaving ? null : _saveQuotation,
                        icon: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          isSaving ? 'Saving...' : 'Save Quotation',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.primaryLight
                              .withOpacity(0.6),
                          disabledForegroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 1,
                        ),
                      ),
                    ),
                    SizedBox(height: sh * 0.050),
                  ],
                ),
              ),
            ),
            if (isSaving)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.08),
                  child: const Center(
                    child: Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: AppColors.primaryLight,
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Saving quotation...',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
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
  }

  // ── VIEW LIST body  (API-driven) ──────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Consumer<SalesQuotationProvider>(
      builder: (context, provider, _) {
        final isLoading = provider.quotationListLoading;
        final error = provider.quotationListError;
        final allList = provider.quotationList;

        // Client-side filter
        final q = _query.toLowerCase().trim();
        final filteredByDate = allList.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
        final list = q.isEmpty
            ? filteredByDate
            : filteredByDate
                  .where(
                    (r) =>
                        r.name.toLowerCase().contains(q) ||
                        r.quotationNo.toLowerCase().contains(q) ||
                        r.mobile.contains(q) ||
                        r.refr.toLowerCase().contains(q),
                  )
                  .toList();

        return Column(
          key: const ValueKey('viewList'),
          children: [
            // ── Search bar ────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(
                sw * 0.035,
                sh * 0.008,
                sw * 0.035,
                sh * 0.008,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: sh * 0.045,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F9),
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
                          hintText: 'Search name, quotation no, phone...',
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
                          isDense: true,
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        ),
                      ),
                    ),
                  ),
                  // ── Refresh button ──────────────────────────────────
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => provider.fetchQuotations(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.15),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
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
                      provider.fetchQuotations();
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
                      provider.fetchQuotations();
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
            // ── Count row ─────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(
                sw * 0.040,
                0,
                sw * 0.040,
                sh * 0.008,
              ),
              child: Row(
                children: [
                  Text(
                    '${list.length} quotation${list.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: sw * 0.030,
                      color: AppColors.textLight,
                    ),
                  ),
                  if (error != null && allList.isEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      '• $error',
                      style: TextStyle(
                        fontSize: sw * 0.028,
                        color: AppColors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            // ── Body ─────────────────────────────────────────────────
            Expanded(
              child: isLoading && allList.isEmpty
                  // Full screen loader on first load
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: AppColors.primaryLight,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Loading quotations...',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textMid,
                            ),
                          ),
                        ],
                      ),
                    )
                  : error != null && allList.isEmpty
                  // Error state with retry
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 42,
                              color: AppColors.red,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              error,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textMid,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => provider.fetchQuotations(),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLight,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : list.isEmpty
                  // Empty state
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 48,
                            color: AppColors.textLight.withOpacity(0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _query.isNotEmpty
                                ? 'No results for "$_query"'
                                : 'No quotations yet',
                            style: TextStyle(
                              fontSize: sw * 0.034,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    )
                  // List
                  : RefreshIndicator(
                      color: AppColors.primaryLight,
                      onRefresh: () => provider.fetchQuotations(),
                      child: ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          sw * 0.035,
                          sh * 0.012,
                          sw * 0.035,
                          sh * 0.030,
                        ),
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: sh * 0.012),
                        itemBuilder: (_, i) => _ApiQuotationCard(
                          record: list[i],
                          onTap: () => _openApiDetail(list[i]),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _sqNumberRow() {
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
              vertical: sh * 0.010,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(sw * 0.020),
              border: Border.all(color: AppColors.primary.withOpacity(0.15)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tag_rounded,
                  size: sw * 0.040,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: sw * 0.015),
                Text(
                  'Quotation No: ',
                  style: TextStyle(
                    fontSize: sw * 0.031,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _sqLabel,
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

  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final r = sw * 0.020;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        sw * 0.035,
        sh * 0.008,
        sw * 0.035,
        sh * 0.006,
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 0 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(r),
                    bottomLeft: Radius.circular(r),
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
                      Icons.list_alt_rounded,
                      size: sw * 0.038,
                      color: _tab == 0 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'VIEW LIST',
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
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _tab = 1;
                _openSection = 0;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(r),
                    bottomRight: Radius.circular(r),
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
                      Icons.add_circle_outline_rounded,
                      size: sw * 0.038,
                      color: _tab == 1 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'ADD NEW',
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
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required Widget child,
    required int index,
  }) => _CollapsibleSection(
    title: title,
    isExpanded: _openSection == index,
    onToggle: () => _toggleSection(index),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _toggleTabBar(),
            if (_tab == 1) _sqNumberRow(),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _tab == 0 ? _viewListBody() : _addNewBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  API QUOTATION CARD  (driven by SqQuotationRecord)
// ═════════════════════════════════════════════════════════════════════════════
class _ApiQuotationCard extends StatelessWidget {
  final SqQuotationRecord record;
  final VoidCallback onTap;
  const _ApiQuotationCard({required this.record, required this.onTap});

  Color _accentColor() {
    const colors = [
      AppColors.green,
      AppColors.cyan,
      AppColors.primaryLight,
      AppColors.yellow,
      AppColors.red,
    ];
    final id = int.tryParse(record.id) ?? 0;
    return colors[id % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final accent = _accentColor();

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
                        record.name,
                        style: TextStyle(
                          fontSize: sw * 0.034,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: sh * 0.005),
                      // Quotation No + Mobile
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
                              record.quotationNo,
                              style: TextStyle(
                                fontSize: sw * 0.028,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryLight,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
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
                              record.mobile,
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
                          if (record.refr.isNotEmpty)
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
              // Right side — total + due date + chevron
              Padding(
                padding: EdgeInsets.only(right: sw * 0.030),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Rs. ${record.calcGrandTotal.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: sw * 0.036,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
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
                            record.formattedDueDate,
                            style: TextStyle(
                              fontSize: sw * 0.026,
                              fontWeight: FontWeight.w600,
                              color: AppColors.yellow.withOpacity(0.9),
                            ),
                          ),
                        ],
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

// ═════════════════════════════════════════════════════════════════════════════
//  API QUOTATION DETAIL SHEET  (driven by SqQuotationRecord)
// ═════════════════════════════════════════════════════════════════════════════
class _ApiQuotationDetailSheet extends StatelessWidget {
  final String recordId;
  const _ApiQuotationDetailSheet({required this.recordId});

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
    Color? valueColor,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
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
              color:
                  valueColor ??
                  (accent ? AppColors.primaryLight : AppColors.textDark),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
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

  Widget _itemBox(BuildContext context, SalesQuotationProvider provider, String recordId, List<SqQuotationSubItem> items, SqQuotationRecord record) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].pname,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
                      onPressed: () => _showEditDialog(context, provider, recordId, i, items[i]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                      onPressed: () => _showDeleteDialog(context, provider, recordId, i),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Builder(
                  builder: (_) {
                    final isIncTax = record.mtax == '1' || record.mtax.toLowerCase().contains('include');
                    final isCgst = record.mtaxType == '1' || record.mtaxType.toLowerCase().contains('cgst') || record.mtaxType.toLowerCase().contains('local');
                    final lineTotal = items[i].calcTotal(isIncludeTax: isIncTax, isCgstSgst: isCgst);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Price: Rs. ${items[i].price.toStringAsFixed(2)}  •  Qty: ${items[i].qty.toStringAsFixed(0)}  •  Disc: Rs. ${items[i].disc.toStringAsFixed(2)}  •  Tax: ${items[i].taxPer.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMid,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rs. ${lineTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  void _showDeleteDialog(BuildContext context, SalesQuotationProvider provider, String recordId, int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Item',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: const Text(
          'Are you sure you want to delete this item? This action will update the totals.',
          style: TextStyle(color: AppColors.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteQuotationSubItem(recordId, itemIndex);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
    BuildContext context,
    SalesQuotationProvider provider,
    String recordId,
    int itemIndex,
    SqQuotationSubItem item,
  ) {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(2));
    final discCtrl = TextEditingController(text: item.disc.toStringAsFixed(2));
    final taxCtrl = TextEditingController(text: item.taxPer.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Edit Item',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product Name',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  item.pname,
                  style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Price (Rs.)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Discount (Rs.)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: discCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tax (%)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: taxCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              double price = double.tryParse(priceCtrl.text) ?? 0;
              double disc = double.tryParse(discCtrl.text) ?? 0;
              double taxPer = double.tryParse(taxCtrl.text) ?? 0;
              provider.editQuotationSubItem(recordId, itemIndex, price, disc, taxPer);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SalesQuotationProvider>(
      builder: (context, provider, child) {
        final recordIndex = provider.quotationList.indexWhere((r) => r.id == recordId);
        if (recordIndex == -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pop();
          });
          return const SizedBox.shrink();
        }
        final record = provider.quotationList[recordIndex];

        final dueColor = record.dueAmount > 0
            ? AppColors.red
            : record.dueAmount < 0
            ? AppColors.green
            : AppColors.textDark;

        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          maxChildSize: 0.95,
          minChildSize: 0.45,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF4F6F9),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // ── Header ───────────────────────────────────────────────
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
                                record.quotationNo,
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
                                    record.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    record.mobile,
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
                                  'Rs. ${record.calcGrandTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                if (record.refr.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      record.refr,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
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
                // ── Scrollable content ────────────────────────────────────
                Expanded(
                  child: ListView(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                    children: [
                      _sectionLabel('CUSTOMER DETAILS'),
                      _infoBox([
                        _infoRow('Customer Name', record.name),
                        _infoRow('Phone', record.mobile, accent: true),
                        if (record.address.isNotEmpty)
                          _infoRow('Address', record.address),
                        _infoRow('Customer ID', record.cusId),
                      ]),
                      _sectionLabel('QUOTATION INFO'),
                      _infoBox([
                        _infoRow('Quotation No', record.quotationNo, accent: true),
                        _infoRow('Date', record.formattedDate),
                        _infoRow(
                          'Valid Until',
                          record.formattedDueDate,
                          accent: true,
                        ),
                        if (record.refr.isNotEmpty)
                          _infoRow('Reference', record.refr),

                      ]),
                      if (record.items.isNotEmpty) ...[
                        _sectionLabel('QUOTATION ITEMS'),
                        _itemBox(context, provider, recordId, record.items, record),
                      ],
                      _sectionLabel('PAYMENT & FINANCIALS'),
                      _infoBox([
                        _infoRow(
                          'Total After Tax',
                          'Rs. ${record.calcGrandTotal.toStringAsFixed(2)}',
                          accent: true,
                        ),
                        _infoRow(
                          'Tax Total',
                          'Rs. ${record.calcTaxTotal.toStringAsFixed(2)}',
                        ),
                        _infoRow(
                          'Discount',
                          'Rs. ${record.calcDiscountTotal.toStringAsFixed(2)}',
                        ),
                        _infoRow(
                          'Round',
                          'Rs. ${double.tryParse(record.round)?.toStringAsFixed(2) ?? record.round}',
                        ),
                        _infoRow(
                          'Amount Paid',
                          'Rs. ${record.paidAmount.toStringAsFixed(2)}',
                        ),
                        _infoRow(
                          'Amount Due',
                          'Rs. ${record.dueAmount.toStringAsFixed(2)}',
                          valueColor: dueColor,
                        ),
                        if (record.payType.isNotEmpty)
                          _infoRow('Pay Type', record.payType),
                        if (record.payAcc.isNotEmpty)
                          _infoRow('Pay Account', record.payAcc),
                      ]),
                      const SizedBox(height: 8),
                    ],

                  ),
                ),
                // ── Bottom action bar ─────────────────────────────────────
                Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    12 + MediaQuery.of(context).padding.bottom,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _downloadAndOpenQuotation(context, record),
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Download'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryLight,
                            side: const BorderSide(
                              color: AppColors.primaryLight,
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _shareQuotation(context, record),
                          icon: const Icon(Icons.share_outlined, size: 18),
                          label: const Text('Share'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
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

  Future<File?> _downloadFile(BuildContext context, String url, String filename) async {
    bool dialogDismissed = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primaryLight),
                SizedBox(width: 16),
                Text('Downloading quotation...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (context.mounted) {
        Navigator.pop(context);
        dialogDismissed = true;
      }

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final isPdf = bytes.length >= 4 &&
            bytes[0] == 0x25 && // %
            bytes[1] == 0x50 && // P
            bytes[2] == 0x44 && // D
            bytes[3] == 0x46;   // F

        if (isPdf) {
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(bytes);
          return file;
        } else {
          String errorMessage = 'Server did not return a valid PDF file.';
          try {
            final decoded = utf8.decode(bytes);
            debugPrint('❌ [Download] Server returned non-PDF: $decoded');
            final json = jsonDecode(decoded);
            if (json is Map && json.containsKey('message')) {
              errorMessage = json['message'].toString();
            }
          } catch (e) {
            debugPrint('❌ [Download] Could not decode server response: $e');
          }
          if (context.mounted) _showErrorSnack(context, errorMessage);
        }
      } else {
        if (context.mounted) _showErrorSnack(context, 'Server returned error: ${response.statusCode}');
      }
    } catch (e) {
      if (context.mounted && !dialogDismissed) {
        Navigator.pop(context);
      }
      if (context.mounted) {
        _showErrorSnack(context, 'Failed to download file: $e');
      }
    }
    return null;
  }

  void _showErrorSnack(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: AppColors.red),
            SizedBox(width: 8),
            Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareQuotation(BuildContext context, SqQuotationRecord record) async {
    if (record.printUrl.isEmpty) {
      _showErrorSnack(context, 'Print URL not available');
      return;
    }
    await Share.share(
      'Quotation No: ${record.quotationNo}\nView details here: ${record.printUrl}',
      subject: 'Sales Quotation ${record.quotationNo}',
    );
  }

  Future<void> _downloadAndOpenQuotation(BuildContext context, SqQuotationRecord record) async {
    if (record.printUrl.isEmpty) {
      _showErrorSnack(context, 'Print URL not available');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PDFViewerScreen(
          url: record.printUrl,
          title: record.quotationNo,
        ),
      ),
    );
  }
}

