import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Provider/purchase_invoice_provider.dart';
import 'package:trade_soft/shared_preference.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';

// ── Colors ────────────────────────────────────────────────────────────────────
class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const red = Color(0xFFDC3545);
  static const green = Color(0xFF28A745);
  static const stockGreen = Color(0xFF1B5E20);
  static const stockBg = Color(0xFFE8F5E9);
}

// ─────────────────────────────────────────────────────────────────────────────
//  DATA MODELS
// ─────────────────────────────────────────────────────────────────────────────

const kPreviousPurchasePrices = <String, double>{
  'S001_P001': 48000,
  'S001_P002': 44000,
  'S001_P003': 35000,
  'S001_P008': 23500,
  'S002_P001': 49000,
  'S002_P005': 109000,
  'S002_P011': 16000,
  'S002_P013': 2900,
  'S003_P003': 35500,
  'S003_P006': 66000,
  'S003_P009': 1500,
  'S004_P001': 47500,
  'S004_P010': 7800,
  'S004_P014': 2400,
  'S005_P004': 39500,
  'S005_P007': 41000,
  'S005_P012': 28000,
  'S005_P015': 1300,
};

// ── Invoice Item Model ────────────────────────────────────────────────────────
class InvoiceItem {
  PiProductModel? product;
  final rollCtrl = TextEditingController();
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
    return price > 0 ? double.parse(((discAmt / price) * 100).toStringAsFixed(2)) : 0.0;
  }

  // Price after per-unit discount, rounded to 2dp
  double get _priceAfterDisc =>
      double.parse((price - discAmt).toStringAsFixed(2));

  double get taxableAmt {
    if (isIncludeTax) {
      final perUnit = double.parse(
        (_priceAfterDisc / (1 + taxPct / 100)).toStringAsFixed(2),
      );
      return perUnit * qty;
    } else {
      return _priceAfterDisc * qty;
    }
  }

  double get taxAmt {
    if (isIncludeTax) {
      // cgst per unit = round((price_after_disc - taxable_per_unit) / 2, 2)
      final taxablePerUnit = double.parse(
        (_priceAfterDisc / (1 + taxPct / 100)).toStringAsFixed(2),
      );
      final cgstPerUnit = double.parse(
        ((_priceAfterDisc - taxablePerUnit) / 2).toStringAsFixed(2),
      );
      return cgstPerUnit * 2 * qty;
    } else {
      final cgstPerUnit = double.parse(
        (_priceAfterDisc * taxPct / 200).toStringAsFixed(2),
      );
      return cgstPerUnit * 2 * qty;
    }
  }

  double get total {
    if (isIncludeTax) {
      return _priceAfterDisc * qty;
    } else {
      final perUnit = double.parse(
        (_priceAfterDisc * (1 + taxPct / 100)).toStringAsFixed(2),
      );
      return perUnit * qty;
    }
  }

  double get cgst => taxAmt / 2;
  double get sgst => taxAmt / 2;
  double get igst => 0;

  void dispose() {
    rollCtrl.dispose();
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
  }
}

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

// ══════════════════════════════════════════════════════════════════════════════
//  PURCHASE INVOICE PAGE
// ══════════════════════════════════════════════════════════════════════════════
class PurchaseInvoicePage extends StatefulWidget {
  const PurchaseInvoicePage({super.key});
  @override
  State<PurchaseInvoicePage> createState() => _PurchaseInvoicePageState();
}

class _PurchaseInvoicePageState extends State<PurchaseInvoicePage> {
  int _tab = 1; // Default: VIEW LIST

  // 0: Invoice Settings, 1: Supplier Details, 2: Invoice Info, 3: Order Items, 4: Payment & Delivery
  final List<bool> _expanded = [false, true, false, true, false];

  // ── Supplier overlay ──────────────────────────────────────────────────────
  PiSupplierModel? _selectedSupplier;
  final _supplierSearchCtrl = TextEditingController();
  final _supplierFocusNode = FocusNode();
  final _supplierFieldKey = GlobalKey();
  OverlayEntry? _supplierOverlay;

  final _supplierPhone = TextEditingController();
  final _supplierAddress = TextEditingController();

  // ── Form state ────────────────────────────────────────────────────────────
  String _type = '';
  String _taxType = '';
  String _taxMode = '';
  String _tcs = '';
  DateTime _date = DateTime.now();
  DateTime _dueDate = DateTime.now();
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
            parsed = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
          } else {
            parsed = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          }
        } else {
          parsed = DateTime.parse(dateStr);
        }
      } else if (dateStr.contains('/')) {
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          if (parts[2].length == 4) {
            parsed = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          } else {
            parsed = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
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

  final _refInvoice = TextEditingController();

  bool get _isIncludeTax => _taxMode.toLowerCase().contains('include');
  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      for (final item in _items) {
        item.isIncludeTax = _isIncludeTax;
      }
    });
  }

  // ── Items list ────────────────────────────────────────────────────────────
  final List<InvoiceItem> _items = [InvoiceItem()];

  // ── Payment & Delivery ────────────────────────────────────────────────────
  final _freightCtrl = TextEditingController(text: '0');
  final _othersCtrl = TextEditingController(text: '0');
  final _roundCtrl = TextEditingController(text: '0');
  final _stockLocCtrl = TextEditingController();
  final _overallDiscCtrl = TextEditingController(text: '0');
  String _overallDiscType = '%';
  String _paymentMethod = 'CASH';
  final _amountPaidCtrl = TextEditingController(text: '0');
  String _deliveryOn = 'Items Delivery On';

  // ── View list search ──────────────────────────────────────────────────────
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
        'lt': '10.1650',
        'ln': '77.7600',
        'device_id': '12345',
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
            });
          }
        }
      }
    } catch (e) {
      debugPrint('DISCOUNT OPTIONS FETCH ERROR: $e');
    } finally {
      if (mounted) setState(() => _loadingDiscountOptions = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final piProvider = context.read<PurchaseInvoiceProvider>();
      piProvider.fetchTaxTypes();
      piProvider.fetchTaxModes();
      piProvider.fetchBillTypes();
      piProvider.fetchTcs();
      piProvider.fetchAllProducts();
      piProvider.fetchLocations();
      piProvider.addListener(_onPiProviderChanged);
      piProvider.fetchPiList();
      _fetchDiscountOptions();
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

  void _onPiProviderChanged() {
    if (!mounted) return;
    final provider = context.read<PurchaseInvoiceProvider>();
    if (_taxType.isEmpty && provider.taxTypes.isNotEmpty) {
      setState(() => _taxType = provider.taxTypes.first.name);
    }
    if (_taxMode.isEmpty && provider.taxModes.isNotEmpty) {
      _updateTaxMode(provider.taxModes.first.name);
    }
    if (_type.isEmpty && provider.billTypes.isNotEmpty) {
      setState(() => _type = provider.billTypes.first.name);
    }
    if (_tcs.isEmpty && provider.tcsList.isNotEmpty) {
      setState(() => _tcs = provider.tcsList.first.name);
    }
    if (_supplierFocusNode.hasFocus &&
        _supplierSearchCtrl.text.trim().isNotEmpty) {
      _showSupplierOverlay();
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
      context.read<PurchaseInvoiceProvider>().removeListener(
        _onPiProviderChanged,
      );
    } catch (_) {}
    _supplierSearchCtrl.dispose();
    _supplierFocusNode.dispose();
    _supplierPhone.dispose();
    _supplierAddress.dispose();
    _refInvoice.dispose();
    _searchCtrl.dispose();
    _freightCtrl.dispose();
    _othersCtrl.dispose();
    _roundCtrl.dispose();
    _stockLocCtrl.dispose();
    _overallDiscCtrl.dispose();
    _amountPaidCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ── Reset form ────────────────────────────────────────────────────────────
  void _resetForm() {
    _removeSupplierOverlay();
    _supplierFocusNode.unfocus();

    // Close any open item form sheet (pop all routes above the base)
    Navigator.of(context).popUntil((route) => route.isFirst);

    final provider = context.read<PurchaseInvoiceProvider>();

    // Snapshot old items BEFORE setState so we can defer disposal
    final oldItems = List<InvoiceItem>.from(_items);

    setState(() {
      // ── Invoice Settings ─────────────────────────────────────────────────
      _type = provider.billTypes.isNotEmpty
          ? provider.billTypes.first.name
          : '';
      _taxType = provider.taxTypes.isNotEmpty
          ? provider.taxTypes.first.name
          : '';
      _taxMode = provider.taxModes.isNotEmpty
          ? provider.taxModes.first.name
          : '';
      _tcs = provider.tcsList.isNotEmpty ? provider.tcsList.first.name : '';

      // ── Supplier ─────────────────────────────────────────────────────────
      _selectedSupplier = null;
      _supplierSearchCtrl.clear();
      _supplierPhone.clear();
      _supplierAddress.clear();

      // ── Invoice Info ──────────────────────────────────────────────────────
      _refInvoice.clear();
      _date = DateTime.now();
      _dueDate = DateTime.now();

      // ── Payment & Delivery ────────────────────────────────────────────────
      _freightCtrl.text = '0';
      _othersCtrl.text = '0';
      _roundCtrl.text = '0';
      _stockLocCtrl.clear();
      _overallDiscCtrl.text = '0';
      _overallDiscType = '%';
      _paymentMethod = 'CASH';
      _amountPaidCtrl.text = '0';
      _deliveryOn = 'Items Delivery On';

      // ── Items: replace list immediately, defer disposal ───────────────────
      _items
        ..clear()
        ..add(InvoiceItem());

      // ── Accordion state ───────────────────────────────────────────────────
      for (int k = 0; k < _expanded.length; k++) {
        _expanded[k] = false;
      }
      _expanded[1] = true; // open Supplier Details by default
    });

    // Dispose old item controllers AFTER the frame rebuilds so that any
    // widgets still referencing them (AnimatedSwitcher transition, open sheet)
    // finish their last render pass before the controllers are freed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final item in oldItems) {
        item.dispose();
      }
    });

    // Clear provider search state
    provider.clearSuppliers();
    provider.clearProductSearch();
  }

  // ── Save Invoice ──────────────────────────────────────────────────────────
  Future<void> _saveInvoice({bool printAfter = false}) async {
    if (_selectedSupplier == null) {
      _showSnack('Please select a supplier', isError: true);
      return;
    }
    final validItems = _items.where((i) => i.product != null).toList();
    if (validItems.isEmpty) {
      _showSnack('Please add at least one item', isError: true);
      return;
    }

    final piProvider = context.read<PurchaseInvoiceProvider>();

    final billTypeId = piProvider.getBillTypeByName(_type)?.id ?? 1;
    final taxTypeId = piProvider.getTaxTypeByName(_taxType)?.id ?? 2;
    final taxModeId = piProvider.getTaxModeByName(_taxMode)?.id ?? 1;

    final subdata = validItems.map((item) {
      return {
        'pname': item.product!.name,
        'roll': int.tryParse(item.rollCtrl.text.trim()) ?? 2,
        'pid': item.product!.id,
        'batch': item.rollCtrl.text.trim().isNotEmpty
            ? item.rollCtrl.text.trim()
            : 'B002',
        'batchid': 5,
        'price': item.price,
        'qty': item.qty,
        'dis': item.discPct,
        'disc': (item.discAmt * item.qty).toStringAsFixed(2),
      };
    }).toList();

    String fmtApiDate(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryLight),
      ),
    );

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();

      final body = {
        'type': '74',
        'cid': cid.toString() ?? '',
        'ln': ln.toString() ?? '',
        'lt': lt.toString() ?? '',
        'device_id': deviceId.toString() ?? '',
        'sup_id': _selectedSupplier!.id,
        's_type': billTypeId.toString(),
        'cus_id': _selectedSupplier!.id,
        'name': _selectedSupplier!.name,
        'mobile': _supplierPhone.text.trim(),
        'address': _supplierAddress.text.trim(),
        'date': fmtApiDate(_date),
        'refr': _refInvoice.text.trim(),
        'discount': _overallDisc == 0 ? '' : _overallDisc.toStringAsFixed(2),
        'round': _roundCtrl.text == '0' ? '' : _roundCtrl.text,
        'mtax': taxModeId.toString(),
        'mtax_type': taxTypeId.toString(),
        'freight': _freightCtrl.text == '0' ? '' : _freightCtrl.text,
        'other': _othersCtrl.text == '0' ? '' : _othersCtrl.text,
        'paid_amount': _amountPaidCtrl.text == '0' ? '' : _amountPaidCtrl.text,
        'data': jsonEncode(subdata),
      };

      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      if (!mounted) return;
      Navigator.pop(context); // close dialog

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          _showSnack(
            json['message']?.toString() ??
                'Purchase Invoice Saved Successfully',
            isError: false,
          );
          piProvider.fetchPiList();
          setState(() {
            _tab = 1;
          });
          _resetForm();
        } else {
          _showSnack(
            json['message']?.toString() ?? 'API returned error',
            isError: true,
          );
        }
      } else {
        _showSnack('Server error: ${response.statusCode}', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // close dialog
      _showSnack('Error: $e', isError: true);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.red : AppColors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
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
    final provider = context.read<PurchaseInvoiceProvider>();
    final results = provider.suppliers;
    final isLoading = provider.suppliersLoading;
    if (results.isEmpty && !isLoading) return;

    _supplierOverlay = OverlayEntry(
      builder: (ctx) {
        final renderBox =
            _supplierFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox == null) return const SizedBox.shrink();
        final fieldSize = renderBox.size;
        final fieldOffset = renderBox.localToGlobal(Offset.zero);
        return Stack(
          children: [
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
              left: fieldOffset.dx,
              top: fieldOffset.dy + fieldSize.height + 4,
              width: fieldSize.width,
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
                                      color: AppColors.textMid,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: results.length,
                              separatorBuilder: (_, _) => const Divider(
                                height: 1,
                                color: AppColors.border,
                              ),
                              itemBuilder: (_, i) {
                                final s = results[i];
                                final isSelected =
                                    _selectedSupplier?.id == s.id;
                                return InkWell(
                                  onTap: () {
                                    _onSupplierSelected(s);
                                    _supplierSearchCtrl.text = s.name;
                                    _removeSupplierOverlay();
                                    _supplierFocusNode.unfocus();
                                  },
                                  child: Container(
                                    color: isSelected
                                        ? AppColors.primaryLight.withOpacity(
                                            0.15,
                                          )
                                        : const Color(0xFFEEF0F3),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          s.name,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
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
                                              if (s.mobile.isNotEmpty) s.mobile,
                                              if (s.address.isNotEmpty)
                                                s.address,
                                            ].join('  •  '),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMid,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
          ],
        );
      },
    );
    Overlay.of(context).insert(_supplierOverlay!);
  }

  Widget _supplierSearchField() {
    return TextField(
      key: _supplierFieldKey,
      controller: _supplierSearchCtrl,
      focusNode: _supplierFocusNode,
      style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
      decoration: _dec('Search by name, phone, GSTIN...').copyWith(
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
                  context.read<PurchaseInvoiceProvider>().clearSuppliers();
                  _removeSupplierOverlay();
                  _supplierFocusNode.unfocus();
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
      onTap: () {
        final text = _supplierSearchCtrl.text.trim();
        if (text.isNotEmpty) {
          context.read<PurchaseInvoiceProvider>().searchSuppliers(text);
          _showSupplierOverlay();
        }
      },
      onChanged: (v) {
        setState(() {});
        if (v.trim().isEmpty) {
          _removeSupplierOverlay();
          context.read<PurchaseInvoiceProvider>().clearSuppliers();
        } else {
          context.read<PurchaseInvoiceProvider>().searchSuppliers(v);
          _showSupplierOverlay();
        }
      },
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDate(bool isDue) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? _dueDate : _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null)
      setState(() => isDue ? _dueDate = picked : _date = picked);
  }

  void _onSupplierSelected(PiSupplierModel? s) {
    _selectedSupplier = s;
    _supplierPhone.text = s?.mobile ?? '';
    _supplierAddress.text = s?.address ?? '';
    for (final item in _items) {
      if (item.product != null) _applyPreviousPrice(item);
    }
    setState(() {});
  }

  void _onProductSelected(InvoiceItem item, PiProductModel product) {
    item.product = product;
    if (product.price > 0) {
      item.priceCtrl.text = product.price.toStringAsFixed(0);
    } else {
      _applyPreviousPrice(item);
    }
    item.qtyCtrl.text = '1';
    item.tax = product.tax.toString();
    setState(() {});
  }

  void _applyPreviousPrice(InvoiceItem item) {
    if (item.product == null) return;
    final prev = _getPreviousPrice(item);
    item.priceCtrl.text = prev != null ? prev.toStringAsFixed(0) : '';
  }

  double? _getPreviousPrice(InvoiceItem item) {
    if (_selectedSupplier == null || item.product == null) return null;
    return kPreviousPurchasePrices['${_selectedSupplier!.id}_${item.product!.id}'];
  }

  double get _grandTotal =>
      double.parse(_items.fold(0.0, (s, i) => s + i.total).toStringAsFixed(2));

  double get _subTotal => _items.fold(0.0, (s, i) => s + i.taxableAmt);
  double get _totalTax => _items.fold(0.0, (s, i) => s + i.taxAmt);
  double get _freight => double.tryParse(_freightCtrl.text) ?? 0;
  double get _others => double.tryParse(_othersCtrl.text) ?? 0;
  double get _overallDisc => double.tryParse(_overallDiscCtrl.text) ?? 0;
  double get _round => double.tryParse(_roundCtrl.text) ?? 0;
  double get _amountPaid => double.tryParse(_amountPaidCtrl.text) ?? 0;

  // Overall discount converted to a rupee amount
  double get _overallDiscAmount {
    final t = _overallDiscType.trim().toLowerCase();
    if (t == '%' || t.contains('%') || t.contains('percent')) {
      return _grandTotal * _overallDisc / 100;
    }
    return _overallDisc;
  }

  double get _finalTotal => double.parse(
    (_grandTotal + _freight + _others + _round - _overallDiscAmount)
        .toStringAsFixed(2),
  );
  double get _amountDueFinal => _finalTotal - _amountPaid;

  void _openDetail(PiRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PiDetailSheetLoader(
        initialRecord: record,
        provider: context.read<PurchaseInvoiceProvider>(),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  UI HELPERS
  // ══════════════════════════════════════════════════════════════════════════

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

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true,
    fillColor: Colors.white,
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
  }) => TextField(
    controller: c,
    keyboardType: kb,
    maxLines: lines,
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec(hint),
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
      );

  Widget _loadingFieldWidget(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.red.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.refresh_rounded, size: 16, color: AppColors.red),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.red),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _stockLocationDropdown() {
    return Consumer<PurchaseInvoiceProvider>(
      builder: (context, provider, _) {
        if (provider.locationsLoading)
          return _loadingFieldWidget('Loading Locations...');
        if (provider.locationsError != null && provider.locations.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchLocations(),
          );
        }
        if (provider.locations.isEmpty) {
          return _dd(
            _stockLocCtrl.text.isEmpty ? 'Main Location' : _stockLocCtrl.text,
            ['Main Location'],
            (v) => setState(() => _stockLocCtrl.text = v ?? 'Main Location'),
          );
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
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map(
                (n) => DropdownMenuItem(
                  value: n,
                  child: Text(
                    n,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _typeDropdown() {
    return Consumer<PurchaseInvoiceProvider>(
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
            _type.isEmpty ? 'Wholesale B-B' : _type,
            ['Wholesale B-B', 'Retail B-C', 'Export'],
            (v) => setState(() => _type = v ?? 'Wholesale B-B'),
          );
        }
        final names = provider.billTypes.map((b) => b.name.trim()).toList();
        final validCurrent = names.contains(_type.trim())
            ? _type.trim()
            : names.first;
        if (validCurrent != _type) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _type = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _type = v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map(
                (n) => DropdownMenuItem(
                  value: n,
                  child: Text(
                    n,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _taxTypeDropdown() {
    return Consumer<PurchaseInvoiceProvider>(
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
        final names = provider.taxTypes.map((t) => t.name.trim()).toList();
        final validCurrent = names.contains(_taxType.trim())
            ? _taxType.trim()
            : names.first;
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
              .map(
                (n) => DropdownMenuItem(
                  value: n,
                  child: Text(
                    n,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _taxModeDropdown() {
    return Consumer<PurchaseInvoiceProvider>(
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
        final names = provider.taxModes.map((t) => t.name.trim()).toList();
        final validCurrent = names.contains(_taxMode.trim())
            ? _taxMode.trim()
            : names.first;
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
              .map(
                (n) => DropdownMenuItem(
                  value: n,
                  child: Text(
                    n,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _tcsDropdown() {
    return Consumer<PurchaseInvoiceProvider>(
      builder: (context, provider, _) {
        if (provider.tcsLoading) return _loadingFieldWidget('Loading...');
        if (provider.tcsError != null && provider.tcsList.isEmpty) {
          return _retryFieldWidget(
            'Failed to load — tap to retry',
            () => provider.fetchTcs(),
          );
        }
        if (provider.tcsList.isEmpty) {
          return _dd(_tcs.isEmpty ? 'NO TCS' : _tcs, [
            'NO TCS',
            '0.1%',
            '1%',
          ], (v) => setState(() => _tcs = v ?? 'NO TCS'));
        }
        final names = provider.tcsList.map((t) => t.name.trim()).toList();
        final validCurrent = names.contains(_tcs.trim())
            ? _tcs.trim()
            : names.first;
        if (validCurrent != _tcs) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _tcs = validCurrent);
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: validCurrent,
          isExpanded: true,
          onChanged: (v) {
            if (v != null) setState(() => _tcs = v);
          },
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: AppColors.textMid,
          ),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
          decoration: _dec(''),
          items: names
              .map(
                (n) => DropdownMenuItem(
                  value: n,
                  child: Text(
                    n,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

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

  Widget _tfWithChange(
    TextEditingController c,
    String hint,
    VoidCallback onChange, {
    TextInputType kb = TextInputType.text,
  }) => TextField(
    controller: c,
    keyboardType: kb,
    onChanged: (_) => onChange(),
    style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
    decoration: _dec(hint),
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

  Widget _overallDiscountField() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 72,
          child: DropdownButtonFormField<String>(
            value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == _overallDiscType || o['value'] == _overallDiscType))
                ? (_discountOptions.firstWhere((o) => o['label'] == _overallDiscType || o['value'] == _overallDiscType, orElse: () => _discountOptions.first)['label'])
                : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : _overallDiscType),
            isExpanded: true,
            onChanged: (v) => setState(() => _overallDiscType = v!),
            icon: const Icon(
              Icons.arrow_drop_down_rounded,
              size: 16,
              color: AppColors.textMid,
            ),
            style: const TextStyle(fontSize: 13, color: AppColors.textDark),
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 12,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
            items: (_discountOptions.isNotEmpty
                    ? _discountOptions.map((e) => e['label']!).toList()
                    : ['%', '₹'])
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
              contentPadding: EdgeInsets.symmetric(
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

  Widget _paymentDeliveryBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row2(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Freight (₹)'),
              _tfWithChange(
                _freightCtrl,
                '0',
                () => setState(() {}),
                kb: const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl(
                ''
                'Location',
              ),
              _stockLocationDropdown(),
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
                hintText: '0.00',
                onChange: () => setState(() {}),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Others (₹)'),
              _tfWithChange(
                _othersCtrl,
                '0',
                () => setState(() {}),
                kb: const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _lbl('Overall Discount'),
        _overallDiscountField(),
        const SizedBox(height: 10),
        _row2(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Payment Method'),
              _dd(_paymentMethod, [
                'CASH',
                'UPI',
                'Bank Transfer',
                'Cheque',
                'Card',
              ], (v) => setState(() => _paymentMethod = v ?? 'CASH')),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _lbl('Amount Paid (₹)'),
              _tfWithChange(
                _amountPaidCtrl,
                '0',
                () => setState(() {}),
                kb: const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _lbl('Items Delivery On'),
        _dd(_deliveryOn, [
          'Items Delivery On',
          'Items Delivery Off',
        ], (v) => setState(() => _deliveryOn = v ?? 'Items Delivery On')),
        const SizedBox(height: 10),
        _lbl('Amount Due'),
        _prefixField(
          prefixLabel: 'Due',
          readOnly: true,
          readOnlyValue: _amountDueFinal.toStringAsFixed(2),
          valueColor: _amountDueFinal > 0
              ? AppColors.red
              : _amountDueFinal < 0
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
                    '₹ ${_subTotal.toStringAsFixed(2)}',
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
                    '₹ ${_totalTax.toStringAsFixed(2)}',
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
                      '₹ ${_finalTotal.toStringAsFixed(2)}',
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
              if (_amountPaid > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Amount Paid',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.green,
                      ),
                    ),
                    Text(
                      '- ₹ ${_amountPaid.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Amount Due',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMid,
                      ),
                    ),
                    Text(
                      '₹ ${_amountDueFinal.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _amountDueFinal > 0
                            ? AppColors.red
                            : _amountDueFinal < 0
                            ? AppColors.green
                            : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ── Badges ─────────────────────────────────────────────────────────────────

  // ✅ FIX: ConstrainedBox added to prevent overflow in label row
  Widget _prevPriceBadge(InvoiceItem item) {
    final prev = _getPreviousPrice(item);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F2FD),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primaryLight.withOpacity(0.3)),
        ),
        child: Text(
          prev != null ? 'Prev: ₹${prev.toStringAsFixed(0)}' : 'Prev: Nil',
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryLight,
          ),
        ),
      ),
    );
  }

  Widget _stockBadge(int stock) {
    final isLow = stock <= 3;
    final color = isLow ? AppColors.red : AppColors.stockGreen;
    final bgColor = isLow ? const Color(0xFFFFEBEE) : AppColors.stockBg;
    final icon = isLow
        ? Icons.warning_amber_rounded
        : Icons.inventory_2_rounded;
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

  // ══════════════════════════════════════════════════════════════════════════
  //  ITEM PREVIEW CARD
  // ══════════════════════════════════════════════════════════════════════════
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
                if (item.rollCtrl.text.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      'Roll: ${item.rollCtrl.text}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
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
                      'Total',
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

  // ══════════════════════════════════════════════════════════════════════════
  //  ADD / EDIT ITEM BOTTOM SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit = existingIndex != null;
    final workItem = isEdit
        ? _items[existingIndex]
        : (InvoiceItem()..isIncludeTax = _isIncludeTax);

    final productSearchCtrl = TextEditingController(
      text: workItem.product?.name ?? '',
    );
    final productFocusNode = FocusNode();

    bool showDropdown = false;

    final provider = context.read<PurchaseInvoiceProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          void rebuild() => setSheetState(() {});

          Widget productField() {
            return Consumer<PurchaseInvoiceProvider>(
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
                                  workItem.rollCtrl.clear();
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
                        constraints: const BoxConstraints(maxHeight: 220),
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
                                                      ? p.name[0].toUpperCase()
                                                      : '?',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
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
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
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
                                                          : AppColors.textDark,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Rs. ${p.price.toStringAsFixed(2)}  •  Stock: ${p.stock}',
                                                    style: const TextStyle(
                                                      fontSize: 10.5,
                                                      color: AppColors.textMid,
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
            decoration: _dec(hint),
          );

          final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

          return PopScope(
            canPop: true,
            onPopInvoked: (didPop) {
              if (didPop) {
                if (!isEdit) workItem.dispose();
                provider.clearProducts();
              }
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
                                lbl('Goods & Services Description'),
                                productField(),
                                const SizedBox(height: 12),
                                lbl('Roll No'),
                                TextField(
                                  controller: workItem.rollCtrl,
                                  keyboardType: TextInputType.text,
                                  onChanged: (_) => rebuild(),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textDark,
                                  ),
                                  decoration: _dec('e.g. R-1234'),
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
                                          lbl(
                                            'Quantity',
                                            trailing: workItem.product != null
                                                ? _stockBadge(5)
                                                : null,
                                          ),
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
                                                            : ['%', '₹'])
                                                        .map(
                                                          (
                                                            e,
                                                          ) => DropdownMenuItem(
                                                            value: e,
                                                            child: Text(
                                                              e,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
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
                                                  (e) => DropdownMenuItem(
                                                    value: e,
                                                    child: Text(
                                                      '$e%',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      maxLines: 1,
                                                      softWrap: false,
                                                    ),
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
                                              '₹ ${workItem.total.toStringAsFixed(2)}',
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
                                    onPressed: workItem.product == null
                                        ? null
                                        : () {
                                            if (!isEdit) {
                                              setState(
                                                () => _items.add(workItem),
                                              );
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
                                      disabledBackgroundColor: AppColors.border,
                                      disabledForegroundColor:
                                          AppColors.textLight,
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
      provider.clearProductSearch();
    });
  }

  // ── Tab bar ────────────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final tabRadius = sw * 0.020;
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
                context.read<PurchaseInvoiceProvider>().fetchPiList(
                  search: _query,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(tabRadius),
                    bottomLeft: Radius.circular(tabRadius),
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
                    topRight: Radius.circular(tabRadius),
                    bottomRight: Radius.circular(tabRadius),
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

  // ══════════════════════════════════════════════════════════════════════════
  //  ADD NEW BODY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _addNewBody() {
    return Consumer<PurchaseInvoiceProvider>(
      builder: (context, piProvider, _) {
        final isSaving = piProvider.saveLoading;

        return SingleChildScrollView(
          key: const ValueKey('addNew'),
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _accordion(
                'Invoice Settings',
                0,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row2(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_lbl('Type'), _typeDropdown()],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_lbl('Tax Type'), _taxTypeDropdown()],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _row2(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_lbl('Tax Mode'), _taxModeDropdown()],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_lbl('TCS'), _tcsDropdown()],
                      ),
                    ),
                  ],
                ),
              ),

              _accordion(
                'Supplier Details',
                1,
                Column(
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
                              MaterialPageRoute(
                                builder: (_) => const LedgerPage(
                                  initialTab: 1,
                                  initialCategory: '2',
                                  showAppBar: true,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.primaryLight.withOpacity(0.4),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 13,
                                  color: AppColors.primaryLight,
                                ),
                                SizedBox(width: 3),
                                Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 11,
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
                    const SizedBox(height: 5),
                    _supplierSearchField(),
                    const SizedBox(height: 10),
                    _lbl('Address'),
                    _tf(_supplierAddress, 'Supplier address', lines: 2),
                  ],
                ),
              ),

              _accordion(
                'Invoice Info',
                2,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [_lbl('Invoice Date'), _dateFld(_date, false)],
                    ),
                    // _row2(
                    //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    //     _lbl('Invoice Date'), _dateFld(_date, false),
                    //   ]),
                    //   Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    //     // _lbl('Due Date'), _dateFld(_dueDate, true),
                    //   ]),
                    // ),
                    const SizedBox(height: 10),
                    _lbl(' Reference'),
                    _tf(_refInvoice, 'e.g. REF-001'),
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
                    if (_items.any((i) => i.product != null)) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.12),
                          ),
                        ),
                        child: Column(
                          children: [
                            _summaryRow(
                              'Total Discount',
                              '- ₹ ${_items.fold(0.0, (s, i) => s + i.discAmt * i.qty).toStringAsFixed(2)}',
                              color: Colors.redAccent,
                            ),
                            const SizedBox(height: 8),
                            _summaryRow(
                              'Total Tax',
                              '₹ ${_items.fold(0.0, (s, i) => s + i.taxAmt).toStringAsFixed(2)}',
                              color: AppColors.textMid,
                            ),
                            const Divider(height: 16, color: AppColors.border),
                            _summaryRow(
                              'Grand Total',
                              '₹ ${fmtAmt(_grandTotal)}',
                              bold: true,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              _accordion('Payment & Delivery', 4, _paymentDeliveryBody()),

              _row2(
                OutlinedButton(
                  onPressed: isSaving
                      ? null
                      : () => _saveInvoice(printAfter: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryLight,
                    side: const BorderSide(color: AppColors.primaryLight),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Save & Print',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : () => _saveInvoice(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
                          'Save Invoice',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) => Row(
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          color: AppColors.textMid,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      const Spacer(),
      Text(
        value,
        style: TextStyle(
          fontSize: bold ? 15 : 12.5,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color ?? AppColors.textDark,
        ),
      ),
    ],
  );

  // ══════════════════════════════════════════════════════════════════════════
  //  VIEW LIST BODY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Consumer<PurchaseInvoiceProvider>(
      builder: (context, piProvider, _) {
        if (piProvider.piListLoading && piProvider.piList.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryLight),
          );
        }

        if (piProvider.piListError != null && piProvider.piList.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 42,
                  color: AppColors.textLight,
                ),
                const SizedBox(height: 10),
                Text(
                  piProvider.piListError!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMid,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => piProvider.fetchPiList(search: _query),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          );
        }

        final mapped = piProvider.piList;
        List<PiRecord> baseList = mapped
            .where((r) => _isDateInRange(r.date, _listFromDate, _listToDate))
            .toList();

        final list = _query.isEmpty
            ? baseList
            : baseList.where((r) {
                final q = _query.toLowerCase();
                return (r.supplier ?? '').toLowerCase().contains(q) ||
                    (r.invoiceNo ?? '').toLowerCase().contains(q) ||
                    (r.phone ?? '').contains(q);
              }).toList();

        return Column(
          key: const ValueKey('viewList'),
          children: [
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
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 0,
                          ),
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 0,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(
                sw * 0.035,
                sh * 0.006,
                sw * 0.035,
                sh * 0.012,
              ),
              child: Row(
                children: [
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
                                primary: AppColors.primaryLight,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setState(() => _listFromDate = picked);
                          context.read<PurchaseInvoiceProvider>().fetchPiList(
                            search: _query,
                            fromDate:
                                "${_listFromDate.year}-${_listFromDate.month.toString().padLeft(2, '0')}-${_listFromDate.day.toString().padLeft(2, '0')}",
                            toDate:
                                "${_listToDate.year}-${_listToDate.month.toString().padLeft(2, '0')}-${_listToDate.day.toString().padLeft(2, '0')}",
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                              color: AppColors.primaryLight,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "From: ${_listFromDate.day.toString().padLeft(2, '0')}/${_listFromDate.month.toString().padLeft(2, '0')}/${_listFromDate.year}",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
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
                                primary: AppColors.primaryLight,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setState(() => _listToDate = picked);
                          context.read<PurchaseInvoiceProvider>().fetchPiList(
                            search: _query,
                            fromDate:
                                "${_listFromDate.year}-${_listFromDate.month.toString().padLeft(2, '0')}-${_listFromDate.day.toString().padLeft(2, '0')}",
                            toDate:
                                "${_listToDate.year}-${_listToDate.month.toString().padLeft(2, '0')}-${_listToDate.day.toString().padLeft(2, '0')}",
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                              color: AppColors.primaryLight,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "To: ${_listToDate.day.toString().padLeft(2, '0')}/${_listToDate.month.toString().padLeft(2, '0')}/${_listToDate.year}",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'No records found',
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
                        sh * 0.030,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
                      itemBuilder: (_, i) => _PiListCard(
                        record: list[i],
                        onTap: () => _openDetail(list[i]),
                        onViewDetails: () => _openDetail(list[i]),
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
    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _toggleTabBar(),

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

// ══════════════════════════════════════════════════════════════════════════════
//  PI LIST CARD
// ══════════════════════════════════════════════════════════════════════════════
class _PiListCard extends StatelessWidget {
  final PiRecord record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;
  const _PiListCard({
    required this.record,
    required this.onTap,
    required this.onViewDetails,
  });

  Color _barColor(String type) {
    switch (type) {
      case 'Retail B-C':
        return const Color(0xFF007BFF);
      case 'Export':
        return const Color(0xFF17A2B8);
      default:
        return AppColors.primaryLight;
    }
  }

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(0).split('.');
    final intPart = parts[0];
    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0))
        result = ',$result';
      result = intPart[i] + result;
      count++;
    }
    return '₹ $result';
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final provider = Provider.of<PurchaseInvoiceProvider>(context);
    final billTypeName =
        provider.billTypes
            .where((b) => b.id == record.sType)
            .firstOrNull
            ?.name ??
        record.type;
    final accent = _barColor(billTypeName);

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
                Container(width: sw * 0.012, color: accent),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.030,
                      vertical: sh * 0.016,
                    ),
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
                                record.supplier.isNotEmpty
                                    ? record.supplier
                                    : '—',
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
                                      color: AppColors.primary.withOpacity(
                                        0.07,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        sw * 0.012,
                                      ),
                                      border: Border.all(
                                        color: AppColors.primary.withOpacity(
                                          0.18,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      record.invoiceNo.isEmpty
                                          ? 'NO NO'
                                          : record.invoiceNo,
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
                                        color: Colors.cyan.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(
                                          sw * 0.012,
                                        ),
                                      ),
                                      child: Text(
                                        record.phone,
                                        style: TextStyle(
                                          fontSize: sw * 0.027,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.cyan,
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
                                  if (record.poRef.isNotEmpty &&
                                      record.poRef != '-')
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: sw * 0.012,
                                        vertical: sw * 0.005,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(
                                          0.04,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          sw * 0.012,
                                        ),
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
                                      borderRadius: BorderRadius.circular(
                                        sw * 0.012,
                                      ),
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
                        // Right side — total + bill type badge + view details chevron
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (record.amountPaid > 0)
                              Text(
                                'Due: ${_fmtAmt((record.computedTotal - record.amountPaid).abs())}',
                                style: TextStyle(
                                  fontSize: sw * 0.036,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            if (record.amountPaid == 0)
                              Text(
                                _fmtAmt(record.computedTotal),
                                style: TextStyle(
                                  fontSize: sw * 0.036,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            if (record.amountPaid > 0) ...[
                              SizedBox(height: sh * 0.002),
                              Text(
                                'Total: ${_fmtAmt(record.computedTotal)}',
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid,
                                ),
                              ),
                            ],
                            SizedBox(height: sh * 0.004),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.012,
                                vertical: sw * 0.007,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(sw * 0.012),
                                border: Border.all(
                                  color: accent.withOpacity(0.25),
                                ),
                              ),
                              child: Text(
                                billTypeName,
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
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

// ══════════════════════════════════════════════════════════════════════════════
//  PI DETAIL SHEET LOADER  (fetches full detail before showing sheet)
// ══════════════════════════════════════════════════════════════════════════════
class _PiDetailSheetLoader extends StatefulWidget {
  final PiRecord initialRecord;
  final PurchaseInvoiceProvider provider;
  const _PiDetailSheetLoader({
    required this.initialRecord,
    required this.provider,
  });
  @override
  State<_PiDetailSheetLoader> createState() => _PiDetailSheetLoaderState();
}

class _PiDetailSheetLoaderState extends State<_PiDetailSheetLoader> {
  PiRecord? _fullRecord;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final detail = await widget.provider.fetchPiDetail(widget.initialRecord.id);
    if (mounted) {
      setState(() {
        _fullRecord = detail ?? widget.initialRecord;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      // Show skeleton header from the list record while loading full details
      return DraggableScrollableSheet(
        initialChildSize: 0.80,
        maxChildSize: 0.95,
        minChildSize: 0.45,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.initialRecord.supplier,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '₹ ${fmtAmt(widget.initialRecord.computedTotal)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: AppColors.primaryLight,
                        strokeWidth: 2.5,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Loading details...',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMid,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return _PiDetailSheet(record: _fullRecord!);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PI DETAIL SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _PiDetailSheet extends StatefulWidget {
  final PiRecord record;
  const _PiDetailSheet({required this.record});
  @override
  State<_PiDetailSheet> createState() => _PiDetailSheetState();
}

class _PiDetailSheetState extends State<_PiDetailSheet> {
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

  Widget _infoRow(String label, String value, {bool accent = false}) => Padding(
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
              color: accent ? AppColors.primaryLight : AppColors.textDark,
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

  Color get _refBgColor {
    const colors = [
      Color(0xFF185FA5),
      Color(0xFF3B6D11),
      Color(0xFF534AB7),
      Color(0xFFA0522D),
    ];
    return colors[(widget.record.id - 1) % colors.length].withOpacity(0.28);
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

  void _showDeleteDialog(
    BuildContext ctx,
    PurchaseInvoiceProvider provider,
    int itemIndex,
    String productName,
  ) {
    showDialog(
      context: ctx,
      builder: (dctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: AppColors.red, size: 22),
            SizedBox(width: 8),
            Text(
              'Delete Item',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        content: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textMid,
              height: 1.5,
            ),
            children: [
              const TextSpan(text: 'Are you sure you want to delete '),
              TextSpan(
                text: productName,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const TextSpan(text: '? This will update the totals.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMid),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(dctx);
              provider.deletePurchaseInvoiceSubItem(
                widget.record.id,
                itemIndex,
              );
              setState(() {});
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
    BuildContext ctx,
    PurchaseInvoiceProvider provider,
    int itemIndex,
    PiSubItemRecord item,
  ) {
    final priceCtrl = TextEditingController(
      text: item.price.toStringAsFixed(2),
    );
    final discCtrl = TextEditingController(
      text: item.discAmt.toStringAsFixed(2),
    );
    final taxCtrl = TextEditingController(text: item.taxPer.toStringAsFixed(2));

    showDialog(
      context: ctx,
      builder: (dctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.edit_outlined, color: AppColors.primaryLight, size: 22),
            SizedBox(width: 8),
            Text(
              'Edit Item',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Read-only product name
              const Text(
                'Product Name',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  item.productName,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Price field
              const Text(
                'Price (₹)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textDark,
                ),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  filled: true,
                  fillColor: Colors.white,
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
                ),
              ),
              const SizedBox(height: 14),
              // Discount field
              const Text(
                'Discount (₹)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: discCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textDark,
                ),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  filled: true,
                  fillColor: Colors.white,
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
                ),
              ),
              const SizedBox(height: 14),
              // Tax % field
              const Text(
                'Tax (%)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMid,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: taxCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textDark,
                ),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  filled: true,
                  fillColor: Colors.white,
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
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              priceCtrl.dispose();
              discCtrl.dispose();
              taxCtrl.dispose();
              Navigator.pop(dctx);
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMid),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              final price = double.tryParse(priceCtrl.text) ?? item.price;
              final disc = double.tryParse(discCtrl.text) ?? item.discAmt;
              final tax = double.tryParse(taxCtrl.text) ?? item.taxPer;
              priceCtrl.dispose();
              discCtrl.dispose();
              taxCtrl.dispose();
              Navigator.pop(dctx);
              provider.editPurchaseInvoiceSubItem(
                widget.record.id,
                itemIndex,
                price,
                disc,
                tax,
              );
              setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PurchaseInvoiceProvider>(
      builder: (context, provider, _) {
        final record = widget.record;
        final billTypeName =
            provider.billTypes
                .where((b) => b.id == record.sType)
                .firstOrNull
                ?.name ??
            record.type;
        final taxTypeName =
            provider.taxTypes
                .where((t) => t.id == record.mtaxType)
                .firstOrNull
                ?.name ??
            record.taxTypeName;
        final taxModeName =
            provider.taxModes
                .where((m) => m.id == record.mtax)
                .firstOrNull
                ?.name ??
            record.taxModeName;
        final tcsName =
            provider.tcsList
                .where((t) => t.id == record.tcs)
                .firstOrNull
                ?.name ??
            (record.tcs == '0' ? 'NO TCS' : record.tcs);

        return DraggableScrollableSheet(
          initialChildSize: 0.80,
          maxChildSize: 0.95,
          minChildSize: 0.45,
          builder: (_, ctrl) => Container(
            decoration: const BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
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
                                '#${record.id}',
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
                                    record.supplier,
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
                                    record.invoiceNo.isEmpty
                                        ? 'NO NO'
                                        : record.invoiceNo,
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
                                  '₹ ${fmtAmt(record.computedTotal)}',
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
                                    color: _refBgColor,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    billTypeName,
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
                Expanded(
                  child: ListView(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                    children: [
                      _sectionLabel('SUPPLIER DETAILS'),
                      _infoBox([
                        _infoRow('Supplier Name', record.supplier),
                        if (record.phone.isNotEmpty)
                          _infoRow('Phone', record.phone),
                        if (record.address.isNotEmpty)
                          _infoRow('Address', record.address),
                      ]),
                      _sectionLabel('INVOICE INFO'),
                      _infoBox([
                        _infoRow(
                          'Invoice No',
                          record.invoiceNo.isEmpty ? 'NO NO' : record.invoiceNo,
                          accent: true,
                        ),
                        _infoRow('Date', record.date),
                        _infoRow('Type', billTypeName),
                        if (record.poRef.isNotEmpty)
                          _infoRow('Ref / Invoice No', record.poRef),
                        _infoRow('Tax Type', taxTypeName),
                        _infoRow('Tax Mode', taxModeName),
                        _infoRow('TCS', tcsName.isEmpty ? 'NO TCS' : tcsName),
                      ]),
                      if (record.items.isNotEmpty) ...[
                        _sectionLabel('ORDER ITEMS'),
                        ...record.items.asMap().entries.map((e) {
                          final index = e.key;
                          final item = e.value;
                          double cg = item.cgst;
                          double sg = item.sgst;
                          double ig = item.igst;
                          if (cg == 0 &&
                              sg == 0 &&
                              ig == 0 &&
                              item.taxAmt > 0) {
                            final tType = record.taxTypeName.toUpperCase();
                            if (tType.contains('CGST') ||
                                tType.contains('SGST') ||
                                record.mtaxType == 1) {
                              cg = item.taxAmt / 2;
                              sg = item.taxAmt / 2;
                            } else if (tType.contains('IGST') ||
                                record.mtaxType == 2) {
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── header with edit/delete buttons ──
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.06),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(12),
                                    ),
                                    border: const Border(
                                      bottom: BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLight
                                              .withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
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
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.productName,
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
                                        '₹ ${item.total.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      // Edit button
                                      GestureDetector(
                                        onTap: () => _showEditDialog(
                                          context,
                                          provider,
                                          index,
                                          item,
                                        ),
                                        child: Container(
                                          margin: const EdgeInsets.only(
                                            left: 6,
                                          ),
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryLight
                                                .withOpacity(0.10),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.edit_outlined,
                                            size: 15,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ),
                                      // Delete button
                                      GestureDetector(
                                        onTap: () => _showDeleteDialog(
                                          context,
                                          provider,
                                          index,
                                          item.productName,
                                        ),
                                        child: Container(
                                          margin: const EdgeInsets.only(
                                            left: 6,
                                          ),
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: AppColors.red.withOpacity(
                                              0.09,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.delete_outline,
                                            size: 15,
                                            color: AppColors.red,
                                          ),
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
                                        child: _itemGridCell(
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
                                        child: _itemGridCell(
                                          'Qty',
                                          item.qty.toStringAsFixed(0),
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
                                IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _itemGridCell(
                                          'Discount',
                                          item.discAmt > 0
                                              ? '₹ ${item.discAmt.toStringAsFixed(2)}'
                                              : '—',
                                        ),
                                      ),
                                      const VerticalDivider(
                                        width: 1,
                                        thickness: 1,
                                        color: AppColors.border,
                                      ),
                                      Expanded(
                                        child: _itemGridCell(
                                          'Tax',
                                          '${item.taxPer.toStringAsFixed(0)}%',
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
                                if (cg > 0 || sg > 0 || ig > 0) ...[
                                  IntrinsicHeight(
                                    child: Row(
                                      children: [
                                        if (cg > 0)
                                          Expanded(
                                            child: _itemGridCell(
                                              'CGST',
                                              '₹ ${cg.toStringAsFixed(2)}',
                                            ),
                                          ),
                                        if (cg > 0 && sg > 0)
                                          const VerticalDivider(
                                            width: 1,
                                            thickness: 1,
                                            color: AppColors.border,
                                          ),
                                        if (sg > 0)
                                          Expanded(
                                            child: _itemGridCell(
                                              'SGST',
                                              '₹ ${sg.toStringAsFixed(2)}',
                                            ),
                                          ),
                                        if (ig > 0)
                                          Expanded(
                                            child: _itemGridCell(
                                              'IGST',
                                              '₹ ${ig.toStringAsFixed(2)}',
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Tax Amount',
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
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          const Text(
                                            'Item Total',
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
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      _sectionLabel('TOTALS'),
                      _infoBox([
                        _infoRow('Sub Total', '₹ ${fmtAmt(record.subTotal)}'),
                        _infoRow('Tax Total', '₹ ${fmtAmt(record.taxTotal)}'),
                        if (record.freight > 0)
                          _infoRow('Freight', '₹ ${fmtAmt(record.freight)}'),
                        if (record.others > 0)
                          _infoRow('Others', '₹ ${fmtAmt(record.others)}'),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                        _infoRow(
                          'Grand Total',
                          '₹ ${fmtAmt(record.computedTotal)}',
                        ),
                        if (record.discount > 0)
                          _infoRow(
                            'Discount',
                            '- ₹ ${fmtAmt(record.discount)}',
                            accent: true,
                          ),
                        if (record.roundOff != 0)
                          _infoRow('Round Off', '₹ ${fmtAmt(record.roundOff)}'),
                        _infoRow(
                          'Amount Paid',
                          '- ₹ ${fmtAmt(record.amountPaid)}',
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (context) {
                          final double amtDue =
                              record.computedTotal - record.amountPaid;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: amtDue > 0
                                  ? const Color(0xFFFFEBEE)
                                  : const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: amtDue > 0
                                    ? Colors.redAccent.withOpacity(0.3)
                                    : AppColors.green.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  amtDue > 0
                                      ? Icons.pending_actions_rounded
                                      : Icons.check_circle_rounded,
                                  size: 20,
                                  color: amtDue > 0
                                      ? Colors.redAccent
                                      : AppColors.green,
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'Amount Due',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMid,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '₹ ${fmtAmt(amtDue.abs())}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: amtDue > 0
                                        ? Colors.redAccent
                                        : AppColors.green,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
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
                                'Purchase Invoice No: ${widget.record.invoiceNo}\nView details here: ${widget.record.printUrl}',
                                subject:
                                    'Purchase Invoice ${widget.record.invoiceNo}',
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
      },
    );
  }

  Widget _itemGridCell(String label, String value) => Padding(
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
}
