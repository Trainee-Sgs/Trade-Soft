import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Provider/grn_provider.dart';
import 'package:trade_soft/shared_preference.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';

// ── Colors ────────────────────────────────────────────────────────────────────
class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Color(0xFFF4F6F9);
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFAABBCC);
  static const border       = Color(0xFFE2E8F0);
  static const red          = Color(0xFFDC3545);
  static const green        = Color(0xFF28A745);
  static const cyan         = Color(0xFF17A2B8);
  static const yellow       = Color(0xFFFFC107);
  static const blue         = Color(0xFF007BFF);
  static const stockGreen   = Color(0xFF1B5E20);
  static const stockBg      = Color(0xFFE8F5E9);
}

// ── GRN Item Model ────────────────────────────────────────────────────────────
class GrnItem {
  GrnProductModel? product;
  final priceCtrl      = TextEditingController(text: '');
  final salesPriceCtrl = TextEditingController(text: '');
  final discCtrl       = TextEditingController(text: '0');
  final batchCtrl      = TextEditingController(text: '');
  String discType      = '%';
  final qtyCtrl        = TextEditingController(text: '1');
  String taxPct        = '0';
  bool isIncludeTax    = true;

  double get price      => double.tryParse(priceCtrl.text)      ?? 0;
  double get salesPrice => double.tryParse(salesPriceCtrl.text) ?? 0;
  double get qty        => double.tryParse(qtyCtrl.text)        ?? 0;
  double get discVal    => double.tryParse(discCtrl.text)       ?? 0;
  double get taxRate    => double.tryParse(taxPct)              ?? 0;
  bool get isDiscPercent {
    final t = discType.trim().toLowerCase();
    return t == '%' || t.contains('%') || t.contains('percent');
  }

  double get discAmt {
    if (isDiscPercent) {
      return (price * qty) * (discVal / 100);
    }
    return discVal;
  }

  double get taxableAmt {
    if (isIncludeTax) {
      return (price - discAmt) * qty / (1 + taxRate / 100);
    } else {
      return (price - discAmt) * qty;
    }
  }

  double get taxAmt {
    if (isIncludeTax) {
      return (price - discAmt) * qty * taxRate / (100 + taxRate);
    } else {
      return (price - discAmt) * qty * taxRate / 100;
    }
  }

  double get total {
    if (isIncludeTax) {
      return (price - discAmt) * qty;
    } else {
      return (price - discAmt) * qty * (1 + taxRate / 100);
    }
  }

  void dispose() {
    priceCtrl.dispose();
    salesPriceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
    batchCtrl.dispose();
  }
}

// =============================================================================
//  GRN PAGE
// =============================================================================
class GrnPage extends StatefulWidget {
  const GrnPage({super.key});
  @override
  State<GrnPage> createState() => _GrnPageState();
}

class _GrnPageState extends State<GrnPage> {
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
  final List<bool> _expanded = [false, true, false, false, false, false];

  int    _grnNumber = 4;
  String get _grnLabel => 'GRN-${_grnNumber.toString().padLeft(4, '0')}';

  // ── Supplier ──────────────────────────────────────────────────────────────
  GrnSupplierModel? _selectedSupplier;
  final _supplierSearchCtrl = TextEditingController();
  final _supplierFocusNode  = FocusNode();
  final _supplierFieldKey   = GlobalKey();
  OverlayEntry? _supplierOverlay;

  final _supplierPhone   = TextEditingController();
  final _supplierAddress = TextEditingController();

  // ── Form fields ───────────────────────────────────────────────────────────
  String   _grnType     = 'Delivery';
  String   _taxType     = '';
  String   _taxMode     = '';
  DateTime _invoiceDate = DateTime.now();

  bool get _isIncludeTax => _taxMode.toLowerCase().contains('include');
  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      for (final item in _items) {
        item.isIncludeTax = _isIncludeTax;
      }
    });
  }

  final _invoiceNoCtrl = TextEditingController();
  final _freightCtrl   = TextEditingController(text: '0');
  final _othersCtrl    = TextEditingController(text: '0');
  final _remarkCtrl    = TextEditingController();
  final String _roundOff     = 'None';

  // ── Stock location & overall discount ─────────────────────────────────────
  final _stockLocCtrl    = TextEditingController();
  final _overallDiscCtrl = TextEditingController(text: '0');
  String _overallDiscType = '%';

  // ── Payment ───────────────────────────────────────────────────────────────
  String _paymentMethod = 'CASH';
  final _amountPaidCtrl = TextEditingController(text: '0');

  double get _amountPaid => double.tryParse(_amountPaidCtrl.text) ?? 0;
  double get _amountDue  => _grandTotal - _amountPaid;

  // ── Payment & Delivery section ────────────────────────────────────────────
  final _adjustmentCtrl  = TextEditingController(text: '0');
  final _addLessCtrl     = TextEditingController(text: '0');
  final _roundCtrl       = TextEditingController(text: '0');
  String _deliveryOn     = 'Items Delivery On';

  double get _adjustment   => double.tryParse(_adjustmentCtrl.text) ?? 0;
  double get _addLess      => double.tryParse(_addLessCtrl.text)    ?? 0;
  double get _round        => double.tryParse(_roundCtrl.text)      ?? 0;
  double get _finalTotal   => _grandTotal + _adjustment + _addLess + _round + _freight + _others;
  double get _amountDueFinal => _finalTotal - _amountPaid;

  // ── Items ─────────────────────────────────────────────────────────────────
  final List<GrnItem> _items = [];

  // ── View list search ──────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  String _query = '';

  // ── Totals ────────────────────────────────────────────────────────────────
  double get _subTotal    => _items.fold(0.0, (s, i) => s + i.taxableAmt);
  double get _totalTax    => _items.fold(0.0, (s, i) => s + i.taxAmt);
  double get _freight     => double.tryParse(_freightCtrl.text) ?? 0;
  double get _others      => double.tryParse(_othersCtrl.text)  ?? 0;
  double get _overallDisc => double.tryParse(_overallDiscCtrl.text) ?? 0;
  double get _grandTotal  => _subTotal + _totalTax;

  bool get _isIgst => _taxType.toUpperCase().contains('IGST');

  int get _mtaxTypeId {
    final provider = context.read<GrnProvider>();
    final found = provider.getTaxTypeByName(_taxType);
    return found?.id ?? 0;
  }

  // ── Build type-78 data list ───────────────────────────────────────────────
  List<SaveGrnSubItem> get _buildSubdata {
    final mtaxType = _mtaxTypeId; // 1 = CGST/SGST, 2 = IGST
    final bool isBackendIncludeTax = (mtaxType == 1);

    return _items.where((i) => i.product != null).map((item) {
      final double dis = item.discType == '%' ? item.discVal : 0.0;
      final double discAmt = item.discAmt;

      // The backend API (type 78) behaves differently depending on mtax_type:
      // - mtax_type = 1 (CGST/SGST) always calculates tax as "Include Tax"
      // - mtax_type = 2 (IGST) always calculates tax as "Exclude Tax"
      double priceToSend;
      if (isBackendIncludeTax) {
        if (item.isIncludeTax) {
          // Frontend: Include, Backend: Include. Send original price.
          priceToSend = item.price;
        } else {
          // Frontend: Exclude, Backend: Include. Send forward-calculated price.
          priceToSend = (item.price - discAmt) * (1 + item.taxRate / 100) + discAmt;
        }
      } else {
        if (item.isIncludeTax) {
          // Frontend: Include, Backend: Exclude. Send back-calculated price.
          priceToSend = (item.price - discAmt) / (1 + item.taxRate / 100) + discAmt;
        } else {
          // Frontend: Exclude, Backend: Exclude. Send original price.
          priceToSend = item.price;
        }
      }

      return SaveGrnSubItem(
        pname:   item.product!.name,
        batch:   item.batchCtrl.text.trim(),
        batchid: '',
        price:   priceToSend,
        qty:     item.qty,
        dis:     dis,
        disc:    discAmt,
        taxPer:  item.taxRate,
      );
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  INIT
  // ─────────────────────────────────────────────────────────────────────────
  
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final grnProvider = context.read<GrnProvider>();
      grnProvider.fetchTaxTypes();
      grnProvider.fetchTaxModes();
      grnProvider.fetchLocations();
      grnProvider.fetchGrnList();
      grnProvider.addListener(_onProviderChanged);
    });

    _supplierFocusNode.addListener(() {
      if (!_supplierFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 150), () {
          _removeSupplierOverlay();
          if (_selectedSupplier != null &&
              _supplierSearchCtrl.text != _selectedSupplier!.name) {
            _supplierSearchCtrl.text = _selectedSupplier!.name;
          }
        });
      }
    });
  }

  void _onProviderChanged() {
    if (!mounted) return;
    final provider = context.read<GrnProvider>();
    if (_taxType.isEmpty && provider.taxTypes.isNotEmpty) {
      setState(() => _taxType = provider.taxTypes.first.name);
    }
    if (_taxMode.isEmpty && provider.taxModes.isNotEmpty) {
      _updateTaxMode(provider.taxModes.first.name);
    }
    if (provider.grnList.isNotEmpty) {
      final maxId = provider.grnList.map((r) => r.id).fold(0, (max, id) => id > max ? id : max);
      if (_grnNumber <= maxId) {
        setState(() => _grnNumber = maxId + 1);
      }
    }
    if (_supplierOverlay != null) {
      _supplierOverlay!.markNeedsBuild();
    }
  }

  @override
  void deactivate() {
    _removeSupplierOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    try {
      context.read<GrnProvider>().removeListener(_onProviderChanged);
    } catch (_) {}
    try {
      context.read<GrnProvider>().clearProductSearch();
    } catch (_) {}
    context.read<GrnProvider>().clearSuppliers();
    _supplierSearchCtrl.dispose();
    _supplierFocusNode.dispose();
    _supplierPhone.dispose();
    _supplierAddress.dispose();
    _invoiceNoCtrl.dispose();
    _freightCtrl.dispose();
    _othersCtrl.dispose();
    _remarkCtrl.dispose();
    _searchCtrl.dispose();
    _stockLocCtrl.dispose();
    _overallDiscCtrl.dispose();
    _amountPaidCtrl.dispose();
    _adjustmentCtrl.dispose();
    _addLessCtrl.dispose();
    _roundCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ── Supplier overlay ──────────────────────────────────────────────────────
  void _removeSupplierOverlay() {
    if (_supplierOverlay != null) {
      final entry = _supplierOverlay;
      _supplierOverlay = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (entry != null && entry.mounted) {
          entry.remove();
          entry.dispose();
        }
      });
    }
  }

  void _showSupplierOverlay() {
    _removeSupplierOverlay();
    _supplierOverlay = OverlayEntry(
      builder: (ctx) {
        final renderBox =
        _supplierFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox == null) return const SizedBox.shrink();
        final fieldSize   = renderBox.size;
        final fieldOffset = renderBox.localToGlobal(Offset.zero);

        final provider      = context.read<GrnProvider>();
        final isLoading     = provider.suppliersLoading;
        final hasError      = provider.suppliersError != null;
        final results       = provider.suppliers;
        final showSomething = isLoading || hasError || results.isNotEmpty;
        if (!showSomething) return const SizedBox.shrink();

        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                _removeSupplierOverlay();
                _supplierFocusNode.unfocus();
              },
              behavior: HitTestBehavior.translucent,
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left:  fieldOffset.dx,
            top:   fieldOffset.dy + fieldSize.height + 4,
            width: fieldSize.width,
            child: Material(
              elevation:    12,
              borderRadius: BorderRadius.circular(10),
              shadowColor:  Colors.black26,
              color:        const Color(0xFFEEF0F3),
              child: Container(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _supplierDropdownContent(
                        isLoading, hasError, results, provider),
                  ),
                ),
              ),
            ),
          ),
        ]);
      },
    );
    Overlay.of(context).insert(_supplierOverlay!);
  }

  Widget _supplierDropdownContent(
      bool isLoading,
      bool hasError,
      List<GrnSupplierModel> results,
      GrnProvider provider,
      ) {
    if (isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(children: const [
          SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primaryLight),
          ),
          SizedBox(width: 10),
          Text('Searching suppliers...',
              style: TextStyle(fontSize: 13, color: AppColors.textMid)),
        ]),
      );
    }
    if (hasError) {
      return GestureDetector(
        onTap: () {
          provider.searchSuppliers(_supplierSearchCtrl.text);
          _supplierOverlay?.markNeedsBuild();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(children: [
            const Icon(Icons.refresh_rounded, size: 16, color: AppColors.red),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                provider.suppliersError ?? 'Error — tap to retry',
                style: const TextStyle(fontSize: 13, color: AppColors.red),
              ),
            ),
          ]),
        ),
      );
    }
    if (results.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Text('No suppliers found',
            style: TextStyle(fontSize: 13, color: AppColors.textLight)),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: results.length,
      separatorBuilder: (_, _) =>
      const Divider(height: 1, color: AppColors.border),
      itemBuilder: (_, i) {
        final s          = results[i];
        final isSelected = _selectedSupplier?.id == s.id;
        return InkWell(
          onTap: () {
            _selectSupplier(s);
            _supplierSearchCtrl.text = s.name;
            _removeSupplierOverlay();
            _supplierFocusNode.unfocus();
            context.read<GrnProvider>().clearSuppliers();
          },
          child: Container(
            color: isSelected
                ? AppColors.primaryLight.withOpacity(0.15)
                : const Color(0xFFEEF0F3),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryLight.withOpacity(0.18)
                      : AppColors.bg,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    s.name.isNotEmpty ? s.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColors.primaryLight
                          : AppColors.textMid,
                    ),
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
                      s.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? AppColors.primaryLight : AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (s.mobile.isNotEmpty || s.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        [if (s.mobile.isNotEmpty) s.mobile,
                          if (s.address.isNotEmpty) s.address].join(' · '),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMid),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_rounded,
                    size: 16, color: AppColors.primaryLight),
            ]),
          ),
        );
      },
    );
  }

  void _selectSupplier(GrnSupplierModel s) {
    setState(() {
      _selectedSupplier     = s;
      _supplierPhone.text   = s.mobile;
      _supplierAddress.text = s.address;
    });
  }

  // ── Date picker ───────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
                primary: AppColors.primaryLight)),
        child: child!,
      ),
    );
    if (p != null) setState(() => _invoiceDate = p);
  }

  void _openDetail(GrnRecord rec) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GrnDetailSheet(record: rec),
    );
  }

  // ── Validation ────────────────────────────────────────────────────────────
  String? _validate() {
    if (_selectedSupplier == null &&
        _supplierSearchCtrl.text.trim().isEmpty) {
      return 'Please select a supplier';
    }
    if (_items.isEmpty || _items.every((i) => i.product == null)) {
      return 'Please add at least one item';
    }
    if (_stockLocCtrl.text.trim().isEmpty) {
      return 'Please select a stock location';
    }
    return null;
  }

  // ── Save GRN (type 78) ────────────────────────────────────────────────────
  Future<void> _saveGrn({bool printAfter = false}) async {
    final error = _validate();
    if (error != null) {
      _showToast(error, isError: true);
      return;
    }

    final provider = context.read<GrnProvider>();

    final taxTypeId = _mtaxTypeId;
    final taxInc    = provider.taxIncFromModeName(_taxMode);
    final sType     = _grnType == 'Delivery' ? 1 : 2;

    final dateStr = '${_invoiceDate.year}-'
        '${_invoiceDate.month.toString().padLeft(2, '0')}-'
        '${_invoiceDate.day.toString().padLeft(2, '0')}';

    final rawTotal  = _subTotal + _totalTax + _freight + _others;
    final rounded   = rawTotal.roundToDouble();
    final roundDiff = rounded - rawTotal;

    final uidStr = await SessionManager.getUid();
    final uid    = int.tryParse(uidStr) ?? 0;

    final locId = provider.locations
        .where((l) => l.name.trim() == _stockLocCtrl.text.trim())
        .map((l) => l.id.toString())
        .firstOrNull ?? _stockLocCtrl.text.trim();

    final req = SaveGrnRequest(
      uid:        uid,
      sType:      sType,
      mtaxType:   taxTypeId,
      taxInc:     taxInc,
      name:       _supplierSearchCtrl.text.trim(),
      mobile:     _supplierPhone.text.trim(),
      address:    _supplierAddress.text.trim(),
      date:       dateStr,
      refr:       _invoiceNoCtrl.text.trim(),
      freight:    _freight,
      other:      _others,
      discount:   _overallDisc,
      round:      roundDiff,
      stockLoc:   locId,
      amountPaid: _amountPaid,
      data:       _buildSubdata,
    );

    final result = await provider.saveGrn(req);

    if (!mounted) return;

    if (result.success) {
      final id  = result.insertId ?? 0;
      final due = result.amountDue ?? 0;
      final duePart = due != 0
          ? '  |  Due: ₹ ${due.toStringAsFixed(2)}'
          : '';
      _showToast(
        'GRN-${id.toString().padLeft(4, '0')} saved successfully$duePart',
        isError: false,
      );
      setState(() {
        _grnNumber = id + 1;
        if (!printAfter) _tab = 1;
      });
    } else {
      _showToast(result.message, isError: true);
    }
  }

  void _showToast(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      backgroundColor: isError ? AppColors.red : AppColors.green,
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: isError ? 4 : 2),
    ));
  }

  // ── Common widgets ────────────────────────────────────────────────────────
  Widget _lbl(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(children: [
      Text(t, style: const TextStyle(
          fontSize: 11.5, fontWeight: FontWeight.w500,
          color: AppColors.textMid)),
      if (trailing != null) ...[
        const SizedBox(width: 6),
        Flexible(child: trailing),
      ],
    ]),
  );

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border)),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border)),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.5)),
  );

  Widget _tf(TextEditingController c, String hint,
      {TextInputType kb = TextInputType.text,
        int lines = 1,
        VoidCallback? onChange}) =>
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
        items: opts
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _dateFld(DateTime dt) => GestureDetector(
    onTap: _pickDate,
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
        Text(_fmtDate(dt),
            style: const TextStyle(
                fontSize: 13.5, color: AppColors.textDark)),
      ]),
    ),
  );

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-${d.year}';

  Widget _row2(Widget a, Widget b) => Row(children: [
    Expanded(child: a),
    const SizedBox(width: 12),
    Expanded(child: b),
  ]);

  Widget _loadingFieldWidget(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border)),
    child: Row(children: [
      const SizedBox(
          width: 16, height: 16,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: AppColors.primaryLight)),
      const SizedBox(width: 10),
      Text(label,
          style: const TextStyle(fontSize: 13, color: AppColors.textLight)),
    ]),
  );

  Widget _retryFieldWidget(String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF0F0),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.red.withOpacity(0.4))),
          child: Row(children: [
            const Icon(Icons.refresh_rounded, size: 16, color: AppColors.red),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(fontSize: 13, color: AppColors.red)),
          ]),
        ),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: onChange != null ? (_) => onChange() : null,
            style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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

  // ── Tax Type Dropdown ─────────────────────────────────────────────────────
  Widget _taxTypeDropdown() {
    return Consumer<GrnProvider>(
      builder: (context, provider, _) {
        final taxTypes  = provider.taxTypes;
        final isLoading = provider.taxTypesLoading;
        final hasError  = provider.taxTypesError != null;

        if (isLoading) return _loadingFieldWidget('Loading...');
        if (hasError && taxTypes.isEmpty) {
          return _retryFieldWidget('Failed to load — tap to retry',
                  () => provider.fetchTaxTypes());
        }
        if (taxTypes.isEmpty) {
          return _dd('CGST/SGST', ['CGST/SGST', 'IGST', 'No Tax'],
                  (v) => setState(() => _taxType = v ?? 'CGST/SGST'));
        }

        final names        = taxTypes.map((t) => t.name).toList();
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
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: AppColors.textMid),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((name) => DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  // ── Tax Mode Dropdown ─────────────────────────────────────────────────────
  Widget _taxModeDropdown() {
    return Consumer<GrnProvider>(
      builder: (context, provider, _) {
        final taxModes  = provider.taxModes;
        final isLoading = provider.taxModesLoading;
        final hasError  = provider.taxModesError != null;

        if (isLoading) return _loadingFieldWidget('Loading...');
        if (hasError && taxModes.isEmpty) {
          return _retryFieldWidget('Failed to load — tap to retry',
                  () => provider.fetchTaxModes());
        }
        if (taxModes.isEmpty) {
          return _dd('Exclude Tax', ['Exclude Tax', 'Include Tax'],
                  (v) => _updateTaxMode(v ?? 'Exclude Tax'));
        }

        final names        = taxModes.map((t) => t.name).toList();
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
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: AppColors.textMid),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((name) => DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  // ── Stock Location Dropdown ───────────────────────────────────────────────
  Widget _stockLocationDropdown() {
    return Consumer<GrnProvider>(
      builder: (context, provider, _) {
        if (provider.locationsLoading) {
          return _loadingFieldWidget('Loading Locations...');
        }
        if (provider.locationsError != null && provider.locations.isEmpty) {
          return _retryFieldWidget(
              'Failed to load — tap to retry', () => provider.fetchLocations());
        }
        if (provider.locations.isEmpty) {
          return _dd(
              _stockLocCtrl.text.isEmpty ? 'Main Location' : _stockLocCtrl.text,
              ['Main Location'],
                  (v) => setState(() => _stockLocCtrl.text = v ?? 'Main Location'));
        }
        final names = provider.locations.map((l) => l.name.trim()).toList();
        final validCurrent = names.contains(_stockLocCtrl.text.trim())
            ? _stockLocCtrl.text.trim()
            : names.first;
        if (validCurrent != _stockLocCtrl.text) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _stockLocCtrl.text = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _stockLocCtrl.text = v);
          },
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 18, color: AppColors.textMid),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );
      },
    );
  }

  // ── Tax badge ─────────────────────────────────────────────────────────────
  Widget _taxBadge(int tax) {
    final color   = tax == 0 ? AppColors.stockGreen : AppColors.primaryLight;
    final bgColor = tax == 0 ? AppColors.stockBg    : const Color(0xFFE3F2FD);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Text('Tax: $tax%',
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }

  // ── Supplier Search Field ─────────────────────────────────────────────────
  Widget _supplierSearchField() => TextField(
    key: _supplierFieldKey,
    controller: _supplierSearchCtrl,
    focusNode: _supplierFocusNode,
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec('Search by name, phone or ID...').copyWith(
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 12, right: 6),
        child: Icon(Icons.search_rounded, size: 18, color: AppColors.textMid),
      ),
      prefixIconConstraints: const BoxConstraints(),
      suffixIcon: _supplierSearchCtrl.text.isNotEmpty
          ? GestureDetector(
        onTap: () {
          setState(() {
            _selectedSupplier = null;
            _supplierSearchCtrl.clear();
            _supplierPhone.clear();
            _supplierAddress.clear();
          });
          context.read<GrnProvider>().clearSuppliers();
          _removeSupplierOverlay();
          _supplierFocusNode.unfocus();
        },
        child: const Icon(Icons.close_rounded,
            size: 17, color: AppColors.textLight),
      )
          : const Icon(Icons.keyboard_arrow_down_rounded,
          size: 18, color: AppColors.textMid),
    ),
    onChanged: (v) {
      setState(() {});
      if (v.trim().isEmpty) {
        context.read<GrnProvider>().clearSuppliers();
        _removeSupplierOverlay();
      } else {
        context.read<GrnProvider>().searchSuppliers(v);
        _showSupplierOverlay();
      }
    },
    onTap: () {
      if (_supplierSearchCtrl.text.trim().isNotEmpty &&
          _supplierOverlay == null) {
        context.read<GrnProvider>().searchSuppliers(_supplierSearchCtrl.text);
        _showSupplierOverlay();
      }
    },
  );

  // ── Overall Discount Field ────────────────────────────────────────────────
  Widget _overallDiscountField() => Container(
    decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border)),
    child: Row(children: [
      SizedBox(
        width: 72,
        child: DropdownButtonFormField<String>(
          value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == _overallDiscType || o['value'] == _overallDiscType))
              ? (_discountOptions.firstWhere((o) => o['label'] == _overallDiscType || o['value'] == _overallDiscType, orElse: () => _discountOptions.first)['label'])
              : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : _overallDiscType),
          isExpanded: true,
          onChanged: (v) => setState(() => _overallDiscType = v!),
          icon: const Icon(Icons.arrow_drop_down_rounded,
              size: 16, color: AppColors.textMid),
          style: const TextStyle(fontSize: 13, color: AppColors.textDark),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          items: (_discountOptions.isNotEmpty
                  ? _discountOptions.map((e) => e['label']!).toList()
                  : ['%', '₹'])
              .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        ),
      ),
      Container(width: 1, height: 38, color: AppColors.border),
      Expanded(
        child: TextField(
          controller: _overallDiscCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: const InputDecoration(
            hintText: '0',
            hintStyle: TextStyle(color: AppColors.textLight, fontSize: 13),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
      ),
    ]),
  );

  // ── Accordion ─────────────────────────────────────────────────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 6, bottom: 4),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border)),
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
                    if (mounted) _supplierFocusNode.requestFocus();
                  });
                }
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

  // ── Summary row ───────────────────────────────────────────────────────────
  Widget _summaryRow(String label, String value,
      {bool bold = false, Color? color}) =>
      Row(children: [
        Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMid,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontSize: bold ? 15 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color ?? AppColors.textDark)),
      ]);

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
                offset: const Offset(0, 2))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(12)),
              border: const Border(
                  bottom: BorderSide(color: AppColors.border))),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5)),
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
            const SizedBox(width: 6),
            if (item.batchCtrl.text.trim().isNotEmpty)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                    color: AppColors.yellow.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                        color: AppColors.yellow.withOpacity(0.5))),
                child: Text('Batch: ${item.batchCtrl.text.trim()}',
                    style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7B5C00))),
              ),
            _taxBadge(item.product!.tax),
          ]),
        ),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(
                child: _previewCell(
                    'Price', '₹ ${item.price.toStringAsFixed(2)}')),
            const VerticalDivider(
                width: 1, thickness: 1, color: AppColors.border),
            Expanded(
                child: _previewCell(
                    'Sales Price', '₹ ${item.salesPrice.toStringAsFixed(2)}')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(
                child: _previewCell('Qty', item.qty.toStringAsFixed(0))),
            const VerticalDivider(
                width: 1, thickness: 1, color: AppColors.border),
            Expanded(
                child: _previewCell(
                  'Discount',
                  item.discAmt > 0
                      ? '₹ ${item.discAmt.toStringAsFixed(2)}'
                      : '–',
                )),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tax Amt',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('₹ ${item.taxAmt.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMid)),
            ]),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Total',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('₹ ${item.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ]),
            const SizedBox(width: 12),
            GestureDetector(
              // FIX: Do NOT call item.dispose() here.
              // _GrnPageState.dispose() owns the lifecycle of all _items.
              // Calling dispose() here then trying to use the controllers
              // (e.g. in a rebuild triggered by setState) causes the crash.
              onTap: () => setState(() { _items.removeAt(i); }),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.red.withOpacity(0.25))),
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: const BoxDecoration(
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(12))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_outlined, size: 14, color: AppColors.primaryLight),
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
          style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark)),
    ]),
  );

  // ── Add / Edit Item Bottom Sheet ──────────────────────────────────────────
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit   = existingIndex != null;
    final workItem = isEdit
        ? _items[existingIndex]
        : (GrnItem()..isIncludeTax = _isIncludeTax);

    final productSearchCtrl =
    TextEditingController(text: workItem.product?.name ?? '');
    final productFocusNode = FocusNode();

    // Track whether the new item was actually saved into _items
    bool itemWasSaved = false;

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
            return Consumer<GrnProvider>(
              builder: (ctx, provider, _) {
                final results   = provider.productSearchResults;
                final isLoading = provider.productSearchLoading;
                final error     = provider.productSearchError;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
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
                      child: Row(children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 12, right: 8),
                          child: Icon(Icons.search_rounded,
                              size: 18, color: AppColors.textMid),
                        ),
                        Expanded(
                          child: TextField(
                            controller: productSearchCtrl,
                            focusNode: productFocusNode,
                            style: const TextStyle(
                                fontSize: 13.5, color: AppColors.textDark),
                            decoration: const InputDecoration(
                              hintText: 'Search product...',
                              hintStyle: TextStyle(
                                  color: AppColors.textLight, fontSize: 13),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                              EdgeInsets.symmetric(vertical: 12),
                              filled: false,
                            ),
                            onTap: () {
                              provider.searchProductsOnline(
                                  query: productSearchCtrl.text);
                              setSheetState(() => showDropdown = true);
                            },
                            onChanged: (v) {
                              provider.searchProductsOnline(query: v);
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
                              workItem.salesPriceCtrl.clear();
                              workItem.qtyCtrl.text = '1';
                              workItem.taxPct = '0';
                              workItem.batchCtrl.clear();
                              productSearchCtrl.clear();
                              provider.clearProductSearch();
                              setSheetState(() => showDropdown = false);
                              setState(() {});
                            } else {
                              provider.searchProductsOnline(
                                  query: productSearchCtrl.text);
                              setSheetState(() => showDropdown = !showDropdown);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12, left: 6),
                            child: workItem.product != null ||
                                productSearchCtrl.text.isNotEmpty
                                ? const Icon(Icons.close_rounded,
                                size: 17, color: AppColors.textLight)
                                : AnimatedRotation(
                              turns: showDropdown ? 0.5 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: AppColors.textMid),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    if (showDropdown)
                      Container(
                        constraints: const BoxConstraints(maxHeight: 220),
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
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primaryLight,
                              ),
                            ),
                          ),
                        )
                            : error != null
                            ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(error,
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.red)),
                        )
                            : results.isEmpty
                            ? const SizedBox.shrink()
                            : ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(8)),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: results.length,
                            separatorBuilder: (_, _) =>
                            const Divider(
                                height: 1,
                                color: AppColors.border),
                            itemBuilder: (_, i) {
                              final p = results[i];
                              final isSelected =
                                  workItem.product?.id == p.id;
                              return InkWell(
                                onTap: () {
                                  workItem.product = p;
                                  workItem.taxPct =
                                      p.tax.toString();
                                  productSearchCtrl.text = p.name;
                                  productFocusNode.unfocus();
                                  provider.clearProductSearch();
                                  setSheetState(
                                          () => showDropdown = false);
                                  setState(() {});
                                },
                                child: Container(
                                  color: isSelected
                                      ? AppColors.primaryLight
                                      .withOpacity(0.15)
                                      : const Color(0xFFEEF0F3),
                                  padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12),
                                  child: Row(children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primaryLight
                                            .withOpacity(0.15)
                                            : AppColors.bg,
                                        borderRadius:
                                        BorderRadius.circular(
                                            8),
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
                                                : AppColors
                                                .textMid,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                        mainAxisSize:
                                        MainAxisSize.min,
                                        children: [
                                          Text(p.name,
                                              maxLines: 1,
                                              overflow: TextOverflow
                                                  .ellipsis,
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
                                              )),
                                          const SizedBox(height: 2),
                                          Text(
                                            'ID: ${p.id}  •  Tax: ${p.tax}%',
                                            style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors
                                                    .textMid),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: AppColors
                                              .primaryLight),
                                  ]),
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
            child: Row(children: [
              Flexible(
                child: Text(t,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMid)),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing,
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

          final taxOptions = ['0', '5', '12', '18', '28'];
          final currentTax = taxOptions.contains(workItem.taxPct)
              ? workItem.taxPct
              : '0';
          final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

          return PopScope(
            canPop: true,
            onPopInvoked: (didPop) {
              context.read<GrnProvider>().clearProductSearch();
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
                          MediaQuery.of(sheetCtx).size.height * 0.92),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4F6F9),
                        borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child:
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(20)),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Row(children: [
                            const Icon(Icons.inventory_2_outlined,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(isEdit ? 'Edit Item' : 'Add Item',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.pop(sheetCtx),
                              child: const Icon(Icons.close_rounded,
                                  color: Colors.white, size: 22),
                            ),
                          ]),
                        ),
                        Flexible(
                            child: SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                                child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      lbl('Goods & Services Description'),
                                      productField(),
                                      const SizedBox(height: 12),
                                      lbl('Batch No'),
                                      tf(workItem.batchCtrl, 'e.g. B001'),
                                      const SizedBox(height: 12),
                                      Row(children: [
                                        Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  lbl('Price (₹)'),
                                                  tf(workItem.priceCtrl, '0.00',
                                                      kb: const TextInputType
                                                          .numberWithOptions(
                                                          decimal: true)),
                                                ])),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  lbl('Sales Price (₹)'),
                                                  tf(workItem.salesPriceCtrl,
                                                      '0.00',
                                                      kb: const TextInputType
                                                          .numberWithOptions(
                                                          decimal: true)),
                                                ])),
                                      ]),
                                      const SizedBox(height: 12),
                                      Row(children: [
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
                                                            color:
                                                            AppColors.border)),
                                                    child: Row(children: [
                                                      SizedBox(
                                                        width: 66,
                                                        child:
                                                        DropdownButtonFormField<
                                                            String>(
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
                                                              color: AppColors
                                                                  .textMid),
                                                          style: const TextStyle(
                                                              fontSize: 13,
                                                              color: AppColors
                                                                  .textDark),
                                                          decoration:
                                                          const InputDecoration(
                                                            contentPadding:
                                                            EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 12),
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
                                                              .map((e) =>
                                                              DropdownMenuItem(
                                                                  value: e,
                                                                  child:
                                                                  Text(
                                                                    e,
                                                                    overflow: TextOverflow.ellipsis,
                                                                    maxLines: 1,
                                                                    softWrap: false,
                                                                  )))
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
                                                          keyboardType:
                                                          const TextInputType
                                                              .numberWithOptions(
                                                              decimal: true),
                                                          onChanged: (_) =>
                                                              rebuild(),
                                                          style: const TextStyle(
                                                              fontSize: 13.5,
                                                              color:
                                                              AppColors.textDark),
                                                          decoration:
                                                          const InputDecoration(
                                                            hintText: '0',
                                                            hintStyle: TextStyle(
                                                                color: AppColors
                                                                    .textLight,
                                                                fontSize: 13),
                                                            contentPadding:
                                                            EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                                vertical: 12),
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
                                                    ]),
                                                  ),
                                                ])),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  lbl('Quantity'),
                                                  tf(workItem.qtyCtrl, '0',
                                                      kb: const TextInputType
                                                          .numberWithOptions(
                                                          decimal: true)),
                                                ])),
                                      ]),
                                      const SizedBox(height: 12),
                                      lbl('Tax (%)',
                                          trailing: workItem.product != null
                                              ? Container(
                                            padding: const EdgeInsets
                                                .symmetric(
                                                horizontal: 6,
                                                vertical: 2),
                                            decoration: BoxDecoration(
                                              color:
                                              const Color(0xFFE3F2FD),
                                              borderRadius:
                                              BorderRadius.circular(
                                                  4),
                                            ),
                                            child: Text(
                                              'Auto: ${workItem.product!.tax}%',
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AppColors
                                                      .primaryLight,
                                                  fontWeight:
                                                  FontWeight.w600),
                                            ),
                                          )
                                              : null),
                                      DropdownButtonFormField<String>(
                                        initialValue: currentTax,
                                        isExpanded: true,
                                        onChanged: (v) {
                                          workItem.taxPct = v!;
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
                                        items: taxOptions
                                            .map((e) => DropdownMenuItem(
                                            value: e, child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                            .toList(),
                                      ),
                                      const SizedBox(height: 14),
                                      Row(children: [
                                        Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 10),
                                              decoration: BoxDecoration(
                                                  color: const Color(0xFFF4F6F9),
                                                  borderRadius:
                                                  BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: AppColors.border)),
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
                                                        '₹ ${workItem.taxAmt.toStringAsFixed(2)}',
                                                        style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                            FontWeight.w600,
                                                            color:
                                                            AppColors.textMid)),
                                                  ]),
                                            )),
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
                                                          .withOpacity(0.18))),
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
                                                        '₹ ${workItem.total.toStringAsFixed(2)}',
                                                        style: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                            FontWeight.w800,
                                                            color:
                                                            AppColors.primary)),
                                                  ]),
                                            )),
                                      ]),
                                      const SizedBox(height: 16),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: workItem.product == null
                                              ? null
                                              : () {
                                            if (!isEdit) {
                                              setState(() {
                                                _items.add(workItem);
                                                itemWasSaved = true;
                                              });
                                            } else {
                                              setState(() {});
                                            }
                                            Navigator.pop(sheetCtx);
                                          },
                                          icon: const Icon(Icons.check_rounded,
                                              size: 18),
                                          label: Text(
                                              isEdit
                                                  ? 'Update Item'
                                                  : 'Save Item',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                            AppColors.primaryLight,
                                            foregroundColor: Colors.white,
                                            disabledBackgroundColor:
                                            AppColors.border,
                                            disabledForegroundColor:
                                            AppColors.textLight,
                                            minimumSize: const Size(
                                                double.infinity, 50),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                BorderRadius.circular(12)),
                                            elevation: 1,
                                          ),
                                        ),
                                      ),
                                    ]))),
                      ]),
                    ),
                  )),
            ),
          );
        },
      ),
    ).whenComplete(() {
      // Always clear product search
      context.read<GrnProvider>().clearProductSearch();
    });
  }

  // ── Tab bar ────────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final r  = sw * 0.020;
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
                        color: _tab == 1 ? Colors.white : AppColors.textMid),
                    SizedBox(width: sw * 0.015),
                    Text('VIEW LIST',
                        style: TextStyle(
                            fontSize: sw * 0.030,
                            fontWeight: FontWeight.w700,
                            color: _tab == 1 ? Colors.white : AppColors.textMid)),
                  ]),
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
                        color: _tab == 0 ? Colors.white : AppColors.textMid),
                    SizedBox(width: sw * 0.015),
                    Text('ADD NEW',
                        style: TextStyle(
                            fontSize: sw * 0.030,
                            fontWeight: FontWeight.w700,
                            color: _tab == 0 ? Colors.white : AppColors.textMid)),
                  ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _grnNumberRow() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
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
              border: Border.all(
                  color: AppColors.primary.withOpacity(0.15))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.tag_rounded,
                size: sw * 0.035, color: AppColors.primaryLight),
            SizedBox(width: sw * 0.015),
            Text('GRN No: ',
                style: TextStyle(
                    fontSize: sw * 0.031,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500)),
            Text(_grnLabel,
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

  // ── Payment & Delivery Body ───────────────────────────────────────────────
  Widget _paymentDeliveryBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row2(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Freight (₹)'),
            _tf(_freightCtrl, '0',
                kb: const TextInputType.numberWithOptions(decimal: true),
                onChange: () => setState(() {})),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Location'),
            _stockLocationDropdown(),
          ]),
        ),
        // const SizedBox(height: 10),
        // _row2(
        //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        //     _lbl('Round Off'),
        //     _prefixField(
        //       prefixLabel: 'Round',
        //       controller: _roundCtrl,
        //       hintText: '0.00',
        //       onChange: () => setState(() {}),
        //     ),
        //   ]),
        //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        //     _lbl('Others (₹)'),
        //     _tf(_othersCtrl, '0',
        //         kb: const TextInputType.numberWithOptions(decimal: true),
        //         onChange: () => setState(() {})),
        //   ]),
        // ),
        const SizedBox(height: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Payment Method'),
            _dd(_paymentMethod,
                ['CASH', 'UPI', 'Bank Transfer', 'Cheque', 'Card'],
                    (v) => setState(() => _paymentMethod = v!)),
          ],
        ),
        const SizedBox(height: 10),
        _lbl('Items Delivery On'),
        _dd(_deliveryOn,
            ['Items Delivery On', 'Items Delivery Off'],
                (v) => setState(() => _deliveryOn = v!)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withOpacity(0.14)),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Sub Total',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              Text('₹ ${_subTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark)),
            ]),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total Tax',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMid)),
              Text('₹ ${_totalTax.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMid)),
            ]),
            const Divider(height: 16, color: AppColors.border),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Grand Total',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textMid)),
              Flexible(
                child: Text('₹ ${_finalTotal.toStringAsFixed(2)}',
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
            ]),
          ]),
        ),
      ],
    );
  }

  // ── Add New Body ──────────────────────────────────────────────────────────
  Widget _addNewBody() {
    final isSaving = context.watch<GrnProvider>().saveLoading;

    return SingleChildScrollView(
      key: const ValueKey('addNew'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        _accordion('GRN Info', 0,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _row2(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('GRN Type'),
                _dd(_grnType, ['Delivery', 'Return'],
                        (v) => setState(() => _grnType = v!)),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Tax Type'),
                _taxTypeDropdown(),
              ]),
            ),
            const SizedBox(height: 10),
            _row2(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Tax Mode'),
                _taxModeDropdown(),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Date'),
                _dateFld(_invoiceDate),
              ]),
            ),
          ]),
        ),

        _accordion('Supplier Details', 1,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            const SizedBox(height: 10),
            _lbl('Address'),
            _tf(_supplierAddress, 'Address', lines: 2),
          ]),
        ),
        _accordion('Order Items', 3,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () => _showItemFormSheet(),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.06),
                    border: Border.all(color: AppColors.primaryLight),
                    borderRadius: BorderRadius.circular(8)),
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
                    ]),
              ),
            ),
            ..._items.asMap().entries
                .where((e) => e.value.product != null)
                .map((e) => _itemPreviewCard(e.key))
                ,
            if (_items.any((i) => i.product != null)) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.12))),
                child: Column(children: [
                  _summaryRow('Sub Total', '₹ ${_subTotal.toStringAsFixed(2)}'),
                  const SizedBox(height: 8),
                  _summaryRow('Total Tax', '₹ ${_totalTax.toStringAsFixed(2)}',
                      color: AppColors.textMid),
                  const SizedBox(height: 8),
                  _summaryRow(
                    'Item Discounts',
                    '- ₹ ${_items.fold(0.0, (s, i) => s + i.discAmt).toStringAsFixed(2)}',
                    color: Colors.redAccent,
                  ),
                  const Divider(height: 16, color: AppColors.border),
                  _summaryRow('Grand Total',
                      '₹ ${_grandTotal.toStringAsFixed(2)}',
                      bold: true, color: AppColors.primary),
                ]),
              ),
            ],
          ]),
        ),

        _accordion('Payment & Delivery', 4, _paymentDeliveryBody()),

        const SizedBox(height: 4),
        _row2(
          OutlinedButton(
            onPressed: isSaving ? null : () => _saveGrn(printAfter: true),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
              side: const BorderSide(color: AppColors.primaryLight),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Save & Print',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
          ElevatedButton(
            onPressed: isSaving ? null : () => _saveGrn(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: isSaving
                ? const SizedBox(
                height: 18, width: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : const Text('Save GRN',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 10),
      ]),
    );
  }

  // ── View List Body ────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final provider  = context.watch<GrnProvider>();
    final isLoading = provider.grnListLoading;
    final error     = provider.grnListError;
    final allList   = provider.grnList;

    final q = _query.toLowerCase().trim();
    final filteredByDate = allList.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    final list = q.isEmpty
        ? filteredByDate
        : filteredByDate.where((r) =>
    r.supplier.toLowerCase().contains(q) ||
        r.address.toLowerCase().contains(q) ||
        r.date.contains(q) ||
        r.poRef.toLowerCase().contains(q)).toList();

    return Column(key: const ValueKey('viewList'), children: [
      Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(
            sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
        child: Row(children: [
          Expanded(child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(sw * 0.022),
                border: Border.all(color: AppColors.border)),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(fontSize: sw * 0.033, color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: 'Search supplier, GRN no, date...',
                hintStyle: TextStyle(
                    color: AppColors.textLight, fontSize: sw * 0.030),
                prefixIcon: Icon(Icons.search_rounded,
                    size: sw * 0.042, color: AppColors.textLight),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                  onTap: () =>
                      setState(() { _searchCtrl.clear(); _query = ''; }),
                  child: Icon(Icons.close_rounded,
                      size: sw * 0.038, color: AppColors.textLight),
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
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => provider.fetchGrnList(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withOpacity(0.15)),
              ),
              child: isLoading
                  ? const SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primaryLight),
              )
                  : const Icon(Icons.refresh_rounded,
                  size: 20, color: AppColors.primaryLight),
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
                      provider.fetchGrnList();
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
                      provider.fetchGrnList();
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
        padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
        child: Row(children: [
          Text('${list.length} record${list.length == 1 ? '' : 's'}',
              style: TextStyle(
                  fontSize: sw * 0.030, color: AppColors.textLight)),
          if (error != null && allList.isEmpty) ...[
            const SizedBox(width: 6),
            Text('• $error',
                style: TextStyle(
                    fontSize: sw * 0.028, color: AppColors.red)),
          ],
        ]),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.border),
      Expanded(
        child: isLoading && allList.isEmpty
            ? const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: AppColors.primaryLight),
            SizedBox(height: 14),
            Text('Loading records...',
                style: TextStyle(fontSize: 13.5, color: AppColors.textMid)),
          ]),
        )
            : error != null && allList.isEmpty
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline_rounded,
                  size: 42, color: AppColors.red),
              const SizedBox(height: 12),
              Text(error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13.5, color: AppColors.textMid)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => provider.fetchGrnList(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ]),
          ),
        )
            : list.isEmpty
            ? Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.receipt_long_outlined,
                size: 48,
                color: AppColors.textLight.withOpacity(0.6)),
            const SizedBox(height: 10),
            Text(
              _query.isNotEmpty
                  ? 'No results for "$_query"'
                  : 'No records found',
              style: TextStyle(
                  fontSize: sw * 0.034, color: AppColors.textLight),
            ),
          ]),
        )
            : RefreshIndicator(
          color: AppColors.primaryLight,
          onRefresh: () => provider.fetchGrnList(),
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
                sw * 0.035, sh * 0.015, sw * 0.035, sh * 0.020),
            itemCount: list.length,
            separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
            itemBuilder: (_, i) => _GrnCard(
              record: list[i],
              onTap: () => _openDetail(list[i]),
              onViewDetails: () => _openDetail(list[i]),
            ),
          ),
        ),
      ),
    ]);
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
          if (_tab == 0) _grnNumberRow(),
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

// =============================================================================
//  GRN CARD
// =============================================================================
class _GrnCard extends StatelessWidget {
  final GrnRecord    record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;

  const _GrnCard({
    required this.record,
    required this.onTap,
    required this.onViewDetails,
  });

  Color get _barColor {
    const colors = [
      Color(0xFF185FA5), Color(0xFF3B6D11),
      Color(0xFF534AB7), Color(0xFFA0522D),
    ];
    return colors[(record.id - 1) % colors.length];
  }

  String _fmtAmt(double amt) {
    final intPart = amt.toStringAsFixed(0);
    String result = ''; int count = 0;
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
    final isReturn = record.grnType == 2;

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
                // Left accent bar
                Container(
                  width: sw * 0.012,
                  color: accent,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sw * 0.030, vertical: sh * 0.016),
                    child: Row(
                      children: [
                        // Main content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Supplier name
                              Text(
                                record.supplier.isNotEmpty ? record.supplier : '—',
                                style: TextStyle(
                                  fontSize: sw * 0.034,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: sh * 0.005),
                              // GRN No + Phone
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
                                      'GRN-${record.id.toString().padLeft(4, '0')}',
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
                              // Ref + Date
                              Wrap(
                                spacing: sw * 0.012,
                                children: [
                                  if (record.poRef.isNotEmpty && record.poRef != '-')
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
                                        'Ref: ${record.poRef}',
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
                        // Right side — total + type badge + view details chevron
                        Column(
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
                            // Type Badge
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.012,
                                vertical: sw * 0.007,
                              ),
                              decoration: BoxDecoration(
                                color: isReturn ? AppColors.red.withOpacity(0.08) : AppColors.green.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(sw * 0.012),
                              ),
                              child: Text(
                                record.grnTypeLabel,
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  fontWeight: FontWeight.w700,
                                  color: isReturn ? AppColors.red : AppColors.green,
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
//  GRN DETAIL SHEET
// =============================================================================
class _GrnDetailSheet extends StatelessWidget {
  final GrnRecord record;

  const _GrnDetailSheet({required this.record});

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

  Color get _refBgColor {
    const colors = [
      Color(0xFF185FA5), Color(0xFF3B6D11),
      Color(0xFF534AB7), Color(0xFFA0522D),
    ];
    return colors[(record.id - 1) % colors.length].withOpacity(0.28);
  }

  Widget _sectionLabel(String t) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
        child: Row(children: [
          Container(
            width: 3, height: 14,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(t,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMid,
                  letterSpacing: 0.8)),
        ]),
      );

  Widget _infoBox(List<Widget> rows) =>
      Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border)),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(children: [
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.border),
            rows[i],
          ],
        ]),
      );

  Widget _infoRow(String label, String value,
      {bool accent = false, Color? valueColor, IconData? icon}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.textLight),
            const SizedBox(width: 6),
          ],
          SizedBox(
              width: 148,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textMid))),
          Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: valueColor ??
                          (accent ? AppColors.primaryLight : AppColors.textDark)))),
        ]),
      );

  void _showDeleteDialog(BuildContext context, GrnProvider provider, int recordId, int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Item', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: const Text('Are you sure you want to delete this item? Totals will be updated.', style: TextStyle(color: AppColors.textMid)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.textMid))),
          ElevatedButton(
            onPressed: () { provider.deleteGrnSubItem(recordId, itemIndex); Navigator.pop(ctx); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, GrnProvider provider, int recordId, int itemIndex, GrnSubItemRecord item) {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(2));
    final discCtrl  = TextEditingController(text: item.discAmt.toStringAsFixed(2));
    final taxCtrl   = TextEditingController(text: item.taxPer.toStringAsFixed(0));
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
                child: Text(item.productName, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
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
              provider.editGrnSubItem(recordId, itemIndex, price, disc, taxPer);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryLight, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _detailItemCard(BuildContext context, GrnProvider provider, GrnSubItemRecord item, int index, int recordId) {
    double cg = item.cgst;
    double sg = item.sgst;
    double ig = item.igst;
    if (cg == 0 && sg == 0 && ig == 0 && item.taxAmt > 0) {
      final tType = record.taxTypeName.toUpperCase();
      if (tType.contains('CGST') || tType.contains('SGST')) {
        cg = item.taxAmt / 2;
        sg = item.taxAmt / 2;
      } else if (tType.contains('IGST')) {
        ig = item.taxAmt;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              border: const Border(bottom: BorderSide(color: AppColors.border))),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5)),
              child: Text('${index + 1}',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryLight)),
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Text(item.productName,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _showEditDialog(context, provider, recordId, index, item),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _showDeleteDialog(context, provider, recordId, index),
            ),
          ]),
        ),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _detailCell('Price', '₹ ${_fmtAmt(item.price)}')),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _detailCell('Quantity', item.qty.toStringAsFixed(0))),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _detailCell('Discount', item.discAmt > 0 ? '₹ ${_fmtAmt(item.discAmt)}' : '–')),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _detailCell('Tax', '${item.taxPer.toStringAsFixed(0)}%')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _detailCell('Sales Price', '₹ ${_fmtAmt(item.salesPrice)}')),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _detailCell('Taxable Amt', '₹ ${_fmtAmt(item.taxableAmt)}')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        if (cg > 0 || sg > 0 || ig > 0) ...[
          IntrinsicHeight(
            child: Row(children: [
              if (cg > 0)
                Expanded(child: _detailCell('CGST', '₹ ${_fmtAmt(cg)}')),
              if (cg > 0 && sg > 0)
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
              if (sg > 0)
                Expanded(child: _detailCell('SGST', '₹ ${_fmtAmt(sg)}')),
              if (ig > 0)
                Expanded(child: _detailCell('IGST', '₹ ${_fmtAmt(ig)}')),
            ]),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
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
                  Text('₹ ${_fmtAmt(item.taxAmt)}', style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMid)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Item Total', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                  const SizedBox(height: 2),
                  Text('₹ ${_fmtAmt(item.total)}', style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _detailCell(String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark)),
        ]),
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
              border: Border.all(color: color.withOpacity(0.30))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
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

  @override
  Widget build(BuildContext context) {
    return Consumer<GrnProvider>(
      builder: (context, provider, _) {
        final idx = provider.grnList.indexWhere((r) => r.id == record.id);
        if (idx == -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pop();
          });
          return const SizedBox.shrink();
        }
        final currentRecord = provider.grnList[idx];
        // subTotal is always recomputed from items in GrnRecord.fromJson,
        // so it is reliable. Fall back to items sum if somehow still 0.
        final subTotalDisplay = currentRecord.subTotal > 0
            ? currentRecord.subTotal
            : currentRecord.items.fold(0.0, (s, i) => s + i.taxableAmt);

        final amountDue = currentRecord.total - currentRecord.amountPaid;

        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          maxChildSize: 0.97,
          minChildSize: 0.50,
          builder: (_, ctrl) =>
              Container(
                decoration: const BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                child: Column(children: [
                  Container(
                    decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20))),
                    child: Column(children: [
                      Container(
                        margin: const EdgeInsets.only(top: 10, bottom: 6),
                        width: 36, height: 3,
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.20),
                                    borderRadius: BorderRadius.circular(6)),
                                child: Text('#${currentRecord.id}',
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
                                        Text(currentRecord.supplier,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white)),
                                        const SizedBox(height: 2),
                                        Text(
                                            'GRN-${currentRecord.id.toString().padLeft(4, '0')}',
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                color: Colors.white.withOpacity(0.75))),
                                      ])),
                              Column(crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('₹ ${_fmtAmt(currentRecord.total)}',
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white)),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                          color: _refBgColor,
                                          borderRadius: BorderRadius.circular(5)),
                                      child: Text(currentRecord.grnTypeLabel,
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

                          _sectionLabel('GRN INFO'),
                          _infoBox([
                            _infoRow('GRN Number',
                                'GRN-${currentRecord.id.toString().padLeft(4, '0')}',
                                accent: true),
                            _infoRow('GRN Type', currentRecord.grnTypeLabel),
                            if (currentRecord.taxTypeName.isNotEmpty)
                              _infoRow('Tax Type', currentRecord.taxTypeName),
                            if (currentRecord.taxModeName.isNotEmpty)
                              _infoRow('Tax Mode', currentRecord.taxModeName),
                            if (currentRecord.poRef.isNotEmpty && currentRecord.poRef != '-')
                              _infoRow('Invoice No', currentRecord.poRef),
                            _infoRow('GRN Date', currentRecord.date),
                            if (currentRecord.remark.isNotEmpty)
                              _infoRow('Remark', currentRecord.remark),
                          ]),

                          _sectionLabel('SUPPLIER DETAILS'),
                          _infoBox([
                            _infoRow('Supplier Name', currentRecord.supplier, accent: true),
                            if (currentRecord.phone.isNotEmpty)
                              _infoRow('Mobile', currentRecord.phone),
                            if (currentRecord.address.isNotEmpty)
                              _infoRow('Address', currentRecord.address),
                            if (currentRecord.gstin.isNotEmpty)
                              _infoRow('GSTIN', currentRecord.gstin),
                          ]),

                          if (currentRecord.items.isNotEmpty) ...[
                            _sectionLabel('ORDER ITEMS  (${currentRecord.items.length})'),
                            ...currentRecord.items
                                .asMap()
                                .entries
                                .map((e) => _detailItemCard(context, provider, e.value, e.key, currentRecord.id))
                                ,
                            Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.04),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: AppColors.primary.withOpacity(0.12))),
                              child: Column(children: [
                                _summaryRowDetail(
                                    'Sub Total', '₹ ${_fmtAmt(subTotalDisplay)}'),
                                const SizedBox(height: 8),
                                _summaryRowDetail('Total Tax',
                                    '₹ ${_fmtAmt(currentRecord.taxTotal)}',
                                    color: AppColors.textMid),
                                if (currentRecord.items.fold(
                                    0.0, (s, i) => s + i.discAmt) > 0) ...[
                                  const SizedBox(height: 8),
                                  _summaryRowDetail(
                                    'Item Discounts',
                                    '- ₹ ${_fmtAmt(currentRecord.items.fold(
                                        0.0, (s, i) => s + i.discAmt))}',
                                    color: Colors.redAccent,
                                  ),
                                ],
                              ]),
                            ),
                          ],

                          _sectionLabel('PAYMENT & DELIVERY'),
                          _infoBox([
                            if (currentRecord.freight > 0)
                              _infoRow('Freight', '₹ ${_fmtAmt(currentRecord.freight)}'),
                            if (currentRecord.stockLoc.isNotEmpty)
                              _infoRow('Stock Location', currentRecord.stockLoc),
                            // if (currentRecord.roundOff != 0)
                            //   _infoRow(
                            //       'Round Off',
                            //       currentRecord.roundOff >= 0
                            //           ? '+ ${currentRecord.roundOff.toStringAsFixed(2)}'
                            //           : currentRecord.roundOff.toStringAsFixed(2)),
                            // if (currentRecord.others > 0)
                            //   _infoRow('Others', '₹ ${_fmtAmt(currentRecord.others)}'),
                            if (currentRecord.discount > 0)
                              _infoRow(
                                'Overall Discount',
                                currentRecord.discTypeLabel == '%'
                                    ? '${currentRecord.discount.toStringAsFixed(2)} %'
                                    : '₹ ${_fmtAmt(currentRecord.discount)}',
                                valueColor: AppColors.red,
                              ),
                            if (currentRecord.paymentMethod.isNotEmpty)
                              _infoRow('Payment Method', currentRecord.paymentMethod),
                            if (currentRecord.deliveryStatus.isNotEmpty)
                              _infoRow('Delivery Status', currentRecord.deliveryStatus),
                          ]),

                          _sectionLabel('TOTAL SUMMARY'),
                          Container(
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border)),
                            padding: const EdgeInsets.all(14),
                            child: Column(children: [
                              _summaryRowDetail(
                                  'Sub Total', '₹ ${_fmtAmt(subTotalDisplay)}'),
                              const SizedBox(height: 8),
                              _summaryRowDetail('Total Tax',
                                  '₹ ${_fmtAmt(currentRecord.taxTotal)}',
                                  color: AppColors.textMid),
                              if (currentRecord.freight > 0) ...[
                                const SizedBox(height: 8),
                                _summaryRowDetail(
                                    'Freight', '+ ₹ ${_fmtAmt(currentRecord.freight)}'),
                              ],
                              if (currentRecord.others > 0) ...[
                                const SizedBox(height: 8),
                                _summaryRowDetail(
                                    'Others', '+ ₹ ${_fmtAmt(currentRecord.others)}'),
                              ],
                              if (currentRecord.discount > 0) ...[
                                const SizedBox(height: 8),
                                _summaryRowDetail(
                                  'Discount',
                                  currentRecord.discTypeLabel == '%'
                                      ? '${currentRecord.discount.toStringAsFixed(2)} %'
                                      : '- ₹ ${_fmtAmt(currentRecord.discount)}',
                                  color: AppColors.red,
                                ),
                              ],
                              if (currentRecord.roundOff != 0) ...[
                                const SizedBox(height: 8),
                                _summaryRowDetail(
                                    'Round Off',
                                    currentRecord.roundOff >= 0
                                        ? '+ ${currentRecord.roundOff.toStringAsFixed(2)}'
                                        : currentRecord.roundOff.toStringAsFixed(2)),
                              ],
                              const Divider(height: 18, color: AppColors.border),
                              Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Grand Total',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textMid)),
                                    Text('₹ ${_fmtAmt(currentRecord.total)}',
                                        style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary)),
                                  ]),
                              if (currentRecord.amountPaid > 0) ...[
                                const SizedBox(height: 8),

                                const SizedBox(height: 8),

                              ],
                            ]),
                          ),

                          const SizedBox(height: 20),
                          Row(children: [
                            _actionButton(
                              context: context,
                              icon: Icons.download_rounded,
                              label: 'Download',
                              color: AppColors.primaryLight,
                              bgColor: const Color(0xFFE3F2FD),
                              onTap: () {
                                if (currentRecord.printUrl.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                    content: Text('Print URL not available'),
                                    backgroundColor: AppColors.red,
                                    behavior: SnackBarBehavior.floating,
                                  ));
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PDFViewerScreen(
                                      url: currentRecord.printUrl,
                                      title: 'GRN-${currentRecord.id.toString().padLeft(4, '0')}',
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
                                if (currentRecord.printUrl.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                    content: Text('Print URL not available'),
                                    backgroundColor: AppColors.red,
                                    behavior: SnackBarBehavior.floating,
                                  ));
                                  return;
                                }
                                Share.share(
                                  'GRN-${currentRecord.id.toString().padLeft(4, '0')}\nView details here: ${currentRecord.printUrl}',
                                  subject: 'GRN-${currentRecord.id.toString().padLeft(4, '0')}',
                                );
                              },
                            ),
                          ]),
                          const SizedBox(height: 24),
                        ]),
                  ),
                ]),
              ),
        );
      },
    );
  }

  Widget _summaryRowDetail(String label, String value,
      {bool bold = false, Color? color}) =>
      Row(children: [
        Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMid,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontSize: bold ? 14 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color ?? AppColors.textDark)),
      ]);
}
