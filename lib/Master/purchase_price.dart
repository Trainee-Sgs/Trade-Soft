import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ── AppColors ─────────────────────────────────────────────────────────────────
class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
  static const cyan = Color(0xFF17A2B8);
  static const yellow = Color(0xFFFFC107);
  static const blue = Color(0xFF007BFF);
}

// ── Purchase Price Record Model ───────────────────────────────────────────────
class PurchasePriceRecord {
  final int id;
  final String date;
  final String product;
  final String priceGroup;
  final String price;
  final String basePrice;

  const PurchasePriceRecord({
    required this.id,
    required this.date,
    required this.product,
    required this.priceGroup,
    required this.price,
    required this.basePrice,
  });
}

// ══════════════════════════════════════════════════════════════════════════════
//  COLLAPSIBLE SECTION
// ══════════════════════════════════════════════════════════════════════════════
class _CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final bool isExpanded;
  final VoidCallback onToggle;
  final double radius;
  final double secPad;
  final double secMb;
  final double fontCardTitle;
  final double gapSm;

  const _CollapsibleSection({
    required this.title,
    required this.child,
    required this.isExpanded,
    required this.onToggle,
    required this.radius,
    required this.secPad,
    required this.secMb,
    required this.fontCardTitle,
    required this.gapSm,
  });

  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heightFactor;
  late Animation<double> _iconTurn;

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
      margin: EdgeInsets.only(bottom: widget.secMb),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.radius),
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
                horizontal: widget.secPad,
                vertical: sh * 0.015,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.04),
                borderRadius: widget.isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(widget.radius))
                    : BorderRadius.circular(widget.radius),
                border: widget.isExpanded
                    ? const Border(bottom: BorderSide(color: AppColors.border))
                    : null,
              ),
              child: Row(
                children: [
                  SizedBox(width: widget.gapSm),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: widget.fontCardTitle,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  RotationTransition(
                    turns: _iconTurn,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.050,
                      color: AppColors.primaryLight,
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
                padding: EdgeInsets.all(widget.secPad),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Purchase Price Page ───────────────────────────────────────────────────────
class PurchasePricePage extends StatefulWidget {
  const PurchasePricePage({super.key});

  @override
  State<PurchasePricePage> createState() => _PurchasePricePageState();
}

class _PurchasePricePageState extends State<PurchasePricePage> {
  static const String _apiUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  int _tab = 0;
  DateTime _listFromDate = DateTime.now().subtract(const Duration(days: 5));
  DateTime _listToDate = DateTime.now();

  bool _isDateInRange(String? dateStr, DateTime fromDate, DateTime toDate) {
    if (dateStr == null || dateStr.isEmpty || dateStr == 'null') return true;
    try {
      final cleanDateStr = dateStr.trim().split(' ')[0];
      DateTime parsed;
      if (cleanDateStr.contains('-')) {
        final parts = cleanDateStr.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          } else {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          }
        } else {
          parsed = DateTime.parse(cleanDateStr);
        }
      } else if (cleanDateStr.contains('/')) {
        final parts = cleanDateStr.split('/');
        if (parts.length == 3) {
          if (parts[2].length == 4) {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          } else {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          }
        } else {
          parsed = DateTime.parse(cleanDateStr);
        }
      } else {
        parsed = DateTime.parse(cleanDateStr);
      }
      final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
      final end = DateTime(toDate.year, toDate.month, toDate.day);
      final target = DateTime(parsed.year, parsed.month, parsed.day);
      return !target.isBefore(start) && !target.isAfter(end);
    } catch (_) {
      return true;
    }
  }
  bool _isLoadingList = false;
  bool _isSaving = false;

  int _openSection = 0;
  void _toggleSection(int index) =>
      setState(() => _openSection = (_openSection == index) ? -1 : index);

  final _formKey = GlobalKey<FormState>();

  final _dateCtrl = TextEditingController(text: _todayString());
  final _productCtrl = TextEditingController();
  String? _priceGroup;
  final _priceCtrl = TextEditingController();
  final _basePriceCtrl = TextEditingController();

  int _entryNumber = 74;

  final _searchCtrl = TextEditingController();
  String _query = '';

  static String _todayString() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.year}';
  }

  final List<PurchasePriceRecord> _records = [];

  List<PurchasePriceRecord> get _filtered {
    final dateFiltered = _records.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    if (_query.trim().isEmpty) return dateFiltered;
    final q = _query.toLowerCase();
    return dateFiltered
        .where(
          (r) =>
              r.product.toLowerCase().contains(q) ||
              r.priceGroup.toLowerCase().contains(q) ||
              r.date.contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchPurchasePrices();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _productCtrl.dispose();
    _priceCtrl.dispose();
    _basePriceCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchPurchasePrices() async {
    setState(() => _isLoadingList = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '77',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_74',
        'select': '*',
      };

      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│     FETCH PURCHASE PRICES API REQUEST    │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│     FETCH PURCHASE PRICES API RESPONSE   │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└──────────────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<PurchasePriceRecord> fetched = [];

          for (final item in data) {
            final map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;
            final dateStr = _mapDateFromApi(map['date']?.toString() ?? '');

            final pname = (map['pname'] ?? map['name'])?.toString() ?? '';
            final pid = map['pid']?.toString() ?? '';
            final productName = pname.isNotEmpty
                ? pname
                : (pid.isNotEmpty ? 'Product ID: $pid' : '—');

            fetched.add(
              PurchasePriceRecord(
                id: id,
                date: dateStr,
                product: productName,
                priceGroup: _mapIdToGroup(map['prgroup']?.toString()),
                price: '\u20B9${map['price']?.toString() ?? '0'}',
                basePrice: '\u20B9${map['fprice']?.toString() ?? '0'}',
              ),
            );
          }

          setState(() {
            _records.clear();
            _records.addAll(fetched);
            if (_records.isNotEmpty) {
              _entryNumber =
                  _records.map((r) => r.id).reduce((a, b) => a > b ? a : b) + 1;
            } else {
              _entryNumber = 74;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH PURCHASE PRICES ERROR: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingList = false);
      }
    }
  }

  Future<void> _savePurchasePrice() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';
      final uid = session['uid']?.toString() ?? '4';

      final body = {
        'type': '76',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_74',
        'uid': uid,
        'date': _mapDateToApi(_dateCtrl.text),
        'pname': _productCtrl.text.trim(),
        'prgroup': _mapGroupToId(_priceGroup),
        'price': _priceCtrl.text.trim(),
        'fprice': _basePriceCtrl.text.trim(),
      };

      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│     SAVE PURCHASE PRICE API REQUEST      │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└──────────────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌──────────────────────────────────────────â”');
      debugPrint('│     SAVE PURCHASE PRICE API RESPONSE     │');
      debugPrint('├──────────────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└──────────────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          setState(() {
            _tab = 0;
          });
          _clearForm();
          _fetchPurchasePrices();

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text('Purchase price saved successfully'),
                ],
              ),
              backgroundColor: AppColors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resJson['message'] ?? 'Failed to save purchase price',
              ),
              backgroundColor: AppColors.red,
            ),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server error: ${response.statusCode}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('SAVE PURCHASE PRICE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _mapGroupToId(String? group) {
    switch (group) {
      case 'Retail':
        return '1';
      case 'Wholesale':
        return '2';
      case 'Dealer':
        return '3';
      case 'Special':
        return '4';
      case 'Online':
        return '5';
      default:
        return '1';
    }
  }

  String _mapIdToGroup(String? id) {
    switch (id) {
      case '1':
        return 'Retail';
      case '2':
        return 'Wholesale';
      case '3':
        return 'Dealer';
      case '4':
        return 'Special';
      case '5':
        return 'Online';
      default:
        return id ?? 'Retail';
    }
  }

  String _mapDateToApi(String dateStr) {
    try {
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        return '${parts[2]}-${parts[1]}-${parts[0]}';
      }
    } catch (_) {}
    return dateStr;
  }

  String _mapDateFromApi(String dateStr) {
    try {
      final cleanDateStr = dateStr.trim().split(' ')[0];
      final parts = cleanDateStr.split('-');
      if (parts.length == 3) {
        return '${parts[2]}-${parts[1]}-${parts[0]}';
      }
    } catch (_) {}
    return dateStr;
  }

  void _clearForm() {
    _productCtrl.clear();
    _priceCtrl.clear();
    _basePriceCtrl.clear();
    _dateCtrl.text = _todayString();
    setState(() {
      _priceGroup = null;
      _openSection = 0;
    });
  }

  void _openDetail(PurchasePriceRecord rec) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PurchasePriceDetailSheet(record: rec),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dateCtrl.text =
            '${picked.day.toString().padLeft(2, '0')}-'
            '${picked.month.toString().padLeft(2, '0')}-'
            '${picked.year}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final fontField = sw * 0.033;
    final fontFieldHint = sw * 0.033;
    final fontTabLbl = sw * 0.030;
    final fontTabIcon = sw * 0.038;
    final fontCardTitle = sw * 0.033;
    final fontDDArrow = sw * 0.040;
    final fontCompact = sw * 0.030;
    final fontCompactH = sw * 0.030;
    final fontPoLbl = sw * 0.031;
    final fontPoVal = sw * 0.033;
    final fontPoIcon = sw * 0.035;

    final padH = sw * 0.035;
    final padV = sh * 0.013;
    final gapSm = sw * 0.015;
    final radius = sw * 0.020;
    final radiusSm = sw * 0.012;
    final fieldPadH = sw * 0.030;
    final fieldPadV = sh * 0.013;
    final secPad = sw * 0.035;
    final secMb = sh * 0.012;

    InputDecoration dec(
      String hint, {
      bool disabled = false,
    }) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: disabled ? AppColors.border.withOpacity(0.3) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(
          color: AppColors.primaryLight,
          width: sw * 0.004,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
      errorStyle: TextStyle(fontSize: sw * 0.026, color: AppColors.red),
    );

    Widget tf(
      TextEditingController c,
      String hint, {
      TextInputType kb = TextInputType.text,
      bool readOnly = false,
      VoidCallback? onTap,
      String? Function(String?)? validator,
    }) => TextFormField(
      controller: c,
      keyboardType: kb,
      readOnly: readOnly,
      onTap: onTap,
      validator: validator,
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: dec(hint),
    );

    Widget ddOpt(
      String? val,
      List<String> opts,
      String hint,
      ValueChanged<String?> fn, {
      String? Function(String?)? validator,
    }) => DropdownButtonFormField<String>(
      initialValue: val,
      onChanged: fn,
      isExpanded: true,
      validator: validator,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: fontDDArrow,
        color: AppColors.textMid,
      ),
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: dec(hint),
      hint: Text(
        hint,
        style: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      ),
      items: opts
          .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
          .toList(),
    );

    Widget lbl(String t) => Padding(
      padding: EdgeInsets.only(bottom: sh * 0.006),
      child: Text(
        t,
        style: TextStyle(
          fontSize: sw * 0.028,
          fontWeight: FontWeight.w500,
          color: AppColors.textMid,
        ),
      ),
    );

    Widget fieldGap() => SizedBox(height: sh * 0.012);

    Widget accentLine() => Container(
      height: sh * 0.004,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, AppColors.cyan],
        ),
      ),
    );

    Widget section({
      required String title,
      required Widget child,
      required int index,
    }) => _CollapsibleSection(
      title: title,
      isExpanded: _openSection == index,
      onToggle: () => _toggleSection(index),
      radius: radius,
      secPad: secPad,
      secMb: secMb,
      fontCardTitle: fontCardTitle,
      gapSm: gapSm,
      child: child,
    );

    Widget toggleTabBar() => Padding(
      padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, sh * 0.006),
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
                    topLeft: Radius.circular(radius),
                    bottomLeft: Radius.circular(radius),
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
                      size: fontTabIcon,
                      color: _tab == 0 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      'VIEW LIST',
                      style: TextStyle(
                        fontSize: fontTabLbl,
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
                    topRight: Radius.circular(radius),
                    bottomRight: Radius.circular(radius),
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
                      Icons.add_rounded,
                      size: fontTabIcon,
                      color: _tab == 1 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      'ADD NEW',
                      style: TextStyle(
                        fontSize: fontTabLbl,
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

    Widget ppBadge() => Padding(
      padding: EdgeInsets.only(bottom: padV),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.030,
              vertical: sh * 0.008,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: AppColors.primary.withOpacity(0.15)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.price_change_outlined,
                  size: fontPoIcon,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: gapSm),
                Text(
                  'Purchase Price No: ',
                  style: TextStyle(
                    fontSize: fontPoLbl,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'PP-$_entryNumber',
                  style: TextStyle(
                    fontSize: fontPoVal,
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

    Widget addNewBody() => Form(
      key: _formKey,
      child: SingleChildScrollView(
        key: const ValueKey('addNew'),
        child: Padding(
          padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, padH),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ppBadge(),

              section(
                index: 0,
                title: 'Product Info',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    lbl('Date'),
                    tf(
                      _dateCtrl,
                      'DD-MM-YYYY',
                      readOnly: true,
                      onTap: _pickDate,
                    ),
                    fieldGap(),
                    lbl('Product'),
                    _InlineProductSearch(
                      controller: _productCtrl,
                      onSelected: (name, id) {
                        setState(() => _productCtrl.text = name);
                      },
                    ),
                    fieldGap(),
                    lbl('Price Group'),
                    ddOpt(
                      _priceGroup,
                      ['Retail', 'Wholesale', 'Dealer', 'Special', 'Online'],
                      'Select Option',
                      (v) => setState(() => _priceGroup = v),
                      validator: (v) => v == null ? 'Select price group' : null,
                    ),
                  ],
                ),
              ),

              section(
                index: 1,
                title: 'Pricing Details',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    lbl('Price'),
                    tf(
                      _priceCtrl,
                      'Price',
                      kb: TextInputType.number,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter price'
                          : null,
                    ),
                    fieldGap(),
                    lbl('Base Price'),
                    tf(
                      _basePriceCtrl,
                      'Base Price',
                      kb: TextInputType.number,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter base price'
                          : null,
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.008),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _savePurchasePrice,
                  icon: _isSaving
                      ? SizedBox(
                          width: sw * 0.045,
                          height: sw * 0.045,
                          child: const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          Icons.save_outlined,
                          size: sw * 0.045,
                          color: Colors.white,
                        ),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: Colors.white,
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
    );

    Widget viewListBody() {
      final list = _filtered;

      return Column(
        key: const ValueKey('viewList'),
        children: [
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, sh * 0.008),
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
                        fontSize: fontField,
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search product, price group...',
                        hintStyle: TextStyle(
                          color: AppColors.textLight,
                          fontSize: fontCompactH,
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
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.002, sw * 0.035, sh * 0.012),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _listFromDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listFromDate = picked);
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
                      lastDate: DateTime(2035),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listToDate = picked);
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
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.008),
            child: Row(
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: fontCompact,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(
            child: _isLoadingList
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryLight,
                    ),
                  )
                : list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_rounded,
                          size: sw * 0.120,
                          color: AppColors.textLight,
                        ),
                        SizedBox(height: sh * 0.015),
                        Text(
                          'No records found',
                          style: TextStyle(
                            fontSize: fontField,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      padH,
                      sh * 0.012,
                      padH,
                      sh * 0.030,
                    ),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
                    itemBuilder: (_, i) => _PurchasePriceCard(
                      record: list[i],
                      onTap: () => _openDetail(list[i]),
                    ),
                  ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            accentLine(),
            toggleTabBar(),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _tab == 0 ? viewListBody() : addNewBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PURCHASE PRICE CARD  (unchanged)
// ══════════════════════════════════════════════════════════════════════════════
class _PurchasePriceCard extends StatelessWidget {
  final PurchasePriceRecord record;
  final VoidCallback onTap;

  const _PurchasePriceCard({required this.record, required this.onTap});

  Color get _groupAccentColor {
    switch (record.priceGroup) {
      case 'Wholesale':
        return AppColors.blue;
      case 'Dealer':
        return AppColors.cyan;
      case 'Special':
        return AppColors.yellow;
      case 'Online':
        return AppColors.red;
      default:
        return AppColors.green;
    }
  }

  IconData get _groupIcon {
    switch (record.priceGroup) {
      case 'Wholesale':
        return Icons.storefront_rounded;
      case 'Dealer':
        return Icons.handshake_outlined;
      case 'Special':
        return Icons.star_outline_rounded;
      case 'Online':
        return Icons.language_rounded;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final fontName = sw * 0.034;
    final fontId = sw * 0.028;
    final fontGroup = sw * 0.024;
    final fontHint = sw * 0.026;
    final padH = sw * 0.040;
    final padV = sh * 0.016;
    final radius = sw * 0.030;
    final radiusSm = sw * 0.012;
    final gapSm = sw * 0.012;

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
                Container(
                  width: sw * 0.012,
                  color: _groupAccentColor,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                record.product,
                                style: TextStyle(
                                  fontSize: fontName,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: sh * 0.005),
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: gapSm,
                                      vertical: sw * 0.007,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.07),
                                      borderRadius: BorderRadius.circular(radiusSm),
                                      border: Border.all(
                                        color: AppColors.primary.withOpacity(0.18),
                                      ),
                                    ),
                                    child: Text(
                                      'PP-${record.id.toString().padLeft(3, '0')}',
                                      style: TextStyle(
                                        fontSize: fontId,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryLight,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: gapSm),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: gapSm,
                                      vertical: sw * 0.007,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.green.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(radiusSm),
                                    ),
                                    child: Text(
                                      record.price,
                                      style: TextStyle(
                                        fontSize: sw * 0.027,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.green,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: gapSm * 0.8,
                                vertical: sw * 0.005,
                              ),
                              decoration: BoxDecoration(
                                color: _groupAccentColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _groupIcon,
                                    size: sw * 0.030,
                                    color: _groupAccentColor,
                                  ),
                                  SizedBox(width: sw * 0.008),
                                  Text(
                                    record.priceGroup,
                                    style: TextStyle(
                                      fontSize: fontGroup,
                                      fontWeight: FontWeight.w700,
                                      color: _groupAccentColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: sh * 0.005),
                            Text(
                              record.date,
                              style: TextStyle(
                                fontSize: fontHint,
                                color: AppColors.textLight,
                              ),
                            ),
                            SizedBox(height: sh * 0.002),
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

// ══════════════════════════════════════════════════════════════════════════════
//  PURCHASE PRICE DETAIL SHEET  (all fields visible)
// ══════════════════════════════════════════════════════════════════════════════
class _PurchasePriceDetailSheet extends StatelessWidget {
  final PurchasePriceRecord record;
  const _PurchasePriceDetailSheet({required this.record});

  Color get _groupColor {
    switch (record.priceGroup) {
      case 'Wholesale':
        return AppColors.blue;
      case 'Dealer':
        return AppColors.cyan;
      case 'Special':
        return AppColors.yellow;
      case 'Online':
        return AppColors.red;
      default:
        return AppColors.green;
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
    Color? customColor,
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
            value.isEmpty ? '—' : value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: value.isEmpty
                  ? AppColors.textLight
                  : (customColor ??
                        (accent ? AppColors.primaryLight : AppColors.textDark)),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);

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
          if (i > 0) _divider(),
          rows[i],
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.40,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Blue header ────────────────────────────────────────────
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
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'PP-${record.id.toString().padLeft(3, '0')}',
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
                                record.product,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.date,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _groupColor.withOpacity(0.30),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            record.priceGroup,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppColors.border),

            // ── Scrollable content ─────────────────────────────────────
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                children: [
                  // PRODUCT INFO (all form fields from Product Info section)
                  _sectionLabel('PRODUCT INFO'),
                  _infoBox([
                    _infoRow('Product', record.product),
                    _infoRow(
                      'Price Group',
                      record.priceGroup,
                      customColor: _groupColor,
                    ),
                    _infoRow('Date', record.date),
                  ]),

                  // PRICING DETAILS (all form fields from Pricing Details section)
                  _sectionLabel('PRICING DETAILS'),
                  _infoBox([
                    _infoRow(
                      'Price',
                      record.price,
                      customColor: AppColors.green,
                    ),
                    _infoRow('Base Price', record.basePrice, accent: true),
                  ]),

                  const SizedBox(height: 8),
                ],
              ),
            ),

            // ── Bottom action bar ──────────────────────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                2,
                16,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              // child: Row(
              //   children: [
              //     Expanded(
              //       child: OutlinedButton.icon(
              //         onPressed: () => Navigator.pop(context),
              //         icon: const Icon(Icons.download_outlined, size: 18),
              //         label: const Text('Download'),
              //         style: OutlinedButton.styleFrom(
              //           foregroundColor: AppColors.primaryLight,
              //           side: const BorderSide(
              //             color: AppColors.primaryLight,
              //             width: 1.5,
              //           ),
              //           padding: const EdgeInsets.symmetric(vertical: 13),
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(10),
              //           ),
              //           textStyle: const TextStyle(
              //             fontSize: 14,
              //             fontWeight: FontWeight.w600,
              //           ),
              //         ),
              //       ),
              //     ),
              //     const SizedBox(width: 12),
              //     Expanded(
              //       child: ElevatedButton.icon(
              //         onPressed: () => Navigator.pop(context),
              //         icon: const Icon(Icons.share_outlined, size: 18),
              //         label: const Text('Share'),
              //         style: ElevatedButton.styleFrom(
              //           backgroundColor: AppColors.primaryLight,
              //           foregroundColor: Colors.white,
              //           padding: const EdgeInsets.symmetric(vertical: 13),
              //           elevation: 0,
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(10),
              //           ),
              //           textStyle: const TextStyle(
              //             fontSize: 14,
              //             fontWeight: FontWeight.w600,
              //           ),
              //         ),
              //       ),
              //     ),
              //   ],
              // ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Inline Product Search Widget ──────────────────────────────────────────────
class _InlineProductSearch extends StatefulWidget {
  final TextEditingController controller;
  final void Function(String name, String id) onSelected;

  const _InlineProductSearch({
    required this.controller,
    required this.onSelected,
  });

  @override
  State<_InlineProductSearch> createState() => _InlineProductSearchState();
}

class _InlineProductSearchState extends State<_InlineProductSearch> {
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  bool _showDropdown = false;
  bool _isLoading = false;
  bool _hasError = false;
  String? _errorMsg;
  List<Map<String, String>> _results = [];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _search(widget.controller.text);
        setState(() => _showDropdown = true);
      } else {
        setState(() => _showDropdown = false);
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      if (mounted) {
        setState(() {
          _results = [];
          _isLoading = false;
          _hasError = false;
        });
      }
      return;
    }
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'type': '57',
              'cid': cid.toString(),
              'lt': lt.toString(),
              'ln': ln.toString(),
              'device_id': deviceId,
              'search': q,
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final resJson = jsonDecode(response.body) as Map<String, dynamic>;
        if (resJson['error'] == false) {
          final data = resJson['data'] as List<dynamic>;
          final temp = <Map<String, String>>[];
          for (final item in data) {
            final m = item as Map<String, dynamic>;
            final id = m['id']?.toString() ?? '';
            final name = m['name']?.toString() ?? '';
            if (id.isNotEmpty && name.isNotEmpty) {
              temp.add({'id': id, 'name': name});
            }
          }
          if (mounted) {
            setState(() {
              _results = temp;
              _isLoading = false;
            });
          }
          return;
        }
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMsg = 'Failed to load products';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMsg = 'Network error. Tap to retry';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: _showDropdown
                ? const BorderRadius.vertical(top: Radius.circular(8))
                : BorderRadius.circular(8),
            border: Border.all(
              color: _showDropdown ? AppColors.primaryLight : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 10),
                child: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: AppColors.textMid,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textDark,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search Productâ€¦',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: AppColors.textLight,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                  ),
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      () => _search(v),
                    );
                    setState(() => _showDropdown = true);
                  },
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (widget.controller.text.isNotEmpty) {
                    widget.controller.clear();
                    setState(() {
                      _results = [];
                      _showDropdown = false;
                    });
                    _focusNode.unfocus();
                  } else {
                    _search(widget.controller.text);
                    setState(() => _showDropdown = !_showDropdown);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: widget.controller.text.isNotEmpty
                      ? const Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: AppColors.textLight,
                        )
                      : AnimatedRotation(
                          turns: _showDropdown ? 0.5 : 0,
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
        if (_showDropdown)
          Container(
            constraints: const BoxConstraints(maxHeight: 210),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0F3),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(8),
              ),
              border: Border.all(color: AppColors.primaryLight, width: 1.5),
            ),
            child: _isLoading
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
                : _hasError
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
                          _errorMsg ?? 'Failed to load products',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMid,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _search(widget.controller.text),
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
                : _results.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        'No products found',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMid,
                        ),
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
                      itemCount: _results.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.border),
                      itemBuilder: (_, idx) {
                        final p = _results[idx];
                        final name = p['name'] ?? '';
                        final id = p['id'] ?? '';
                        final isSel = widget.controller.text == name;
                        return InkWell(
                          onTap: () {
                            widget.onSelected(name, id);
                            _focusNode.unfocus();
                            setState(() => _showDropdown = false);
                          },
                          child: Container(
                            color: isSel
                                ? AppColors.primaryLight.withAlpha(38)
                                : const Color(0xFFEEF0F3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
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
                  ),
          ),
      ],
    );
  }
}

