import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trade_soft/Master/ledger.dart';
import 'package:trade_soft/Sales/pdf_viewer_screen.dart';
import '../Provider/purchase_invoice_provider.dart';
import '../shared_preference.dart';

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
  static const yellow       = Color(0xFFFFC107);
  static const stockGreen   = Color(0xFF1B5E20);
  static const stockBg      = Color(0xFFE8F5E9);
}

class VendorData {
  final String id;
  final String name;
  final String phone;
  final String address;
  final String gstin;
  const VendorData({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.gstin,
  });
}

// ── Return Item Model ─────────────────────────────────────────────────────────
class _ReturnItem {
  PiProductModel? product;
  final priceCtrl = TextEditingController();
  final discCtrl  = TextEditingController(text: '0');
  final qtyCtrl   = TextEditingController(text: '1');
  final rollCtrl  = TextEditingController();
  String discType = '%';
  String tax      = '0';
  bool isIncludeTax = true;

  bool _disposed = false;

  double get price    => double.tryParse(priceCtrl.text) ?? 0;
  double get qty      => double.tryParse(qtyCtrl.text)   ?? 1;
  double get disc     => double.tryParse(discCtrl.text)  ?? 0;
  double get taxPct   => double.tryParse(tax)            ?? 0;
  bool get isDiscPercent {
    final t = discType.trim().toLowerCase();
    if (t == '2' || t == '₹' || t == 'rs' || t == 'inr' || t.contains('rupee') || t.contains('amt') || t.contains('amount') || t.contains('flat') || t.contains('fixed')) {
      return false;
    }
    return t == '%' || t == '1' || t.contains('%') || t.contains('percent') || t.contains('per') || t.contains('p');
  }

  double get discAmt => isDiscPercent ? (price * qty) * (disc / 100) : disc;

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
    if (_disposed) return;
    _disposed = true;
    priceCtrl.dispose();
    discCtrl.dispose();
    qtyCtrl.dispose();
    rollCtrl.dispose();
  }
}

// ── Purchase Return Sub Item Model ───────────────────────────────────────────
class PurchaseReturnSubItem {
  final String pid;
  final String productName;
  final String batch;
  double price;
  double qty;
  double disc;
  double discAmt;
  double taxPer;
  double taxAmt;
  double total;
  double cgst;
  double sgst;
  double igst;

  PurchaseReturnSubItem({
    required this.pid,
    required this.productName,
    required this.batch,
    required this.price,
    required this.qty,
    required this.disc,
    required this.discAmt,
    required this.taxPer,
    required this.taxAmt,
    required this.total,
    this.cgst = 0,
    this.sgst = 0,
    this.igst = 0,
  });

  factory PurchaseReturnSubItem.fromJson(Map<String, dynamic> json) =>
      PurchaseReturnSubItem(
        pid: json['pid']?.toString() ?? '',
        productName: json['pname']?.toString() ?? '',
        batch: json['batch']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
        qty: double.tryParse(json['qty']?.toString() ?? '0') ?? 0,
        disc: double.tryParse(json['dis']?.toString() ?? '0') ?? 0,
        discAmt: double.tryParse(json['disc']?.toString() ?? '0') ?? 0,
        taxPer: double.tryParse(json['tax_per']?.toString() ?? '0') ?? 0,
        taxAmt: double.tryParse(json['tax']?.toString() ?? '0') ?? 0,
        total: double.tryParse((json['totalaftertax'] ?? json['total'])?.toString() ?? '0') ?? 0,
        cgst: double.tryParse(json['cgst']?.toString() ?? '0') ?? 0,
        sgst: double.tryParse(json['sgst']?.toString() ?? '0') ?? 0,
        igst: double.tryParse(json['igst']?.toString() ?? '0') ?? 0,
      );
}

// ── Purchase Return Record Model ──────────────────────────────────────────────
class PurchaseReturnRecord {
  final int    id;
  final String invoiceNo;
  final String supplierName;
  final String phone;
  final String date;
  final String type;
  final String againstDate;
  final String taxType;
  final String taxMode;
  double subTotal;
  double discount;
  double taxTotal;
  double total;
  final String address;
  final String gstin;
  final String freight;
  final String other;
  final String round;
  final String location;
  final String deliveryOn;
  final List<PurchaseReturnSubItem> items;
  final String printUrl;

  PurchaseReturnRecord({
    required this.id,
    required this.invoiceNo,
    required this.supplierName,
    required this.phone,
    required this.date,
    required this.againstDate,
    required this.type,
    required this.taxType,
    required this.taxMode,
    required this.subTotal,
    required this.discount,
    required this.taxTotal,
    required this.total,
    this.address = '',
    this.gstin = '',
    this.freight = '0',
    this.other = '0',
    this.round = '0',
    this.location = '',
    this.deliveryOn = '',
    this.items = const [],
    this.printUrl = '',
  });
}

String fmtAmt(double amt) {
  final parts   = amt.toStringAsFixed(2).split('.');
  final intPart = parts[0];
  String result = ''; int count = 0;
  for (int i = intPart.length - 1; i >= 0; i--) {
    if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
    result = intPart[i] + result;
    count++;
  }
  return '$result.${parts[1]}';
}

// ── API type helpers ──────────────────────────────────────────────────────────
int _sTypeFromString(String type) {
  switch (type) {
    case 'Wholesale B-B': return 2;
    case 'Export':        return 3;
    default:              return 1;
  }
}

int _mTaxTypeFromString(String taxType) {
  switch (taxType) {
    case 'IGST':   return 2;
    case 'No Tax': return 3;
    default:       return 1;
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PURCHASE RETURN INVOICE PAGE
// ══════════════════════════════════════════════════════════════════════════════
class PurchaseReturnInvoicePage extends StatefulWidget {
  const PurchaseReturnInvoicePage({super.key});
  @override
  State<PurchaseReturnInvoicePage> createState() => _PurchaseReturnInvoicePageState();
}

class _PurchaseReturnInvoicePageState extends State<PurchaseReturnInvoicePage> {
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

  int    _prNumber = 79;
  String get _prLabel => 'PURCHASE-RETURN-$_prNumber';

  String   _type    = 'Wholesale B-B';
  String   _taxType = 'CGST/SGST';
  String   _taxMode = 'Include Tax';
  DateTime _date        = DateTime.now();
  DateTime _againstDate = DateTime.now();

  bool get _isIncludeTax => _taxMode.toLowerCase().contains('include');
  void _updateTaxMode(String val) {
    setState(() {
      _taxMode = val;
      for (final item in _items) {
        item.isIncludeTax = _isIncludeTax;
      }
    });
  }

  VendorData? _selectedVendor;
  final _vendorSearchCtrl = TextEditingController();
  final _vendorFocusNode  = FocusNode();
  final _vendorFieldKey   = GlobalKey();
  OverlayEntry? _vendorOverlay;

  final _vendorPhone   = TextEditingController();
  final _vendorAddress = TextEditingController();
  final _vendorGstin   = TextEditingController();
  final _refInvoice    = TextEditingController();

  final _freightCtrl   = TextEditingController(text: '0');
  final _otherCtrl     = TextEditingController(text: '0');
  final _roundCtrl     = TextEditingController(text: '0');
  String _deliveryOn   = 'Items Delivery On';
  String _location     = 'Main Location';

  final List<_ReturnItem> _items = [];

  final _searchCtrl = TextEditingController();
  String _query = '';

  bool _isSaving = false;

  List<PurchaseReturnRecord> _records = [];
  bool _isLoadingList = false;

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

  double get _grandTotal => _items.fold(0.0, (s, i) => s + i.total);
  double get _freight => double.tryParse(_freightCtrl.text) ?? 0;
  double get _other   => double.tryParse(_otherCtrl.text)   ?? 0;
  double get _round   => double.tryParse(_roundCtrl.text)   ?? 0;
  double get _finalReturnedTotal => _grandTotal + _freight + _other + _round;

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fetchDiscountOptions();
    _fetchList();
    Future.delayed(Duration.zero, () {
      if (mounted) {
        Provider.of<PurchaseInvoiceProvider>(context, listen: false).fetchLocations();
      }
    });
    _vendorFocusNode.addListener(() {
      if (!_vendorFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (!mounted) return;
          _removeVendorOverlay();
          if (_selectedVendor != null &&
              _vendorSearchCtrl.text != _selectedVendor!.name) {
            _vendorSearchCtrl.text = _selectedVendor!.name;
          }
        });
      }
    });
  }

  @override
  void deactivate() {
    _removeVendorOverlay();
    super.deactivate();
  }

  @override
  void dispose() {
    _removeVendorOverlay();
    _vendorSearchCtrl.dispose();
    _vendorFocusNode.dispose();
    _vendorPhone.dispose();
    _vendorAddress.dispose();
    _vendorGstin.dispose();
    _refInvoice.dispose();
    _freightCtrl.dispose();
    _otherCtrl.dispose();
    _roundCtrl.dispose();
    _searchCtrl.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  // ── Vendor overlay ────────────────────────────────────────────────────────
  void _removeVendorOverlay() {
    final entry = _vendorOverlay;
    _vendorOverlay = null;
    if (entry != null && entry.mounted) {
      try { entry.remove(); } catch (_) {}
      try { entry.dispose(); } catch (_) {}
    }
  }

  Future<void> _showVendorOverlay(String query) async {
    _removeVendorOverlay();
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return;

    debugPrint('ðŸ” [VendorSearch] Searching: "$query"');

    List<VendorData> filtered = [];
    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final lt  = await SessionManager.getLt();
      final ln  = await SessionManager.getLn();

      debugPrint('ðŸ” [VendorSearch] POST type=73 cid=$cid search=$query');

      final url      = Uri.parse('https://tradesoft.co.in/api/mobile/index.php');
      final response = await HttpService.post(url, body: {
        'type'  : '73',
        'cid'   : cid.toString(),
        'uid'   : uid.toString(),
        'lt'    : lt.toString(),
        'ln'    : ln.toString(),
        'search': query,
      });

      debugPrint('ðŸ” [VendorSearch] STATUS: ${response.statusCode}');
      debugPrint('ðŸ” [VendorSearch] BODY  : ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false) {
          final List list = data['data'] ?? [];
          filtered = list.map((v) => VendorData(
            id     : v['id']?.toString()      ?? '',
            name   : v['name']?.toString()    ?? '',
            phone  : v['mobile']?.toString()  ?? '',
            address: v['address']?.toString() ?? '',
            gstin  : '',
          )).toList();
          debugPrint('ðŸ” [VendorSearch] Found ${filtered.length} vendors');
        } else {
          debugPrint('ðŸ” [VendorSearch] API error: ${data['message']}');
        }
      }
    } catch (e, stack) {
      debugPrint('âŒ [VendorSearch] EXCEPTION: $e');
      debugPrint('âŒ [VendorSearch] STACK    : $stack');
    }

    if (filtered.isEmpty) {
      debugPrint('ðŸ” [VendorSearch] No results — overlay skipped');
      return;
    }

    if (!mounted || _selectedVendor != null || _vendorSearchCtrl.text.toLowerCase().trim() != q) {
      debugPrint('ðŸ” [VendorSearch] Input changed or vendor selected. Skipping overlay.');
      return;
    }

    _removeVendorOverlay(); // Ensure no stale overlay exists

    _vendorOverlay = OverlayEntry(
      builder: (ctx) {
        final renderBox =
        _vendorFieldKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox == null) return const SizedBox.shrink();
        final fieldSize   = renderBox.size;
        final fieldOffset = renderBox.localToGlobal(Offset.zero);
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () { _removeVendorOverlay(); _vendorFocusNode.unfocus(); },
              behavior: HitTestBehavior.translucent,
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left : fieldOffset.dx,
            top  : fieldOffset.dy + fieldSize.height + 4,
            width: fieldSize.width,
            child: Material(
              elevation   : 12,
              borderRadius: BorderRadius.circular(10),
              shadowColor : Colors.black26,
              color       : const Color(0xFFEEF0F3),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding   : EdgeInsets.zero,
                      itemCount : filtered.length,
                      separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                      itemBuilder: (_, i) {
                        final v          = filtered[i];
                        final isSelected = _selectedVendor?.id == v.id;
                        return InkWell(
                          onTap: () {
                            debugPrint('âœ… [VendorSearch] Selected: ${v.name} (id=${v.id})');
                            _onVendorSelected(v);
                            _vendorSearchCtrl.text = v.name;
                            _removeVendorOverlay();
                            _vendorFocusNode.unfocus();
                          },
                          child: Container(
                            color: isSelected
                                ? AppColors.primaryLight.withOpacity(0.15)
                                : const Color(0xFFEEF0F3),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(v.name,
                                    style: TextStyle(
                                        fontSize   : 13.5,
                                        fontWeight : isSelected ? FontWeight.w700 : FontWeight.w600,
                                        color      : isSelected ? AppColors.primaryLight : AppColors.textDark)),
                                const SizedBox(height: 2),
                                Text(v.gstin,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMid)),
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
      },
    );

    if (!mounted) return;
    try {
      Overlay.of(context).insert(_vendorOverlay!);
    } catch (_) {
      _vendorOverlay = null;
    }
  }

  Widget _vendorSearchField() {
    return TextField(
      key        : _vendorFieldKey,
      controller : _vendorSearchCtrl,
      focusNode  : _vendorFocusNode,
      style      : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
      decoration : _dec('Search by name, phone, GSTIN...').copyWith(
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 12, right: 6),
          child: Icon(Icons.search_rounded, size: 18, color: AppColors.textMid),
        ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: _vendorSearchCtrl.text.isNotEmpty
            ? GestureDetector(
          onTap: () {
            setState(() {
              _selectedVendor = null;
              _vendorSearchCtrl.clear();
              _vendorPhone.clear();
              _vendorAddress.clear();
              _vendorGstin.clear();
            });
            _removeVendorOverlay();
            _vendorFocusNode.unfocus();
          },
          child: const Icon(Icons.close_rounded, size: 17, color: AppColors.textLight),
        )
            : const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
      ),
      onChanged: (v) {
        setState(() {});
        if (v.trim().isEmpty) {
          _removeVendorOverlay();
        } else {
          _showVendorOverlay(v);
        }
      },
    );
  }

  void _onVendorSelected(VendorData? v) {
    _selectedVendor     = v;
    _vendorPhone.text   = v?.phone   ?? '';
    _vendorAddress.text = v?.address ?? '';
    _vendorGstin.text   = v?.gstin   ?? '';
    setState(() {});
  }

  void _onProductSelected(_ReturnItem item, PiProductModel product) {
    item.product        = product;
    item.priceCtrl.text = product.price.toStringAsFixed(0);
    item.qtyCtrl.text   = '1';
    item.tax            = product.tax.toString();
    debugPrint('âœ… [ProductSearch] Selected: ${product.name} (id=${product.id}) price=${product.price}');
    setState(() {});
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _fmtForApi(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool isAgainst) async {
    final picked = await showDatePicker(
      context    : context,
      initialDate: isAgainst ? _againstDate : _date,
      firstDate  : DateTime(2020),
      lastDate   : DateTime(2035),
      builder    : (ctx, child) => Theme(
        data : Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primaryLight)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isAgainst ? _againstDate = picked : _date = picked);
    }
  }

  List<PurchaseReturnRecord> get _filtered {
    List<PurchaseReturnRecord> baseList = _records.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    if (_query.isEmpty) return baseList;
    final q = _query.toLowerCase();
    return baseList.where((r) =>
    r.supplierName.toLowerCase().contains(q) ||
        r.invoiceNo.toLowerCase().contains(q)    ||
        r.phone.contains(q)).toList();
  }

  Future<void> _fetchList() async {
    setState(() => _isLoadingList = true);
    try {
      final cid      = await SessionManager.getCid();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();

      final url = Uri.parse('https://tradesoft.co.in/api/mobile/index.php');
      final response = await HttpService.post(url, body: {
        'cid':       (cid.toString() == '0' || cid.toString().isEmpty) ? '' : cid.toString(),
        'type':      '70',
        'device_id': (deviceId.toString().isEmpty) ? '123' : deviceId.toString(),
        'lt':        (lt.toString() == '0' || lt.toString().isEmpty) ? '123' : lt.toString(),
        'ln':        (ln.toString() == '0' || ln.toString().isEmpty) ? '123' : ln.toString(),
        'form':      'sm_main_form_79',
        'select':    'sm_main_form_79.,sm_main_form_79_1.',
        'join':      'INNER JOIN sm_main_form_79_1 ON sm_main_form_79.id=sm_main_form_5_1.mid',
      });


      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false) {
          final List list = data['data'] ?? [];
          _records = list.map((v) {
            String sTypeStr = 'Retail B-C';
            final rawType = v['s_type']?.toString();
            if (rawType == '2') {
              sTypeStr = 'Wholesale B-B';
            } else if (rawType == '3') {
              sTypeStr = 'Export';
            }

            String taxTypeStr = 'CGST/SGST';
            if (v['mtax_type'] == '2') {
              taxTypeStr = 'IGST';
            } else if (v['mtax_type'] == '3') taxTypeStr = 'No Tax';

            String taxModeStr = 'Include Tax';
            if (v['mtax'] == '2') taxModeStr = 'Exclude Tax';

            List<PurchaseReturnSubItem> parsedItems = [];
            final rawSub = v['items'] ?? v['subdata'];
            if (rawSub is List) {
              parsedItems = rawSub
                  .map((e) => PurchaseReturnSubItem.fromJson(e as Map<String, dynamic>))
                  .toList();
            } else if (rawSub is String && rawSub.isNotEmpty) {
              try {
                final decoded = jsonDecode(rawSub);
                if (decoded is List) {
                  parsedItems = decoded
                      .map((e) => PurchaseReturnSubItem.fromJson(e as Map<String, dynamic>))
                      .toList();
                }
              } catch (_) {}
            }

            return PurchaseReturnRecord(
              id: int.tryParse(v['id']?.toString() ?? '0') ?? 0,
              invoiceNo: v['refr']?.toString() ?? '',
              supplierName: (v['name']?.toString() ?? '').replaceAll('&quot;', ''),
              phone: (v['mobile']?.toString() ?? '').replaceAll('&quot;', ''),
              date: v['date']?.toString() ?? '',
              againstDate: v['adate']?.toString() ?? '',
              type: sTypeStr,
              taxType: taxTypeStr,
              taxMode: taxModeStr,
              subTotal: double.tryParse(v['total']?.toString() ?? '0') ?? 0,
              discount: double.tryParse(v['Discount']?.toString() ?? '0') ?? 0,
              taxTotal: double.tryParse(v['taxtotal']?.toString() ?? '0') ?? 0,
              total: double.tryParse(v['totalaftertax']?.toString() ?? '0') ?? 0,
              address: (v['address']?.toString() ?? '').replaceAll('&quot;', ''),
              gstin: '',
              freight: v['freight']?.toString() ?? '0',
              other: v['other']?.toString() ?? '0',
              round: v['round']?.toString() ?? '0',
              location: v['stock_loc']?.toString() ?? '',
              deliveryOn: v['delivery_on']?.toString() ?? '',
              items: parsedItems,
              printUrl: v['print_url']?.toString() ?? '',
            );
          }).toList();
        }
      }
    } catch (e) {
      debugPrint('âŒ Fetch list error: $e');
    } finally {
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  void _openDetail(PurchaseReturnRecord record) {
    showModalBottomSheet(
      context            : context,
      isScrollControlled : true,
      useSafeArea        : true,
      backgroundColor    : Colors.transparent,
      builder            : (_) => _PurchaseReturnDetailSheet(
        record: record,
        onUpdate: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  // ── Save Return API ───────────────────────────────────────────────────────
  Future<void> _saveReturn({bool printAfter = false}) async {
    if (_vendorSearchCtrl.text.trim().isEmpty) {
      debugPrint('âŒ [SaveReturn] Validation failed: supplier empty');
      _showErrorSnack('Please select or enter a supplier.');
      return;
    }

    final validItems = _items.where((i) => i.product != null).toList();
    if (validItems.isEmpty) {
      debugPrint('âŒ [SaveReturn] Validation failed: no items');
      _showErrorSnack('Please add at least one return item.');
      return;
    }

    setState(() => _isSaving = true);
    debugPrint('══════════════════════════════════════════');
    debugPrint('ðŸš€ [SaveReturn] BEGIN — printAfter=$printAfter');

    try {
      final cid      = await SessionManager.getCid();
      final uid      = await SessionManager.getUid();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();

      debugPrint('   Session â†’ cid=$cid uid=$uid lt=$lt ln=$ln deviceId=$deviceId');

      final double grandTotal    = validItems.fold(0.0, (s, i) => s + i.total);
      final double totalDiscount = validItems.fold(0.0, (s, i) => s + i.discAmt * i.qty);
      final double totalTax      = validItems.fold(0.0, (s, i) => s + i.taxAmt);
      final double subTotal      = validItems.fold(0.0, (s, i) => s + i.taxableSubTotal);

      debugPrint('   Grand total    : $grandTotal');
      debugPrint('   Total discount : $totalDiscount');
      debugPrint('   Total tax      : $totalTax');
      debugPrint('   Items count    : ${validItems.length}');

      // mtax: 1 = Include Tax, 2 = Exclude Tax
      final int mtaxVal = _isIncludeTax ? 1 : 2;

      final List<Map<String, dynamic>> subdata = [];

      for (int idx = 0; idx < validItems.length; idx++) {
        final item   = validItems[idx];
        final taxPct = item.taxPct;
        final mode   = _mTaxTypeFromString(_taxType);

        double cgst = 0, sgst = 0, igst = 0;
        if (mode == 1) {
          cgst = taxPct / 2;
          sgst = taxPct / 2;
        } else if (mode == 2) {
          igst = taxPct;
        }

        final double taxable = item.taxableSubTotal;
        final double fprice  = item.isIncludeTax
            ? item.price
            : (item.price - item.discAmt) * (1 + taxPct / 100);

        subdata.add({
          'pname': item.product!.name,
          'roll': int.tryParse(item.rollCtrl.text.trim()) ?? 2,
          'pid': int.tryParse(item.product!.id.toString()) ?? 0,
          'batch': item.rollCtrl.text.trim().isNotEmpty ? item.rollCtrl.text.trim() : 'B002',
          'batchid': 5,
          'price': item.price,
          'qty': item.qty,
          'tax_per': taxPct,
          'dis': item.disc,
          'disc': item.discAmt,
          'cgst': cgst,
          'sgst': sgst,
          'igst': igst,
          'taxable': taxable,
          'fprice': fprice,
          'tax': item.taxAmt,
          'total': item.total,
          'totalaftertax': item.total,
        });
      }

      final Map<String, String> body = {
        'type'         : '79',
        'cid'          : cid.toString(),
        'uid'          : uid.toString(),
        'lt'           : lt.toString(),
        'ln'           : ln.toString(),
        'device_id'    : deviceId.toString(),
        's_type'       : _sTypeFromString(_type).toString(),
        'mtax_type'    : _mTaxTypeFromString(_taxType).toString(),
        'mtax'         : mtaxVal.toString(),
        'name'         : _vendorSearchCtrl.text.trim(),
        'mobile'       : _vendorPhone.text.trim(),
        'address'      : _vendorAddress.text.trim(),
        'sup_id'       : _selectedVendor?.id ?? '',
        'cus_id'       : _selectedVendor?.id ?? '',
        'date'         : _fmtForApi(_date),
        'adate'        : _fmtForApi(_againstDate),
        'refr'         : _refInvoice.text.trim(),
        'freight'      : _freightCtrl.text.trim(),
        'other'        : _otherCtrl.text.trim(),
        'round'        : _roundCtrl.text.trim(),
        'stock_loc'    : _location,
        'delivery_on'  : _deliveryOn,
        'total'        : subTotal.toStringAsFixed(2),
        'taxtotal'     : totalTax.toStringAsFixed(2),
        'Discount'     : totalDiscount.toStringAsFixed(2),
        'totalaftertax': _finalReturnedTotal.toStringAsFixed(2),
        'item_count'   : validItems.length.toString(),
        'sub_count'    : validItems.length.toString(),
        'data'         : jsonEncode(subdata),
      };

      debugPrint('ðŸ“¤ [SaveReturn] REQUEST BODY:');
      body.forEach((k, v) => debugPrint('   $k = $v'));

      final url      = Uri.parse('https://tradesoft.co.in/api/mobile/index.php');
      final response = await HttpService.post(url, body: body);

      debugPrint('ðŸ“¥ [SaveReturn] STATUS CODE : ${response.statusCode}');
      debugPrint('ðŸ“¥ [SaveReturn] RAW RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        debugPrint('âŒ [SaveReturn] HTTP error ${response.statusCode}');
        _showErrorSnack('Server error (${response.statusCode}). Try again.');
        return;
      }

      final Map<String, dynamic> data = json.decode(response.body);

      debugPrint('âœ… [SaveReturn] error         : ${data['error']}');
      debugPrint('âœ… [SaveReturn] message       : ${data['message']}');
      debugPrint('âœ… [SaveReturn] error_msg     : ${data['error_msg']}');
      debugPrint('âœ… [SaveReturn] main_insert_id: ${data['main_insert_id']}');

      final subDebug = data['sub_debug'] as List? ?? [];
      for (final row in subDebug) {
        debugPrint('   sub_row ${row['row_no']} â†’ result: ${row['result']}');
      }

      if (data['error'] == true || data['error'] == 'true') {
        final errMsg = data['error_msg']?.toString()
            ?? data['message']?.toString()
            ?? 'Failed to save return.';
        debugPrint('âŒ [SaveReturn] API error: $errMsg');
        _showErrorSnack(errMsg);
        return;
      }

      final insertId = data['main_insert_id']?.toString() ?? '';
      debugPrint('ðŸŽ‰ [SaveReturn] Saved! Insert ID: $insertId');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(printAfter
            ? 'Return saved! (ID: $insertId) Preparing printâ€¦'
            : 'Return saved successfully! (ID: $insertId)'),
        backgroundColor  : AppColors.green,
        behavior         : SnackBarBehavior.floating,
        duration         : const Duration(seconds: 3),
      ));

      setState(() {
        _prNumber++;
        _tab = 1;
        for (final i in _items) {
          i.dispose();
        }
        _items.clear();
        _selectedVendor = null;
        _vendorSearchCtrl.clear();
        _vendorPhone.clear();
        _vendorAddress.clear();
        _vendorGstin.clear();
        _refInvoice.clear();
        _freightCtrl.text = '0';
        _otherCtrl.text   = '0';
        _roundCtrl.text   = '0';
        _deliveryOn       = 'Items Delivery On';
        _location         = 'Main Location';
        _date        = DateTime.now();
        _againstDate = DateTime.now();
        _type        = 'Wholesale B-B';
        _taxType     = 'CGST/SGST';
        _taxMode     = 'Include Tax';
        for (int k = 0; k < _expanded.length; k++) {
          _expanded[k] = false;
        }
        _expanded[1] = true;
      });

      _fetchList();

    } catch (e, stack) {
      debugPrint('âŒ [SaveReturn] EXCEPTION: $e');
      debugPrint('âŒ [SaveReturn] STACK    : $stack');
      _showErrorSnack('Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
      debugPrint('══════════════════════════════════════════');
    }
  }

  void _showErrorSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg),
      backgroundColor: AppColors.red,
      behavior       : SnackBarBehavior.floating,
      duration       : const Duration(seconds: 3),
    ));
  }

  // ── UI Helpers ────────────────────────────────────────────────────────────
  Widget _lbl(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(children: [
      Text(t, style: const TextStyle(
          fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
      if (trailing != null) ...[const SizedBox(width: 6), Flexible(child: trailing)],
    ]),
  );

  InputDecoration _dec(String hint, {bool hasError = false}) => InputDecoration(
    hintText  : hint,
    hintStyle : const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled    : true,
    fillColor : hasError ? const Color(0xFFFFF0F0) : Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: hasError ? AppColors.red : AppColors.border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: hasError ? AppColors.red : AppColors.border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
            color: hasError ? AppColors.red : AppColors.primaryLight, width: 1.5)),
  );

  Widget _tf(TextEditingController c, String hint,
      {TextInputType kb = TextInputType.text,
        int lines = 1, bool hasError = false, VoidCallback? onChange}) =>
      TextField(
        controller : c,
        keyboardType: kb,
        maxLines   : lines,
        onChanged  : onChange != null ? (_) => onChange() : null,
        style      : TextStyle(fontSize: 13.5,
            color: hasError ? AppColors.red : AppColors.textDark),
        decoration : _dec(hint, hasError: hasError),
      );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue    : val,
        onChanged: fn,
        isExpanded: true,
        icon     : const Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: AppColors.textMid),
        style    : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(''),
        items    : opts.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))).toList(),
      );

  Widget _row2(Widget a, Widget b) => Row(children: [
    Expanded(child: a), const SizedBox(width: 12), Expanded(child: b),
  ]);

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

  Widget _dateFld(DateTime dt, bool isAgainst) => GestureDetector(
    onTap: () => _pickDate(isAgainst),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color        : Colors.white,
        borderRadius : BorderRadius.circular(8),
        border       : Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textMid),
        const SizedBox(width: 8),
        Text(_fmt(dt), style: const TextStyle(fontSize: 13.5, color: AppColors.textDark)),
      ]),
    ),
  );

  // ── Badges ────────────────────────────────────────────────────────────────
  Widget _stockBadge(int stock) {
    final isLow   = stock <= 3;
    final color   = isLow ? AppColors.red : AppColors.stockGreen;
    final bgColor = isLow ? const Color(0xFFFFEBEE) : AppColors.stockBg;
    final icon    = isLow ? Icons.warning_amber_rounded : Icons.inventory_2_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
          color       : bgColor,
          borderRadius: BorderRadius.circular(20),
          border      : Border.all(color: color.withOpacity(0.3))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text('Stock: $stock',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }

  // ── Item Preview Card ─────────────────────────────────────────────────────
  Widget _itemPreviewCard(int i) {
    final item = _items[i];
    if (item.product == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: AppColors.border),
        boxShadow   : [BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width  : double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color       : AppColors.red.withOpacity(0.05),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border      : const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color       : AppColors.red.withOpacity(0.12),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text('${i + 1}', style: const TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.red)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(item.product!.name,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700,
                    color: AppColors.textDark),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _previewCell('Roll',
                item.rollCtrl.text.isNotEmpty ? item.rollCtrl.text : '—')),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _previewCell('Price', 'Rs. ${item.price.toStringAsFixed(2)}')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _previewCell('Return Qty', item.qty.toStringAsFixed(0))),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _previewCell('Tax', '${item.tax}%')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(
          child: Row(children: [
            Expanded(child: _previewCell('Discount',
                item.discAmt > 0 ? '- Rs. ${item.discAmt.toStringAsFixed(2)}' : '—')),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: _previewCell('Tax Amt', 'Rs. ${item.taxAmt.toStringAsFixed(2)}')),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Return Total',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('Rs. ${item.total.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w800, color: AppColors.red)),
            ]),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => setState(() { item.dispose(); _items.removeAt(i); }),
              child: Container(
                padding   : const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color       : const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(8),
                  border      : Border.all(color: AppColors.red.withOpacity(0.25)),
                ),
                child: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.red),
              ),
            ),
          ]),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        GestureDetector(
          onTap: () => _showItemFormSheet(existingIndex: i),
          child: Container(
            padding   : const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.edit_outlined, size: 14, color: AppColors.primaryLight),
              SizedBox(width: 5),
              Text('Edit', style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: AppColors.primaryLight)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _previewCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark)),
    ]),
  );

  // ══════════════════════════════════════════════════════════════════════════
  //  ADD / EDIT ITEM SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _showItemFormSheet({int? existingIndex}) {
    final isEdit   = existingIndex != null;
    final workItem = isEdit
        ? _items[existingIndex]
        : (_ReturnItem()..isIncludeTax = _isIncludeTax);

    bool itemCommitted = false;

    final productSearchCtrl = TextEditingController(text: workItem.product?.name ?? '');
    final productFocusNode  = FocusNode();
    bool  ctrlsDisposed     = false;

    void disposeLocalCtrls() {
      if (ctrlsDisposed) return;
      ctrlsDisposed = true;
      productSearchCtrl.dispose();
      productFocusNode.dispose();
    }

    bool showDropdown = false;

    showModalBottomSheet(
      context            : context,
      isScrollControlled : true,
      useSafeArea        : true,
      backgroundColor    : Colors.transparent,
      builder: (sheetCtx) => Consumer<PurchaseInvoiceProvider>(
        builder: (sheetCtx, provider, child) {
          return StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              void rebuild() {
                if (!ctrlsDisposed) setSheetState(() {});
              }

              Widget productField() {
                final results   = provider.productSearchResults;
                final isLoading = provider.productSearchLoading;
                final error     = provider.productSearchError;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color       : Colors.white,
                        borderRadius: showDropdown
                            ? const BorderRadius.vertical(top: Radius.circular(8))
                            : BorderRadius.circular(8),
                        border: Border.all(
                          color: showDropdown ? AppColors.primaryLight : AppColors.border,
                          width: showDropdown ? 1.5 : 1,
                        ),
                      ),
                      child: Row(children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 12, right: 8),
                          child: Icon(Icons.search_rounded, size: 18, color: AppColors.textMid),
                        ),
                        Expanded(
                          child: TextField(
                            controller : ctrlsDisposed ? TextEditingController() : productSearchCtrl,
                            focusNode  : ctrlsDisposed ? FocusNode() : productFocusNode,
                            style      : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                            decoration : const InputDecoration(
                              hintText      : 'Search product...',
                              hintStyle     : TextStyle(color: AppColors.textLight, fontSize: 13),
                              border        : InputBorder.none,
                              enabledBorder : InputBorder.none,
                              focusedBorder : InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                              filled        : false,
                            ),
                            onTap: () {
                              if (ctrlsDisposed) return;
                              provider.searchProductsOnline(query: productSearchCtrl.text);
                              setSheetState(() => showDropdown = true);
                            },
                            onChanged: (v) {
                              if (ctrlsDisposed) return;
                              provider.searchProductsOnline(query: v);
                              setSheetState(() => showDropdown = true);
                            },
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            if (ctrlsDisposed) return;
                            if (workItem.product != null || productSearchCtrl.text.isNotEmpty) {
                              workItem.product = null;
                              workItem.priceCtrl.clear();
                              workItem.qtyCtrl.text = '1';
                              productSearchCtrl.clear();
                              provider.clearProductSearch();
                              setSheetState(() => showDropdown = false);
                              rebuild();
                            } else {
                              provider.searchProductsOnline(query: productSearchCtrl.text);
                              setSheetState(() => showDropdown = !showDropdown);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12, left: 6),
                            child: ctrlsDisposed
                                ? const SizedBox(width: 18, height: 18)
                                : (workItem.product != null || productSearchCtrl.text.isNotEmpty
                                ? const Icon(Icons.close_rounded, size: 17, color: AppColors.textLight)
                                : AnimatedRotation(
                              turns   : showDropdown ? 0.5 : 0,
                              duration: const Duration(milliseconds: 200),
                              child   : const Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 18, color: AppColors.textMid),
                            )),
                          ),
                        ),
                      ]),
                    ),

                    if (showDropdown)
                      Container(
                        constraints: const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          color       : const Color(0xFFEEF0F3),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                          border      : Border.all(color: AppColors.primaryLight, width: 1.5),
                        ),
                        child: isLoading
                            ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Center(
                            child: SizedBox(
                              width : 22,
                              height: 22,
                              child : CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color      : AppColors.primaryLight,
                              ),
                            ),
                          ),
                        )
                            : error != null
                            ? Padding(
                          padding: const EdgeInsets.all(14),
                          child  : Text(error,
                              style: const TextStyle(fontSize: 13, color: AppColors.red)),
                        )
                            : results.isEmpty
                            ? const SizedBox.shrink()
                            : ClipRRect(
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding   : EdgeInsets.zero,
                            itemCount : results.length,
                            separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                            itemBuilder: (_, idx) {
                              final p = results[idx];
                              final isSelected = workItem.product?.id == p.id;
                              return InkWell(
                                onTap: () {
                                  if (ctrlsDisposed) return;
                                  _onProductSelected(workItem, p);
                                  productSearchCtrl.text = p.name;
                                  productFocusNode.unfocus();
                                  provider.clearProductSearch();
                                  setSheetState(() => showDropdown = false);
                                },
                                child: Container(
                                  color: isSelected
                                      ? AppColors.primaryLight.withOpacity(0.15)
                                      : const Color(0xFFEEF0F3),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Row(children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(p.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize  : 13.5,
                                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                                color: isSelected ? AppColors.primaryLight : AppColors.textDark,
                                              )),
                                          const SizedBox(height: 2),
                                          Text('Rs.${p.price.toStringAsFixed(0)}  •  Stock: ${p.stock}',
                                              style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(Icons.check_rounded, size: 16, color: AppColors.primaryLight),
                                  ]),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                );
              }

              Widget lbl(String t, {Widget? trailing}) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(children: [
                  Text(t, style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
                  if (trailing != null) ...[const SizedBox(width: 6), Flexible(child: trailing)],
                ]),
              );

              Widget tf(TextEditingController c, String hint,
                  {TextInputType kb = TextInputType.text}) =>
                  TextField(
                    controller  : c,
                    keyboardType: kb,
                    onChanged   : (_) => rebuild(),
                    style       : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                    decoration  : _dec(hint),
                  );

              final keyboardHeight = MediaQuery.of(sheetCtx).viewInsets.bottom;

              return SafeArea(
                top: false,
                child: GestureDetector(
                  onTap: () {
                    if (showDropdown) {
                      if (!ctrlsDisposed) productFocusNode.unfocus();
                      setSheetState(() => showDropdown = false);
                    }
                  },
                  behavior: HitTestBehavior.deferToChild,
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 150),
                    curve   : Curves.easeOut,
                    padding : EdgeInsets.only(bottom: keyboardHeight),
                    child   : Container(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(sheetCtx).size.height * 0.92),
                      decoration: const BoxDecoration(
                        color       : Color(0xFFF4F6F9),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [

                        // Header
                        Container(
                          decoration: const BoxDecoration(
                            color       : AppColors.primaryLight,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Row(children: [
                            Text(isEdit ? 'Edit Return Item' : 'Add Return Item',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                            const Spacer(),
                            GestureDetector(
                              onTap: () {
                                provider.clearProductSearch();
                                if (!isEdit && !itemCommitted) workItem.dispose();
                                Navigator.pop(sheetCtx);
                              },
                              child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                            ),
                          ]),
                        ),

                        // Form body
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                lbl('Goods & Services Description'),
                                productField(),
                                const SizedBox(height: 12),

                                lbl('Roll No'),
                                tf(workItem.rollCtrl, 'Roll no'),
                                const SizedBox(height: 12),

                                Row(children: [
                                  Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        lbl('Price Rs.'),
                                        tf(workItem.priceCtrl, '0.00',
                                            kb: const TextInputType.numberWithOptions(decimal: true)),
                                      ])),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        lbl('Quantity',
                                            trailing: workItem.product != null
                                                ? _stockBadge(workItem.product!.stock)
                                                : null),
                                        tf(workItem.qtyCtrl, '1',
                                            kb: const TextInputType.numberWithOptions(decimal: true)),
                                      ])),
                                ]),
                                const SizedBox(height: 12),

                                Row(children: [
                                  Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        lbl('Discount'),
                                        Container(
                                          decoration: BoxDecoration(
                                              color       : Colors.white,
                                              borderRadius: BorderRadius.circular(8),
                                              border      : Border.all(color: AppColors.border)),
                                          child: Row(children: [
                                            SizedBox(
                                              width: 72,
                                              child: DropdownButtonFormField<String>(
                                                value: (_discountOptions.isNotEmpty && _discountOptions.any((o) => o['label'] == workItem.discType || o['value'] == workItem.discType))
                                                    ? (_discountOptions.firstWhere((o) => o['label'] == workItem.discType || o['value'] == workItem.discType, orElse: () => _discountOptions.first)['label'])
                                                    : (_discountOptions.isNotEmpty ? _discountOptions.first['label'] : workItem.discType),
                                                isExpanded: true,
                                                onChanged : (v) { workItem.discType = v!; rebuild(); },
                                                icon     : const Icon(Icons.arrow_drop_down_rounded,
                                                    size: 16, color: AppColors.textMid),
                                                style    : const TextStyle(fontSize: 13, color: AppColors.textDark),
                                                decoration: const InputDecoration(
                                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                  border        : InputBorder.none,
                                                  enabledBorder : InputBorder.none,
                                                  focusedBorder : InputBorder.none,
                                                  filled        : false,
                                                ),
                                                items: (_discountOptions.isNotEmpty
                                                        ? _discountOptions.map((e) => e['label']!).toList()
                                                        : ['%', '\u20B9'])
                                                    .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                                    .toList(),
                                              ),
                                            ),
                                            Container(width: 1, height: 38, color: AppColors.border),
                                            Expanded(
                                              child: TextField(
                                                controller  : workItem.discCtrl,
                                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                                onChanged   : (_) => rebuild(),
                                                style       : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                                                decoration  : const InputDecoration(
                                                  hintText      : '0',
                                                  hintStyle     : TextStyle(color: AppColors.textLight, fontSize: 13),
                                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                  border        : InputBorder.none,
                                                  enabledBorder : InputBorder.none,
                                                  focusedBorder : InputBorder.none,
                                                  filled        : false,
                                                ),
                                              ),
                                            ),
                                          ]),
                                        ),
                                      ])),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        lbl('Tax (%)'),
                                        DropdownButtonFormField<String>(
                                          initialValue    : workItem.tax,
                                          isExpanded: true,
                                          onChanged : (v) { workItem.tax = v!; rebuild(); },
                                          icon      : const Icon(Icons.keyboard_arrow_down_rounded,
                                              size: 18, color: AppColors.textMid),
                                          style     : const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                                          decoration: _dec(''),
                                          items: ['0', '5', '12', '18', '28']
                                              .map((e) => DropdownMenuItem(value: e, child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                                              .toList(),
                                        ),
                                      ])),
                                ]),
                                const SizedBox(height: 14),

                                Row(children: [
                                  Expanded(child: Container(
                                    padding   : const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    decoration: BoxDecoration(
                                        color       : const Color(0xFFF4F6F9),
                                        borderRadius: BorderRadius.circular(8),
                                        border      : Border.all(color: AppColors.border)),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      const Text('Tax Amt', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text('Rs. ${workItem.taxAmt.toStringAsFixed(2)}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMid)),
                                    ]),
                                  )),
                                  const SizedBox(width: 10),
                                  Expanded(child: Container(
                                    padding   : const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    decoration: BoxDecoration(
                                        color       : AppColors.red.withOpacity(0.06),
                                        borderRadius: BorderRadius.circular(8),
                                        border      : Border.all(color: AppColors.red.withOpacity(0.18))),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      const Text('Return Total', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                      const SizedBox(height: 2),
                                      Text('Rs. ${workItem.total.toStringAsFixed(2)}',
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.red)),
                                    ]),
                                  )),
                                ]),
                                const SizedBox(height: 16),

                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      if (!isEdit) {
                                        itemCommitted = true;
                                        setState(() => _items.add(workItem));
                                      } else {
                                        setState(() {});
                                      }
                                      provider.clearProductSearch();
                                      Navigator.pop(sheetCtx);
                                    },
                                    icon : const Icon(Icons.check_rounded, size: 18),
                                    label: Text(
                                      isEdit ? 'Update Return Item' : 'Save Return Item',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryLight,
                                      foregroundColor: Colors.white,
                                      minimumSize    : const Size(double.infinity, 50),
                                      shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) context.read<PurchaseInvoiceProvider>().clearProductSearch();
      Future.delayed(const Duration(milliseconds: 300), () { disposeLocalCtrls(); });
    });
  }

  // ── Summary row ───────────────────────────────────────────────────────────
  Widget _summaryRow(String label, String value,
      {bool bold = false, Color? color}) =>
      Row(children: [
        Text(label, style: TextStyle(
            fontSize: 12.5, color: AppColors.textMid,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
        const Spacer(),
        Text(value, style: TextStyle(
            fontSize  : bold ? 15 : 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color     : color ?? AppColors.textDark)),
      ]);

  // ── Accordion ─────────────────────────────────────────────────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: EdgeInsets.only(top: index == 0 ? 0 : 6, bottom: 4),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: AppColors.border),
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
                  if (mounted) _vendorFocusNode.requestFocus();
                });
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Text(title, style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700,
                    color: AppColors.primary, letterSpacing: 0.3)),
                const Spacer(),
                AnimatedRotation(
                  turns   : isOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child   : const Icon(Icons.keyboard_arrow_down_rounded,
                      size: 20, color: AppColors.textMid),
                ),
              ]),
            ),
          ),
          if (isOpen) const Divider(height: 1, thickness: 1, color: AppColors.border),
          if (isOpen) Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child  : body,
          ),
        ],
      ),
    );
  }

  // ── Toggle Tab Bar ────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final r  = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.035, vertical: sh * 0.005),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tab = 1),
            child: AnimatedContainer(
              duration : const Duration(milliseconds: 200),
              padding  : EdgeInsets.symmetric(vertical: sh * 0.013),
              decoration: BoxDecoration(
                color       : _tab == 1 ? AppColors.primaryLight : Colors.white,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(r), bottomLeft: Radius.circular(r)),
                border: Border.all(color: _tab == 1 ? AppColors.primaryLight : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.list_alt_rounded,
                    size: sw * 0.038, color: _tab == 1 ? Colors.white : AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Text('VIEW LIST', style: TextStyle(
                    fontSize: sw * 0.030, fontWeight: FontWeight.w700,
                    color: _tab == 1 ? Colors.white : AppColors.textMid)),
              ]),
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tab = 0),
            child: AnimatedContainer(
              duration : const Duration(milliseconds: 200),
              padding  : EdgeInsets.symmetric(vertical: sh * 0.013),
              decoration: BoxDecoration(
                color       : _tab == 0 ? AppColors.primaryLight : Colors.white,
                borderRadius: BorderRadius.only(
                    topRight: Radius.circular(r), bottomRight: Radius.circular(r)),
                border: Border.all(color: _tab == 0 ? AppColors.primaryLight : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_rounded,
                    size: sw * 0.038, color: _tab == 0 ? Colors.white : AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Text('ADD NEW', style: TextStyle(
                    fontSize: sw * 0.030, fontWeight: FontWeight.w700,
                    color: _tab == 0 ? Colors.white : AppColors.textMid)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _prNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(left: sw * 0.035, right: sw * 0.035, bottom: sh * 0.008),
      child: Row(children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: sw * 0.030, vertical: sh * 0.008),
          decoration: BoxDecoration(
            color       : AppColors.primaryLight.withOpacity(0.06),
            borderRadius: BorderRadius.circular(sw * 0.010),
            border      : Border.all(color: AppColors.primaryLight.withOpacity(0.15)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.assignment_return_rounded,
                size: sw * 0.035, color: AppColors.primaryLight),
            SizedBox(width: sw * 0.015),
            Text('Return No: ', style: TextStyle(
                fontSize: sw * 0.031, color: AppColors.primaryLight, fontWeight: FontWeight.w500)),
            Flexible(
              child: Text(_prLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: sw * 0.033, color: AppColors.primary,
                      fontWeight: FontWeight.w800, letterSpacing: 0.4)),
            ),
          ]),
        ),
      ]),
    );
  }

  // ── ADD NEW BODY ──────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key    : const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
    child  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      _accordion('Return Settings', 0,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Type'),
              _dd(_type, ['Wholesale B-B', 'Retail B-C', 'Export'],
                      (v) => setState(() => _type = v!)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Tax Type'),
              _dd(_taxType, ['CGST/SGST', 'IGST', 'No Tax'],
                      (v) => setState(() => _taxType = v!)),
            ]),
          ),
          const SizedBox(height: 10),
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Tax Mode'),
              _dd(_taxMode, ['Include Tax', 'Exclude Tax'], (v) => _updateTaxMode(v!)),
            ]),
            const SizedBox(),
          ),
        ]),
      ),

      _accordion('Supplier Details', 1,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _lbl('Supplier Name *'),
            const Spacer(),
            GestureDetector(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LedgerPage(
                        initialTab: 1, initialCategory: '2', showAppBar: true)));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color       : AppColors.primaryLight.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                  border      : Border.all(color: AppColors.primaryLight.withOpacity(0.4)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_rounded, size: 13, color: AppColors.primaryLight),
                  SizedBox(width: 3),
                  Text('Add', style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryLight)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 5),
          _vendorSearchField(),
          const SizedBox(height: 10),
          _lbl('Address'),
          _tf(_vendorAddress, 'Address', lines: 2),
        ]),
      ),

      _accordion('Return Info', 2,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Return Date'),
              _dateFld(_date, false),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Against Date'),
              _dateFld(_againstDate, true),
            ]),
          ),
          const SizedBox(height: 10),
          _lbl('Against Invoice No'),
          _tf(_refInvoice, 'e.g. PI-001'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color       : AppColors.yellow.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border      : Border.all(color: AppColors.yellow.withOpacity(0.30)),
            ),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline_rounded, size: 14, color: AppColors.yellow),
              SizedBox(width: 8),
              Expanded(child: Text(
                'Enter the original Purchase Invoice No in "Against Invoice No" for proper return tracking.',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMid, height: 1.4),
              )),
            ]),
          ),
        ]),
      ),

      _accordion('Return Items', 3,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            onTap: () => _showItemFormSheet(),
            child: Container(
              padding   : const EdgeInsets.symmetric(vertical: 11),
              margin    : const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                  color       : AppColors.primaryLight.withOpacity(0.06),
                  border      : Border.all(color: AppColors.primaryLight),
                  borderRadius: BorderRadius.circular(8)),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_rounded, size: 17, color: AppColors.primaryLight),
                SizedBox(width: 6),
                Text('Add Item', style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryLight)),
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
              padding  : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                  color       : AppColors.red.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border      : Border.all(color: AppColors.red.withOpacity(0.12))),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Return Total', style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMid)),
                Flexible(child: Text('Rs. ${fmtAmt(_grandTotal)}',
                    textAlign: TextAlign.end, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.red))),
              ]),
            ),
            const SizedBox(height: 10),
            Container(
              padding  : const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color       : AppColors.bg,
                  borderRadius: BorderRadius.circular(8),
                  border      : Border.all(color: AppColors.border)),
              child: Column(children: [
                _summaryRow('Total Items', '${_items.length}'),
                const SizedBox(height: 8),
                _summaryRow('Total Discount',
                    '- Rs. ${_items.fold(0.0, (s, i) => s + i.discAmt).toStringAsFixed(2)}',
                    color: Colors.redAccent),
                const SizedBox(height: 8),
                _summaryRow('Total Tax',
                    'Rs. ${_items.fold(0.0, (s, i) => s + i.taxAmt).toStringAsFixed(2)}',
                    color: AppColors.textMid),
                const Divider(height: 16, color: AppColors.border),
                _summaryRow('Return Total', 'Rs. ${fmtAmt(_grandTotal)}',
                    bold: true, color: AppColors.red),
              ]),
            ),
          ],
        ]),
      ),

      _accordion('Payment', 4,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Items Delivery On'),
              _dd(_deliveryOn, ['Items Delivery On', 'Items Delivery Off'],
                      (v) => setState(() => _deliveryOn = v!)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Location'),
              Consumer<PurchaseInvoiceProvider>(
                builder: (context, provider, child) {
                  final names = provider.locationNames;
                  if (names.isEmpty) return _dd('Main Location', ['Main Location'], (v) {});
                  if (!names.contains(_location)) _location = names.first;
                  return _dd(_location, names, (v) => setState(() => _location = v!));
                },
              ),
            ]),
          ),
          const SizedBox(height: 10),
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Freight'),
              _tf(_freightCtrl, '0.00',
                  kb: const TextInputType.numberWithOptions(decimal: true),
                  onChange: () => setState(() {})),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Other'),
              _tf(_otherCtrl, '0.00',
                  kb: const TextInputType.numberWithOptions(decimal: true),
                  onChange: () => setState(() {})),
            ]),
          ),
          const SizedBox(height: 10),
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Round'),
              _prefixField(prefixLabel: 'Round', controller: _roundCtrl,
                  hintText: '0.00', onChange: () => setState(() {})),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Total'),
              _prefixField(prefixLabel: 'Total', readOnly: true,
                  readOnlyValue: _finalReturnedTotal.toStringAsFixed(2),
                  valueColor: AppColors.primary),
            ]),
          ),
        ]),
      ),

      // ── Save buttons ────────────────────────────────────────────────────
      _row2(
        OutlinedButton(
          onPressed: _isSaving ? null : () => _saveReturn(printAfter: true),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryLight,
            side           : BorderSide(color: _isSaving ? AppColors.textLight : AppColors.primaryLight),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape  : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Save & Print',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : () => _saveReturn(),
          style: ElevatedButton.styleFrom(
            backgroundColor: _isSaving ? AppColors.textLight : AppColors.primaryLight,
            foregroundColor: Colors.white,
            padding        : const EdgeInsets.symmetric(vertical: 14),
            shape          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation      : 0,
          ),
          child: _isSaving
              ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
              : const Text('Save Return',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
      ),
      const SizedBox(height: 10),
    ]),
  );

  // ── VIEW LIST BODY ────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw   = MediaQuery.of(context).size.width;
    final sh   = MediaQuery.of(context).size.height;
    final list = _filtered;
    return Column(key: const ValueKey('viewList'), children: [
      Container(
        color  : Colors.white,
        padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
        child  : Row(children: [
          Expanded(
            child: Container(
              height    : sh * 0.045,
              decoration: BoxDecoration(
                color       : AppColors.bg,
                borderRadius: BorderRadius.circular(sw * 0.022),
                border      : Border.all(color: AppColors.border),
              ),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
                onChanged : (v) => setState(() => _query = v),
                style     : TextStyle(fontSize: sw * 0.033, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText  : 'Search vendor, invoice no, phone...',
                  hintStyle : TextStyle(color: AppColors.textLight, fontSize: sw * 0.030),
                  prefixIcon: Icon(Icons.search_rounded,
                      size: sw * 0.042, color: AppColors.textLight),
                  suffixIcon: _query.isNotEmpty
                      ? GestureDetector(
                    onTap: () => setState(() { _searchCtrl.clear(); _query = ''; }),
                    child: Icon(Icons.close_rounded,
                        size: sw * 0.038, color: AppColors.textLight),
                  ) : null,
                  border        : InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                ),
              ),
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
                      _fetchList();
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
                      _fetchList();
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
        color  : Colors.white,
        padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
        child  : Row(children: [
          Text('${list.length} record${list.length == 1 ? '' : 's'}',
              style: TextStyle(fontSize: sw * 0.030, color: AppColors.textLight)),
        ]),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.border),
      Expanded(
        child: _isLoadingList
            ? Center(child: SizedBox(
            width: sw * 0.08, height: sw * 0.08,
            child: const CircularProgressIndicator(strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryLight))))
            : list.isEmpty
            ? Center(child: Text('No records found',
            style: TextStyle(fontSize: sw * 0.034, color: AppColors.textLight)))
            : ListView.separated(
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.015, sw * 0.035, sh * 0.020),
          itemCount       : list.length,
          separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
          itemBuilder     : (_, i) => _PurchaseReturnCard(
            record       : list[i],
            onTap        : () => _openDetail(list[i]),
            onViewDetails: () => _openDetail(list[i]),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor         : AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Column(children: [
          _toggleTabBar(),
          if (_tab == 0) _prNumberRow(),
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
//  PURCHASE RETURN CARD
// =============================================================================
class _PurchaseReturnCard extends StatelessWidget {
  final PurchaseReturnRecord record;
  final VoidCallback         onTap;
  final VoidCallback         onViewDetails;

  const _PurchaseReturnCard({
    required this.record,
    required this.onTap,
    required this.onViewDetails,
  });

  Color get _barColor {
    switch (record.type) {
      case 'Retail B-C': return const Color(0xFF007BFF);
      case 'Export':     return const Color(0xFF17A2B8);
      default:           return const Color(0xFFDC3545);
    }
  }

  String _fmtAmt(double amt) {
    final parts   = amt.toStringAsFixed(0).split('.');
    final intPart = parts[0];
    String result = ''; int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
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
                                record.supplierName.isNotEmpty ? record.supplierName : '—',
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
                                  if (record.phone.isNotEmpty)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: sw * 0.012,
                                        vertical: sw * 0.007,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.cyan.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(sw * 0.012),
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
                              // Date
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
                        ),
                      ],
                    ),
                  ),
                ),
              // Right side — total + return type badge + view details chevron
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
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.012,
                        vertical: sw * 0.007,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(sw * 0.012),
                        border: Border.all(color: accent.withOpacity(0.25)),
                      ),
                      child: Text(
                        record.type,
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
//  PURCHASE RETURN DETAIL SHEET
// =============================================================================
class _PurchaseReturnDetailSheet extends StatefulWidget {
  final PurchaseReturnRecord record;
  final VoidCallback onUpdate;
  const _PurchaseReturnDetailSheet({
    required this.record,
    required this.onUpdate,
  });

  @override
  State<_PurchaseReturnDetailSheet> createState() => _PurchaseReturnDetailSheetState();
}

class _PurchaseReturnDetailSheetState extends State<_PurchaseReturnDetailSheet> {
  void _recalculateRecordTotals() {
    double subTotal = 0;
    double discount = 0;
    double taxTotal = 0;
    double grandTotal = 0;

    for (var item in widget.record.items) {
      subTotal += item.price * item.qty;
      discount += item.discAmt * item.qty;
      taxTotal += item.taxAmt;
      grandTotal += item.total;
    }

    double freight = double.tryParse(widget.record.freight) ?? 0.0;
    double other = double.tryParse(widget.record.other) ?? 0.0;
    double round = double.tryParse(widget.record.round) ?? 0.0;

    widget.record.subTotal = subTotal;
    widget.record.discount = discount;
    widget.record.taxTotal = taxTotal;
    widget.record.total = grandTotal + freight + other + round;
  }

  void _showDeleteDialog(int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Item',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: const Text(
          'Are you sure you want to delete this item? Totals will be updated.',
          style: TextStyle(color: AppColors.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                widget.record.items.removeAt(itemIndex);
                _recalculateRecordTotals();
              });
              widget.onUpdate();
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

  void _showEditDialog(int itemIndex, PurchaseReturnSubItem item) {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(2));
    final discCtrl = TextEditingController(text: item.discAmt.toStringAsFixed(2));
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
                  item.productName,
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
                'Discount (Rs. per Unit)',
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

              setState(() {
                item.price = price;
                item.disc = disc;
                item.discAmt = disc;
                item.taxPer = taxPer;

                double qty = item.qty;
                double subtotal = price * qty;
                double itemDiscAmt = disc * qty;
                bool isIncludeTax = widget.record.taxMode.toLowerCase().contains('include') || widget.record.taxMode == '1';

                double taxAmt = 0;
                double total = 0;
                if (isIncludeTax) {
                  taxAmt = (subtotal - itemDiscAmt) * taxPer / (100 + taxPer);
                  total = subtotal - itemDiscAmt;
                } else {
                  taxAmt = (subtotal - itemDiscAmt) * taxPer / 100;
                  total = (subtotal - itemDiscAmt) * (1 + taxPer / 100);
                }

                item.taxAmt = taxAmt;
                item.total = total;

                final tType = widget.record.taxType.toUpperCase();
                bool isCgstSgst = tType.contains('CGST') || tType.contains('SGST') || widget.record.taxType == '1';
                if (isCgstSgst) {
                  item.cgst = taxAmt / 2;
                  item.sgst = taxAmt / 2;
                  item.igst = 0;
                } else {
                  item.cgst = 0;
                  item.sgst = 0;
                  item.igst = taxAmt;
                }

                _recalculateRecordTotals();
              });

              widget.onUpdate();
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

  Widget _savedItemCard(int index, PurchaseReturnSubItem item) {
    double cg = item.cgst;
    double sg = item.sgst;
    double ig = item.igst;
    if (cg == 0 && sg == 0 && ig == 0 && item.taxAmt > 0) {
      final tType = widget.record.taxType.toUpperCase();
      if (tType.contains('CGST') || tType.contains('SGST') || tType == '1') {
        cg = item.taxAmt / 2;
        sg = item.taxAmt / 2;
      } else if (tType.contains('IGST') || tType == '2') {
        ig = item.taxAmt;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color       : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border      : Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width  : double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color       : AppColors.red.withOpacity(0.05),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border      : const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5)),
              child: Text('${index + 1}', style: const TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.red)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(item.productName,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700,
                    color: AppColors.textDark),
                maxLines: 2, overflow: TextOverflow.ellipsis)),
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
              onPressed: () => _showEditDialog(index, item),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
              onPressed: () => _showDeleteDialog(index),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            Text('Rs. ${item.total.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
          ]),
        ),
        IntrinsicHeight(child: Row(children: [
          Expanded(child: _detailCell('Price', 'Rs. ${item.price.toStringAsFixed(2)}')),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
          Expanded(child: _detailCell('Return Qty', item.qty.toStringAsFixed(0))),
        ])),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        IntrinsicHeight(child: Row(children: [
          Expanded(child: _detailCell('Discount',
              item.discAmt > 0 ? '- Rs. ${item.discAmt.toStringAsFixed(2)}' : '–',
              valueColor: item.discAmt > 0 ? Colors.redAccent : null)),
          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
          Expanded(child: _detailCell('Tax', '${item.taxPer.toStringAsFixed(0)}%')),
        ])),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        if (cg > 0 || sg > 0 || ig > 0) ...[
          IntrinsicHeight(child: Row(children: [
            if (cg > 0) Expanded(child: _detailCell('CGST', 'Rs. ${cg.toStringAsFixed(2)}')),
            if (cg > 0 && sg > 0)
              const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            if (sg > 0) Expanded(child: _detailCell('SGST', 'Rs. ${sg.toStringAsFixed(2)}')),
            if (ig > 0) Expanded(child: _detailCell('IGST', 'Rs. ${ig.toStringAsFixed(2)}')),
          ])),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tax Amount',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('Rs. ${item.taxAmt.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: AppColors.textMid)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Item Total',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
              const SizedBox(height: 2),
              Text('Rs. ${item.total.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _detailCell(String label, String value,
      {Color? valueColor, bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ?? AppColors.textDark)),
        ]),
      );

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
    child  : Text(t, style: const TextStyle(
        fontSize: 10.5, fontWeight: FontWeight.w700,
        color: AppColors.textMid, letterSpacing: 0.8)),
  );

  Widget _infoRow(String label, String value,
      {bool accent = false, bool danger = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 130, child: Text(label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMid))),
          Expanded(child: Text(value,
              textAlign: TextAlign.end,
              style    : TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w600,
                  color: danger ? AppColors.red : accent ? AppColors.primaryLight : AppColors.textDark))),
        ]),
      );

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border)),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child  : Column(children: [
      for (int i = 0; i < rows.length; i++) ...[
        if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.border),
        rows[i],
      ],
    ]),
  );

  Widget _actionButton({
    required BuildContext context,
    required IconData     icon,
    required String       label,
    required Color        color,
    required Color        bgColor,
    required VoidCallback onTap,
  }) {
    final sw = MediaQuery.of(context).size.width;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding  : EdgeInsets.symmetric(vertical: sw * 0.030),
          decoration: BoxDecoration(
            color       : bgColor,
            borderRadius: BorderRadius.circular(10),
            border      : Border.all(color: color.withOpacity(0.30)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: sw * 0.042, color: color),
            SizedBox(width: sw * 0.018),
            Text(label, style: TextStyle(
                fontSize: sw * 0.031, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
      ),
    );
  }

  Color get _refBgColor {
    switch (widget.record.type) {
      case 'Retail B-C': return const Color(0xFF007BFF).withOpacity(0.28);
      case 'Export':     return const Color(0xFF17A2B8).withOpacity(0.28);
      default:           return AppColors.red.withOpacity(0.28);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize    : 0.95,
      minChildSize    : 0.45,
      builder         : (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color       : AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color       : AppColors.primaryLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 36, height: 3,
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.20),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text('#${widget.record.id}',
                        style: const TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.record.supplierName,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15,
                                fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(widget.record.invoiceNo,
                            style: TextStyle(fontSize: 11.5,
                                color: Colors.white.withOpacity(0.75))),
                      ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('Rs. ${fmtAmt(widget.record.total)}',
                        style: const TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: _refBgColor, borderRadius: BorderRadius.circular(5)),
                      child: const Text('Purchase Return',
                          style: TextStyle(fontSize: 10.5,
                              fontWeight: FontWeight.w700, color: Colors.white)),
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
                padding   : const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children  : [
                  _sectionLabel('SUPPLIER DETAILS'),
                  _infoBox([
                    _infoRow('Supplier ID', '#${widget.record.id}', accent: true),
                    _infoRow('Supplier Name', widget.record.supplierName),
                    _infoRow('Phone', widget.record.phone, accent: true),
                    if (widget.record.gstin.isNotEmpty) _infoRow('GSTIN', widget.record.gstin, accent: true),
                    if (widget.record.address.isNotEmpty) _infoRow('Address', widget.record.address),
                  ]),
                  _sectionLabel('INVOICE INFO'),
                  _infoBox([
                    _infoRow('Return Type', widget.record.type),
                    _infoRow('Tax Type',    widget.record.taxType),
                    _infoRow('Tax Mode',    widget.record.taxMode),
                    _infoRow('Date',        widget.record.date),
                    if (widget.record.againstDate.isNotEmpty)
                      _infoRow('Against Date', widget.record.againstDate),
                    _infoRow('Ref Invoice', widget.record.invoiceNo, accent: true),
                  ]),
                  _sectionLabel('PAYMENT DETAILS'),
                  _infoBox([
                    _infoRow('Delivery Status',
                        widget.record.deliveryOn.isNotEmpty ? widget.record.deliveryOn : 'Items Delivery On'),
                    _infoRow('Stock Location',
                        widget.record.location.isNotEmpty ? widget.record.location : 'Main Location'),
                    _infoRow('Freight',
                        'Rs. ${fmtAmt(double.tryParse(widget.record.freight) ?? 0.0)}'),
                    _infoRow('Other Charges',
                        'Rs. ${fmtAmt(double.tryParse(widget.record.other) ?? 0.0)}'),
                    _infoRow('Round Off',
                        'Rs. ${fmtAmt(double.tryParse(widget.record.round) ?? 0.0)}'),
                  ]),
                  if (widget.record.items.isNotEmpty) ...[
                    _sectionLabel('RETURN ITEMS (${widget.record.items.length})'),
                    ...widget.record.items.asMap().entries
                        .map((e) => _savedItemCard(e.key, e.value)),
                  ],
                  _sectionLabel('TOTALS'),
                  _infoBox([
                    _infoRow('Sub Total', 'Rs. ${fmtAmt(widget.record.subTotal)}'),
                    _infoRow('Tax Total', 'Rs. ${fmtAmt(widget.record.taxTotal)}'),
                    if (widget.record.discount > 0)
                      _infoRow('Discount', '- Rs. ${fmtAmt(widget.record.discount)}', danger: true),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child  : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Grand Total',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                                color: AppColors.textMid)),
                        Text('Rs. ${fmtAmt(widget.record.total)}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800,
                                color: AppColors.primary)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 25),
                  Row(children: [
                    _actionButton(
                      context: context,
                      icon   : Icons.download_rounded,
                      label  : 'Download',
                      color  : AppColors.primaryLight,
                      bgColor: const Color(0xFFE3F2FD),
                      onTap  : () {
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
                      icon   : Icons.share_rounded,
                      label  : 'Share',
                      color  : Colors.white,
                      bgColor: AppColors.primaryLight,
                      onTap  : () {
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
                          'Purchase Return Invoice No: ${widget.record.invoiceNo}\nView details here: ${widget.record.printUrl}',
                          subject: 'Purchase Return Invoice ${widget.record.invoiceNo}',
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
  }
}
