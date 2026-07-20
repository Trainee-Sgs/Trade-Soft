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
  static const cyan = Color(0xFF17A2B8);
  static const green = Color(0xFF28A745);
  static const blue = Color(0xFF007BFF);
  static const yellow = Color(0xFFFFC107);
  static const red = Color(0xFFDC3545);
}

// ── Batch Record Model ────────────────────────────────────────────────────────
class BatchRecord {
  final int id;
  final String name;
  final String batchNo;
  final String expiryDate;
  final String status;

  const BatchRecord({
    required this.id,
    required this.name,
    required this.batchNo,
    required this.expiryDate,
    required this.status,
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

// ── Batch Page ────────────────────────────────────────────────────────────────
class BatchandlotPage extends StatefulWidget {
  const BatchandlotPage({super.key});
  @override
  State<BatchandlotPage> createState() => _BatchandlotPageState();
}

class _BatchandlotPageState extends State<BatchandlotPage> {
  int _tab = 0;
  bool _isLoadingList = false;
  bool _isSaving = false;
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

  final Map<String, String> _productIdToName = {};
  final Map<String, String> _productNameToId = {};
  final List<String> _productNames = [];

  @override
  void initState() {
    super.initState();
    _initScreenData();
  }

  Future<void> _initScreenData() async {
    _fetchBatches();
  }

  int _openSection = 0;
  void _toggleSection(int index) =>
      setState(() => _openSection = (_openSection == index) ? -1 : index);

  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _batchNoCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController(text: _todayString());
  String? _status = 'ACTIVE';

  int _batchNumber = 55;

  final _searchCtrl = TextEditingController();
  String _query = '';

  static String _todayString() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.year}';
  }

  final List<BatchRecord> _batches = [];

  Future<void> _fetchBatches() async {
    setState(() => _isLoadingList = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '101',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     FETCH BATCHES API REQUEST   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : https://tradesoft.co.in/api/mobile/index.php');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     FETCH BATCHES API RESPONSE  │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Count of chars : ${response.body.length}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<BatchRecord> fetchedList = [];

          for (final item in data) {
            final Map<String, dynamic> map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;

            String statusFmt = map['status_name']?.toString() ?? 'ACTIVE';

            final isDel = map['is_d']?.toString();
            final del = map['del']?.toString();
            if (isDel == '1' || del == '1') continue;

            String prodName = map['product_descr']?.toString() ?? '';
            if (prodName.isEmpty) {
              final possibleName = map['name']?.toString() ?? '';
              if (int.tryParse(possibleName) == null && possibleName.isNotEmpty) {
                prodName = possibleName;
              } else {
                prodName = _mapIdToName(possibleName);
              }
            }

            fetchedList.add(
              BatchRecord(
                id: id,
                name: prodName,
                batchNo: map['batch_no']?.toString() ?? '',
                expiryDate: _mapDateFromApi(map['edate']?.toString() ?? ''),
                status: statusFmt,
              ),
            );
          }

          setState(() {
            _batches.clear();
            _batches.addAll(fetchedList);
            if (_batches.isNotEmpty) {
              _batchNumber =
                  _batches.map((b) => b.id).reduce((a, b) => a > b ? a : b) + 1;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH BATCHES ERROR: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingList = false);
      }
    }
  }

  Future<void> _saveBatch() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      // Map Name to ID
      final nameId = _mapNameToId(_nameCtrl.text.trim());

      // Map Status to ID
      String statusId = '1';
      if (_status == 'ACTIVE') {
        statusId = '1';
      } else if (_status == 'INACTIVE')
        statusId = '2';
      else if (_status == 'EXPIRED')
        statusId = '3';

      final body = {
        'type': '76',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_55',
        'name': nameId,
        'batch_no': _batchNoCtrl.text.trim(),
        'edate': _mapDateToApi(_expiryCtrl.text),
        'status': statusId,
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     INSERT BATCH API REQUEST    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : https://tradesoft.co.in/api/mobile/index.php');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     INSERT BATCH API RESPONSE   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          setState(() {
            _tab = 0; // Go to VIEW LIST tab
          });

          _clearForm();
          _fetchBatches();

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
                  Text('Batch saved successfully'),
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resJson['message'] ?? 'Failed to save batch'),
              backgroundColor: AppColors.red,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server Error: ${response.statusCode}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('SAVE BATCH ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _mapNameToId(String? name) {
    if (_productNameToId.containsKey(name)) {
      return _productNameToId[name]!;
    }
    switch (name) {
      case 'Paracetamol 500mg':
        return '1';
      case 'Amoxicillin 250mg':
        return '2';
      case 'Vitamin C 1000mg':
        return '3';
      case 'Ibuprofen 400mg':
        return '4';
      case 'Cetirizine 10mg':
        return '5';
      default:
        return '1';
    }
  }

  String _mapIdToName(String? id) {
    if (_productIdToName.containsKey(id)) {
      return _productIdToName[id]!;
    }
    switch (id) {
      case '1':
        return 'Paracetamol 500mg';
      case '2':
        return 'Amoxicillin 250mg';
      case '3':
        return 'Vitamin C 1000mg';
      case '4':
        return 'Ibuprofen 400mg';
      case '5':
        return 'Cetirizine 10mg';
      default:
        return id ?? '';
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

  List<BatchRecord> get _filtered {
    final dateFiltered = _batches.where((b) => _isDateInRange(b.expiryDate, _listFromDate, _listToDate)).toList();
    if (_query.trim().isEmpty) return dateFiltered;
    final q = _query.toLowerCase();
    return dateFiltered
        .where(
          (b) =>
              b.name.toLowerCase().contains(q) ||
              b.batchNo.toLowerCase().contains(q) ||
              b.status.toLowerCase().contains(q) ||
              b.expiryDate.contains(q),
        )
        .toList();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _batchNoCtrl.dispose();
    _expiryCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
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
      setState(() {
        _expiryCtrl.text =
            '${picked.day.toString().padLeft(2, '0')}-'
            '${picked.month.toString().padLeft(2, '0')}-'
            '${picked.year}';
      });
    }
  }

  void _clearForm() {
    _batchNoCtrl.clear();
    _expiryCtrl.text = _todayString();
    _nameCtrl.clear();
    setState(() {
      _status = 'ACTIVE';
      _openSection = 0;
    });
  }

  void _openDetail(BatchRecord rec) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BatchDetailSheet(record: rec),
    );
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
      bool disabled = false,
      VoidCallback? onTap,
      String? Function(String?)? validator,
    }) => TextFormField(
      controller: c,
      keyboardType: kb,
      readOnly: readOnly || disabled,
      onTap: onTap,
      validator: validator,
      style: TextStyle(
        fontSize: fontField,
        color: disabled ? AppColors.textLight : AppColors.textDark,
      ),
      decoration: dec(hint, disabled: disabled),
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

    Widget batchBadge() => Padding(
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
                  Icons.inventory_2_outlined,
                  size: fontPoIcon,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: gapSm),
                Text(
                  'Batch No: ',
                  style: TextStyle(
                    fontSize: fontPoLbl,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'BATCH-$_batchNumber',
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
              batchBadge(),

              section(
                index: 0,
                title: 'Batch Information',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    lbl('Name'),
                    _InlineProductSearch(
                      controller: _nameCtrl,
                      onSelected: (name, id) {
                        setState(() {
                          _nameCtrl.text = name;
                          if (id.isNotEmpty) {
                            _productIdToName[id] = name;
                            _productNameToId[name] = id;
                            if (!_productNames.contains(name)) {
                              _productNames.add(name);
                            }
                          }
                        });
                      },
                    ),
                    fieldGap(),
                    lbl('Batch No'),
                    tf(
                      _batchNoCtrl,
                      'Batch No',
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter batch number'
                          : null,
                    ),
                    fieldGap(),
                    lbl('Expiry Date'),
                    tf(
                      _expiryCtrl,
                      'DD-MM-YYYY',
                      readOnly: true,
                      onTap: _pickDate,
                    ),
                    fieldGap(),
                    lbl('Status'),
                    ddOpt(
                      _status,
                      ['ACTIVE', 'INACTIVE'],
                      'Select Option',
                      (v) => setState(() => _status = v),
                      validator: (v) => v == null ? 'Select status' : null,
                    ),
                  ],
                ),
              ),

              SizedBox(height: sh * 0.008),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveBatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isSaving)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      else
                        Icon(
                          Icons.save_outlined,
                          size: sw * 0.045,
                          color: Colors.white,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _isSaving ? 'Saving...' : 'Save',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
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
                        hintText: 'Search name, batch no, status...',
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
                    child: Text(
                      'No batch records found',
                      style: TextStyle(
                        fontSize: fontField,
                        color: AppColors.textLight,
                      ),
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
                    itemBuilder: (_, i) => _BatchCard(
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
//  BATCH CARD  (unchanged)
// ══════════════════════════════════════════════════════════════════════════════
class _BatchCard extends StatelessWidget {
  final BatchRecord record;
  final VoidCallback onTap;
  const _BatchCard({required this.record, required this.onTap});

  Color get _statusColor {
    switch (record.status) {
      case 'INACTIVE':
        return AppColors.yellow;
      case 'EXPIRED':
        return AppColors.red;
      default:
        return AppColors.green;
    }
  }

  IconData get _statusIcon {
    switch (record.status) {
      case 'INACTIVE':
        return Icons.pause_circle_outline_rounded;
      case 'EXPIRED':
        return Icons.cancel_outlined;
      default:
        return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final fontName = sw * 0.034;
    final fontId = sw * 0.028;
    final fontBatch = sw * 0.027;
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
                  color: _statusColor,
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
                                record.name,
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
                                      'BATCH-${record.id.toString().padLeft(3, '0')}',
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
                                      color: AppColors.cyan.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(radiusSm),
                                    ),
                                    child: Text(
                                      record.batchNo,
                                      style: TextStyle(
                                        fontSize: fontBatch,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.cyan,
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
                                color: _statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _statusIcon,
                                    size: sw * 0.030,
                                    color: _statusColor,
                                  ),
                                  SizedBox(width: sw * 0.008),
                                  Text(
                                    record.status,
                                    style: TextStyle(
                                      fontSize: sw * 0.024,
                                      fontWeight: FontWeight.w700,
                                      color: _statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: sh * 0.005),
                            Text(
                              'Exp: ${record.expiryDate}',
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
//  BATCH DETAIL SHEET  (all fields visible)
// ══════════════════════════════════════════════════════════════════════════════
class _BatchDetailSheet extends StatelessWidget {
  final BatchRecord record;
  const _BatchDetailSheet({required this.record});

  Color get _statusColor {
    switch (record.status) {
      case 'INACTIVE':
        return AppColors.yellow;
      case 'EXPIRED':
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
                            'BATCH-${record.id.toString().padLeft(3, '0')}',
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
                                record.batchNo,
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
                            color: _statusColor.withOpacity(0.30),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            record.status,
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
                  // BATCH INFORMATION (all form fields)
                  _sectionLabel('BATCH INFORMATION'),
                  _infoBox([
                    _infoRow('Name', record.name),
                    _infoRow('Batch No', record.batchNo, accent: true),
                    _infoRow(
                      'Expiry Date',
                      record.expiryDate,
                      customColor: record.status == 'EXPIRED'
                          ? AppColors.red
                          : AppColors.textDark,
                    ),
                    _infoRow(
                      'Status',
                      record.status,
                      customColor: _statusColor,
                    ),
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
        // ── Search Input ─────────────────────────────────────────────────────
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
        // ── Dropdown ─────────────────────────────────────────────────────────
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
                        final isSelected = widget.controller.text == name;
                        return InkWell(
                          onTap: () {
                            widget.onSelected(name, id);
                            _focusNode.unfocus();
                            setState(() => _showDropdown = false);
                          },
                          child: Container(
                            color: isSelected
                                ? AppColors.primaryLight.withAlpha(38)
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
                                        name,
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
                                      if (p['price'] != null ||
                                          p['stock'] != null) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          [
                                            if (p['price'] != null)
                                              'Rs. ${p['price']}',
                                            if (p['stock'] != null)
                                              'Stock: ${p['stock']}',
                                          ].join('  •  '),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.textMid,
                                          ),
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
  }
}

