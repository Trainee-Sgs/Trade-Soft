import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class _AadhaarFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll(RegExp(r'\D'), '');
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      if ((i + 1) % 4 == 0 && i + 1 != text.length) {
        buffer.write(' ');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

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

class CustomerRecord {
  final int id;
  final String code;
  final String name;
  final String shortName;
  final String phone;
  final String mobile;
  final String category;
  final String gstin;
  final double creditLimit;
  final int creditDays;
  final String email;
  final String aadhaar;
  final String address;
  final String doj;
  final String bankName;
  final String bankBranch;
  final String accountNo;
  final String ifscCode;
  final String accountType;
  final String priceGroup;
  final String location;
  final String pincode;
  final String km;

  const CustomerRecord({
    required this.id,
    required this.code,
    required this.name,
    required this.shortName,
    required this.phone,
    required this.mobile,
    required this.category,
    required this.gstin,
    required this.creditLimit,
    required this.creditDays,
    this.email = '',
    this.aadhaar = '',
    this.address = '',
    this.doj = '',
    this.bankName = '',
    this.bankBranch = '',
    this.accountNo = '',
    this.ifscCode = '',
    this.accountType = '',
    this.priceGroup = '',
    this.location = '',
    this.pincode = '',
    this.km = '',
  });
}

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
  final bool hasError; // â† NEW: red border when section has errors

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
    this.hasError = false,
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
    _iconTurn = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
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

    // Border color: red if has errors, normal otherwise
    final borderColor =
    widget.hasError ? AppColors.red : AppColors.border;

    return Container(
      margin: EdgeInsets.only(bottom: widget.secMb),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: borderColor, width: widget.hasError ? 1.5 : 1.0),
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
                color: widget.hasError
                    ? AppColors.red.withOpacity(0.06)
                    : AppColors.primary.withOpacity(0.04),
                borderRadius: widget.isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(widget.radius))
                    : BorderRadius.circular(widget.radius),
                border: widget.isExpanded
                    ? Border(
                  bottom: BorderSide(
                    color: widget.hasError ? AppColors.red.withOpacity(0.3) : AppColors.border,
                  ),
                )
                    : null,
              ),
              child: Row(
                children: [
                  SizedBox(width: widget.gapSm),
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: widget.fontCardTitle,
                            fontWeight: FontWeight.w700,
                            color: widget.hasError ? AppColors.red : AppColors.primary,
                          ),
                        ),
                        if (widget.hasError) ...[
                          SizedBox(width: widget.gapSm),
                          Icon(
                            Icons.error_outline_rounded,
                            size: widget.fontCardTitle * 1.1,
                            color: AppColors.red,
                          ),
                        ],
                      ],
                    ),
                  ),
                  RotationTransition(
                    turns: _iconTurn,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.050,
                      color: widget.hasError ? AppColors.red : AppColors.primaryLight,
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

class LedgerCategoryData {
  final String value;
  final String label;
  const LedgerCategoryData({required this.value, required this.label});
}

class LedgerTypeData {
  final String id;
  final String name;
  const LedgerTypeData({required this.id, required this.name});
}

class LedgerPage extends StatefulWidget {
  final int initialTab;
  final String? initialCategory;
  final bool showAppBar;
  const LedgerPage({
    super.key,
    this.initialTab = 0,
    this.initialCategory,
    this.showAppBar = false,
  });
  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends State<LedgerPage> {
  int _tab = 0;
  int _openSection = 0;
  bool _isSaving = false;
  bool _isLoadingList = false;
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

  List<LedgerCategoryData> _categoryOptions = [];
  List<LedgerTypeData> _typeOptions = [];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    if (widget.initialCategory != null) {
      _category = widget.initialCategory!;
    }
    Future.wait([
      _fetchCategoryOptions(),
      _fetchTypeOptions(),
    ]).then((_) => _fetchLedgers());
  }

  void _toggleSection(int index) =>
      setState(() => _openSection = (_openSection == index) ? -1 : index);

  String _category = '1';
  String? _priceGroup;
  String? _accountType = '1';

  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _shortNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _aadhaarCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankBranchCtrl = TextEditingController();
  final _accountNoCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _creditLimitCtrl = TextEditingController();
  final _creditDaysCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _kmCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  DateTime _doj = DateTime.now();
  String _query = '';

  // ── Validation error messages ─────────────────────────────────────────────
  String? _nameError;
  String? _mobileError;
  String? _phoneError;
  String? _gstinError;
  String? _emailError;
  String? _aadhaarError;
  String? _ifscError;
  String? _pincodeError;

  // ── Which sections have errors (for red border highlight) ─────────────────
  bool get _section0HasError =>
      _nameError != null || _mobileError != null || _gstinError != null;
  bool get _section1HasError =>
      _emailError != null || _aadhaarError != null || _phoneError != null;
  bool get _section2HasError => _ifscError != null;
  bool get _section4HasError => _pincodeError != null;

  void _clearErrors() {
    _nameError = null;
    _mobileError = null;
    _phoneError = null;
    _gstinError = null;
    _emailError = null;
    _aadhaarError = null;
    _ifscError = null;
    _pincodeError = null;
  }

  /// Returns true if all validations pass.
  bool _validateFields() {
    bool valid = true;

    // ── Name: required, min 3 chars ──────────────────────────────────────
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _nameError = 'Name is required';
      valid = false;
    } else if (name.length < 3) {
      _nameError = 'Name must be at least 3 characters';
      valid = false;
    } else {
      _nameError = null;
    }

    // ── Mobile: if entered â†’ 10 digits, must start with 6-9 ─────────────
    final mobile = _mobileCtrl.text.trim().replaceAll(RegExp(r'\s+'), '');
    if (mobile.isNotEmpty) {
      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)) {
        _mobileError = 'Must be 10 digits starting with 6–9';
        valid = false;
      } else {
        _mobileError = null;
      }
    } else {
      _mobileError = null;
    }

    // ── Phone: if entered â†’ 10 digits ─────────────
    final phone = _phoneCtrl.text.trim().replaceAll(RegExp(r'\s+'), '');
    if (phone.isNotEmpty) {
      if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
        _phoneError = 'Must be exactly 10 digits';
        valid = false;
      } else {
        _phoneError = null;
      }
    } else {
      _phoneError = null;
    }

    // ── GSTIN: if entered â†’ exactly 15 chars ────────────────────────────
    final gstin = _gstinCtrl.text.trim();
    if (gstin.isNotEmpty) {
      if (gstin.length != 15) {
        _gstinError = 'GSTIN must be exactly 15 characters';
        valid = false;
      } else {
        _gstinError = null;
      }
    } else {
      _gstinError = null;
    }

    // ── Email: if entered â†’ valid format ─────────────────────────────────
    final email = _emailCtrl.text.trim();
    if (email.isNotEmpty) {
      if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(email)) {
        _emailError = 'Enter a valid email address';
        valid = false;
      } else {
        _emailError = null;
      }
    } else {
      _emailError = null;
    }

    // ── Aadhaar: if entered â†’ format 0000 0000 0000 ────────
    final aadhaar = _aadhaarCtrl.text.trim();
    if (aadhaar.isNotEmpty) {
      if (!RegExp(r'^\d{4} \d{4} \d{4}$').hasMatch(aadhaar)) {
        _aadhaarError = 'Aadhaar must be 12 digits (0000 0000 0000)';
        valid = false;
      } else {
        _aadhaarError = null;
      }
    } else {
      _aadhaarError = null;
    }

    // ── IFSC: if entered â†’ exactly 11 chars ──────────────────────────────
    final ifsc = _ifscCtrl.text.trim();
    if (ifsc.isNotEmpty) {
      if (ifsc.length != 11) {
        _ifscError = 'IFSC must be exactly 11 characters';
        valid = false;
      } else {
        _ifscError = null;
      }
    } else {
      _ifscError = null;
    }

    // ── Pincode: if entered â†’ exactly 6 digits ───────────────────────────
    final pincode = _pincodeCtrl.text.trim();
    if (pincode.isNotEmpty) {
      if (!RegExp(r'^\d{6}$').hasMatch(pincode)) {
        _pincodeError = 'Pincode must be exactly 6 digits';
        valid = false;
      } else {
        _pincodeError = null;
      }
    } else {
      _pincodeError = null;
    }

    return valid;
  }

  final List<CustomerRecord> _customers = [
    CustomerRecord(
      id: 1,
      code: 'C001',
      name: 'Ravi Kumar',
      shortName: 'Ravi',
      phone: '98421 10234',
      mobile: '98421 10234',
      category: 'Customer',
      gstin: '33AABCU9603R1ZM',
      creditLimit: 50000,
      creditDays: 30,
      email: 'ravi@example.com',
      aadhaar: '1234 5678 9012',
      address: '12, Anna Nagar, Chennai - 600 040',
      doj: '01-01-2022',
      bankName: 'State Bank of India',
      bankBranch: 'Anna Nagar',
      accountNo: '1234567890',
      ifscCode: 'SBIN0001234',
      accountType: 'Savings',
      priceGroup: 'Retail',
      location: 'Chennai',
      pincode: '600040',
      km: '5',
    ),
    CustomerRecord(
      id: 2,
      code: 'C002',
      name: 'Meena Stores',
      shortName: 'Meena',
      phone: '94432 88712',
      mobile: '94432 88712',
      category: 'Dealer',
      gstin: '33BBBCD1234K1ZP',
      creditLimit: 100000,
      creditDays: 45,
      email: 'meena@stores.com',
      aadhaar: '9876 5432 1098',
      address: '45, T.Nagar, Chennai - 600 017',
      doj: '15-03-2021',
      bankName: 'HDFC Bank',
      bankBranch: 'T.Nagar',
      accountNo: '9876543210',
      ifscCode: 'HDFC0001234',
      accountType: 'Current',
      priceGroup: 'Wholesale',
      location: 'T.Nagar',
      pincode: '600017',
      km: '12',
    ),
    CustomerRecord(
      id: 3,
      code: 'C003',
      name: 'Karthik & Co',
      shortName: 'Karthik',
      phone: '97891 23445',
      mobile: '97891 23445',
      category: 'Distributor',
      gstin: '33CCCDE5678L2ZQ',
      creditLimit: 200000,
      creditDays: 60,
      email: 'karthik@co.com',
      aadhaar: '5678 1234 5678',
      address: '78, Coimbatore Main Road, CBE - 641 001',
      doj: '10-06-2020',
      bankName: 'ICICI Bank',
      bankBranch: 'Coimbatore',
      accountNo: '5678901234',
      ifscCode: 'ICIC0001234',
      accountType: 'Current',
      priceGroup: 'Dealer',
      location: 'Coimbatore',
      pincode: '641001',
      km: '340',
    ),
    CustomerRecord(
      id: 4,
      code: 'C004',
      name: 'Sri Ram Traders',
      shortName: 'SRT',
      phone: '99001 56712',
      mobile: '99001 56712',
      category: 'Customer',
      gstin: '',
      creditLimit: 25000,
      creditDays: 15,
      email: 'sriram@traders.com',
      aadhaar: '',
      address: '23, Gandhi Road, Madurai - 625 001',
      doj: '20-09-2023',
      bankName: 'Canara Bank',
      bankBranch: 'Madurai',
      accountNo: '1122334455',
      ifscCode: 'CNRB0001234',
      accountType: 'Savings',
      priceGroup: 'Retail',
      location: 'Madurai',
      pincode: '625001',
      km: '460',
    ),
  ];

  List<CustomerRecord> get _filtered {
    final dateFiltered = _customers.where((c) => _isDateInRange(c.doj, _listFromDate, _listToDate)).toList();
    if (_query.trim().isEmpty) return dateFiltered;
    final q = _query.toLowerCase();
    return dateFiltered
        .where(
          (c) =>
      c.name.toLowerCase().contains(q) ||
          c.code.toLowerCase().contains(q) ||
          c.phone.contains(q),
    )
        .toList();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _shortNameCtrl.dispose();
    _phoneCtrl.dispose();
    _mobileCtrl.dispose();
    _addressCtrl.dispose();
    _gstinCtrl.dispose();
    _emailCtrl.dispose();
    _aadhaarCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankBranchCtrl.dispose();
    _accountNoCtrl.dispose();
    _ifscCtrl.dispose();
    _creditLimitCtrl.dispose();
    _creditDaysCtrl.dispose();
    _locationCtrl.dispose();
    _pincodeCtrl.dispose();
    _kmCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── FETCH LEDGERS ─────────────────────────────────────────────────────────
  Future<void> _fetchLedgers() async {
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
        'form': 'sm_main_form_51',
        'select': '*',
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│      FETCH LEDGERS API REQUEST  │');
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
      debugPrint('│      FETCH LEDGERS API RESPONSE │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Count of chars : ${response.body.length}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<CustomerRecord> fetchedList = [];

          for (final item in data) {
            final map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;

            final dojRaw = map['dojn2']?.toString();
            String dojFmt = '';
            if (dojRaw != null && dojRaw.isNotEmpty) {
              try {
                final cleanDojRaw = dojRaw.trim().split(' ')[0];
                final parts = cleanDojRaw.split('-');
                dojFmt = parts.length == 3
                    ? '${parts[2]}-${parts[1]}-${parts[0]}'
                    : cleanDojRaw;
              } catch (_) {
                dojFmt = dojRaw;
              }
            }

            final catVal = map['cat']?.toString();
            final matchedCat = _categoryOptions.firstWhere(
                  (opt) => opt.value == catVal,
              orElse: () => const LedgerCategoryData(value: '', label: ''),
            );
            final catFmt = matchedCat.label.isNotEmpty
                ? matchedCat.label
                : (catVal ?? '');

            final typeVal = map['type']?.toString();
            final matchedType = _typeOptions.firstWhere(
                  (opt) => opt.id == typeVal,
              orElse: () => const LedgerTypeData(id: '', name: ''),
            );
            final typeFmt = matchedType.name.isNotEmpty
                ? matchedType.name
                : (typeVal ?? '');

            final pGroupVal = map['p_group']?.toString();
            final pGroupFmt =
                {
                  '1': 'K',
                  '2': 'lacs',
                  '3': 'Rupees',
                  '4': 'paise',
                }[pGroupVal] ??
                    '';

            fetchedList.add(
              CustomerRecord(
                id: id,
                code: map['code']?.toString() ?? '',
                name: map['name']?.toString() ?? '',
                shortName: map['sname']?.toString() ?? '',
                phone: map['phone']?.toString() ?? '',
                mobile: map['mobile']?.toString() ?? '',
                category: catFmt,
                gstin: map['gst']?.toString() ?? '',
                creditLimit:
                double.tryParse(map['cr_limit']?.toString() ?? '') ?? 0.0,
                creditDays:
                int.tryParse(map['cr_days']?.toString() ?? '') ?? 0,
                email: map['email']?.toString() ?? '',
                aadhaar: map['adhar']?.toString() ?? '',
                address: map['address']?.toString() ?? '',
                doj: dojFmt,
                bankName: map['bank_name']?.toString() ?? '',
                bankBranch: map['bank_branch']?.toString() ?? '',
                accountNo: map['acc_no']?.toString() ?? '',
                ifscCode: map['ifsc']?.toString() ?? '',
                accountType: typeFmt,
                priceGroup: pGroupFmt,
                location: map['location']?.toString() ?? '',
                pincode: map['pin']?.toString() ?? '',
                km: map['km']?.toString() ?? '',
              ),
            );
          }

          setState(() {
            _customers.clear();
            _customers.addAll(fetchedList);
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH LEDGERS ERROR: $e');
    } finally {
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  // ── FETCH CATEGORY OPTIONS  â†’  type: 81 ───────────────────────────────────
  Future<void> _fetchCategoryOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '81',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await http
          .post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> dataList = resJson['data'] as List<dynamic>;
          final fetched = dataList
              .map(
                (item) => LedgerCategoryData(
              value: item['id']?.toString() ?? '',
              label: item['name']?.toString() ?? '',
            ),
          )
              .where((opt) => opt.value.isNotEmpty && opt.label.isNotEmpty)
              .toList();

          setState(() {
            _categoryOptions = fetched;
            if (_categoryOptions.isNotEmpty &&
                !_categoryOptions.any((opt) => opt.value == _category)) {
              _category = _categoryOptions.first.value;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH CATEGORIES ERROR: $e');
    }
  }

  // ── FETCH TYPE OPTIONS ────────────────────────────────────────────────────
  Future<void> _fetchTypeOptions() async {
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
        'form': 'sm_main_form_83',
        'select': 'id,name',
      };

      final response = await http
          .post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final fetched = data
              .map(
                (item) => LedgerTypeData(
              id: item['id']?.toString() ?? '',
              name: item['name']?.toString() ?? '',
            ),
          )
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _typeOptions = fetched;
            if (_typeOptions.isNotEmpty &&
                !_typeOptions.any((opt) => opt.id == _accountType)) {
              _accountType = _typeOptions.first.id;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH TYPES ERROR: $e');
    }
  }

  String _fmtDateApi(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ── SAVE LEDGER ───────────────────────────────────────────────────────────
  // FIX: Run validation first, then setState to rebuild with errors shown.
  Future<void> _saveLedger() async {
    // 1. Run validation outside setState so it can return properly
    final isValid = _validateFields();

    // 2. Rebuild UI to show/clear error messages
    setState(() {});

    // 3. If invalid â†’ auto-expand the first errored section and show snackbar
    if (!isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the validation errors before saving'),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Auto-expand first section that has an error
      setState(() {
        if (_section0HasError) {
          _openSection = 0;
        } else if (_section1HasError) {
          _openSection = 1;
        } else if (_section2HasError) {
          _openSection = 2;
        } else if (_section4HasError) {
          _openSection = 4;
        }
      });
      return;
    }

    setState(() => _isSaving = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final pGroupVal =
          {'K': '1', 'lacs': '2', 'Rupees': '3', 'paise': '4'}[_priceGroup] ??
              '1';

      final body = {
        'type': '76',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_51',
        'email': _emailCtrl.text.trim(),
        'cat': _category,
        'Type': _accountType ?? '',
        'code': _codeCtrl.text.trim(),
        'name': _nameCtrl.text.trim(),
        'sname': _shortNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'dojn2': _fmtDateApi(_doj),
        'mobile': _mobileCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'gst': _gstinCtrl.text.trim(),
        'adhar': _aadhaarCtrl.text.trim(),
        'bank_name': _bankNameCtrl.text.trim(),
        'bank_branch': _bankBranchCtrl.text.trim(),
        'acc_no': _accountNoCtrl.text.trim(),
        'ifsc': _ifscCtrl.text.trim(),
        'cr_limit': _creditLimitCtrl.text.trim().isEmpty
            ? '0'
            : _creditLimitCtrl.text.trim(),
        'cr_days': _creditDaysCtrl.text.trim().isEmpty
            ? '0'
            : _creditDaysCtrl.text.trim(),
        'p_group': pGroupVal,
        'location': _locationCtrl.text.trim(),
        'pin': _pincodeCtrl.text.trim(),
        'km': _kmCtrl.text.trim().isEmpty ? '0' : _kmCtrl.text.trim(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│      INSERT LEDGER API REQUEST  │');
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
      debugPrint('│      INSERT LEDGER API RESPONSE │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          setState(() => _tab = 0);
          _clearFields();
          _fetchLedgers();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resJson['message'] ?? 'Data inserted successfully'),
              backgroundColor: AppColors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resJson['message'] ?? 'Failed to insert data'),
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
      debugPrint('SAVE LEDGER ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _clearFields() {
    _codeCtrl.clear();
    _nameCtrl.clear();
    _shortNameCtrl.clear();
    _phoneCtrl.clear();
    _mobileCtrl.clear();
    _addressCtrl.clear();
    _gstinCtrl.clear();
    _emailCtrl.clear();
    _aadhaarCtrl.clear();
    _bankNameCtrl.clear();
    _bankBranchCtrl.clear();
    _accountNoCtrl.clear();
    _ifscCtrl.clear();
    _creditLimitCtrl.clear();
    _creditDaysCtrl.clear();
    _locationCtrl.clear();
    _pincodeCtrl.clear();
    _kmCtrl.clear();
    _clearErrors();
    setState(() {
      _category = _categoryOptions.isNotEmpty
          ? _categoryOptions.first.value
          : '1';
      _priceGroup = null;
      _accountType = _typeOptions.isNotEmpty ? _typeOptions.first.id : '1';
      _doj = DateTime.now();
    });
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDoj() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _doj,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (p != null) setState(() => _doj = p);
  }

  void _openDetail(CustomerRecord rec) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CustomerDetailSheet(record: rec),
    );
  }

  void _shareRecord(CustomerRecord rec) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sharing ${rec.name}...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _downloadRecord(CustomerRecord rec) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading ${rec.name}...'),
        duration: const Duration(seconds: 2),
      ),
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

    final padH = sw * 0.035;
    final gap = sw * 0.025;
    final gapSm = sw * 0.015;
    final radius = sw * 0.020;
    final radiusSm = sw * 0.012;
    final fieldPadH = sw * 0.030;
    final fieldPadV = sh * 0.013;
    final secPad = sw * 0.035;
    final secMb = sh * 0.012;

    // ── InputDecoration factory ────────────────────────────────────────────
    InputDecoration dec(String hint, {String? errorText}) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: errorText != null ? const Color(0xFFFFF0F0) : Colors.white,
      errorText: errorText,
      errorStyle: TextStyle(
        fontSize: sw * 0.027,
        color: AppColors.red,
        fontWeight: FontWeight.w500,
      ),
      errorMaxLines: 2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(
          color: errorText != null ? AppColors.red : AppColors.border,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(
          color: errorText != null ? AppColors.red : AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(
          color: errorText != null ? AppColors.red : AppColors.primaryLight,
          width: sw * 0.004,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(color: AppColors.red, width: sw * 0.004),
      ),
    );

    // ── TextField builder ─────────────────────────────────────────────────
    Widget tf(
        TextEditingController c,
        String hint, {
          TextInputType kb = TextInputType.text,
          int lines = 1,
          String? errorText,
          VoidCallback? onClearError,
          int? maxLength,
          List<TextInputFormatter>? inputFormatters,
        }) =>
        TextField(
          controller: c,
          keyboardType: kb,
          maxLines: lines,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          buildCounter: maxLength != null
              ? (_, {required currentLength, required isFocused, maxLength}) =>
          null // hide counter
              : null,
          style: TextStyle(
            fontSize: fontField,
            color: errorText != null ? AppColors.red : AppColors.textDark,
          ),
          onChanged: onClearError != null ? (_) => onClearError() : null,
          decoration: dec(hint, errorText: errorText),
        );

    // ── Dropdown ──────────────────────────────────────────────────────────
    Widget dd(
        String? val,
        List<String> opts,
        String hint,
        ValueChanged<String?> fn,
        ) =>
        DropdownButtonFormField<String>(
          initialValue: val,
          onChanged: fn,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: fontDDArrow,
            color: AppColors.textMid,
          ),
          style: TextStyle(fontSize: fontField, color: AppColors.textDark),
          decoration: dec(hint),
          hint: Text(
            hint,
            style:
            TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
          ),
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

    // ── Category dropdown ─────────────────────────────────────────────────
    Widget ddCategoryRequired(
        String val,
        List<LedgerCategoryData> opts,
        ValueChanged<String?> fn,
        ) {
      final effectiveOpts = opts.isNotEmpty
          ? opts
          : const [
        LedgerCategoryData(value: '1', label: 'Customer'),
        LedgerCategoryData(value: '2', label: 'Supplier'),
        LedgerCategoryData(value: '3', label: 'Bank Account'),
        LedgerCategoryData(value: '4', label: 'Cash Account'),
        LedgerCategoryData(value: '5', label: 'Indirect Income'),
        LedgerCategoryData(value: '6', label: 'Indirect Expense'),
        LedgerCategoryData(value: '7', label: 'Share Capital'),
        LedgerCategoryData(value: '8', label: 'Employee'),
      ];

      final selectedValue = effectiveOpts.any((opt) => opt.value == val)
          ? val
          : (effectiveOpts.isNotEmpty ? effectiveOpts.first.value : null);

      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        onChanged: fn,
        isExpanded: true,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: fontDDArrow,
          color: AppColors.textMid,
        ),
        style: TextStyle(fontSize: fontField, color: AppColors.textDark),
        decoration: dec(''),
        items: effectiveOpts
            .map(
              (e) => DropdownMenuItem(
            value: e.value,
            child: Text(
              e.label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        )
            .toList(),
      );
    }

    // ── Type dropdown ─────────────────────────────────────────────────────
    Widget ddTypeRequired(
        String? val,
        List<LedgerTypeData> opts,
        ValueChanged<String?> fn,
        ) {
      final effectiveOpts = opts.isNotEmpty
          ? opts
          : const [
        LedgerTypeData(id: '1', name: 'Electrician'),
        LedgerTypeData(id: '2', name: 'trades'),
        LedgerTypeData(id: '3', name: 'plumber'),
        LedgerTypeData(id: '4', name: 'hammer'),
      ];

      final selectedValue = effectiveOpts.any((opt) => opt.id == val)
          ? val
          : (effectiveOpts.isNotEmpty ? effectiveOpts.first.id : null);

      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        onChanged: fn,
        isExpanded: true,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: fontDDArrow,
          color: AppColors.textMid,
        ),
        style: TextStyle(fontSize: fontField, color: AppColors.textDark),
        decoration: dec('Select Type'),
        items: effectiveOpts
            .map(
              (e) => DropdownMenuItem(
            value: e.id,
            child: Text(
              e.name,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        )
            .toList(),
      );
    }

    // font size matches original lbl() â†’ sw * 0.030 (same as fontCompact used elsewhere)
    final fontLbl = sw * 0.030;

    Widget lbl(String t, {bool required = false}) => Padding(
      padding: EdgeInsets.only(bottom: sh * 0.006),
      child: required
          ? RichText(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontSize: fontLbl,
            fontWeight: FontWeight.w500,
            color: AppColors.textMid,
          ),
          children: [
            TextSpan(
              text: ' *',
              style: TextStyle(
                fontSize: fontLbl,
                color: AppColors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      )
          : Text(
        t,
        style: TextStyle(
          fontSize: fontLbl,
          fontWeight: FontWeight.w500,
          color: AppColors.textMid,
        ),
      ),
    );

    Widget row2(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        SizedBox(width: gap),
        Expanded(child: b),
      ],
    );

    // ── Validation hint row shown below field when no error ───────────────
    Widget hint(String text) => Padding(
      padding: EdgeInsets.only(top: sh * 0.004, left: sw * 0.02),
      child: Text(
        text,
        style: TextStyle(
          fontSize: sw * 0.025,
          color: AppColors.textLight,
        ),
      ),
    );

    Widget section({
      required String title,
      required Widget child,
      required int index,
      bool hasError = false,
    }) =>
        _CollapsibleSection(
          title: title,
          isExpanded: _openSection == index,
          onToggle: () => _toggleSection(index),
          radius: radius,
          secPad: secPad,
          secMb: secMb,
          fontCardTitle: fontCardTitle,
          gapSm: gapSm,
          hasError: hasError,
          child: child,
        );

    Widget dateFld() => GestureDetector(
      onTap: _pickDoj,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: fieldPadH,
          vertical: fieldPadV,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radiusSm),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: sw * 0.033,
              color: AppColors.textMid,
            ),
            SizedBox(width: gapSm),
            Text(
              _fmtDate(_doj),
              style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            ),
          ],
        ),
      ),
    );

    // ── Toggle Tab Bar ────────────────────────────────────────────────────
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
                      Icons.person_add_rounded,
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

    // ── Add New Body ──────────────────────────────────────────────────────
    Widget addNewBody() => SingleChildScrollView(
      key: const ValueKey('addNew'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, padH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Section 0: Key Information ─────────────────────────────
            section(
              index: 0,
              title: 'Key Information',
              hasError: _section0HasError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  lbl('Category'),
                  ddCategoryRequired(
                    _category,
                    _categoryOptions,
                        (v) => setState(() => _category = v!),
                  ),
                  SizedBox(height: sh * 0.014),

                  lbl('Name', required: true),
                  tf(
                    _nameCtrl,
                    'Full Name (min. 3 characters)',
                    errorText: _nameError,
                    onClearError: () => setState(() => _nameError = null),
                  ),
                  SizedBox(height: sh * 0.014),

                  lbl('Short Name'),
                  tf(_shortNameCtrl, 'Short Name'),
                  SizedBox(height: sh * 0.014),

                  lbl('Mobile Number'),
                  tf(
                    _mobileCtrl,
                    'e.g. 9876543210',
                    kb: TextInputType.phone,
                    maxLength: 10,
                    errorText: _mobileError,
                    onClearError: () => setState(() => _mobileError = null),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                  if (_mobileError == null)
                    hint('10 digits, starting with 6–9'),
                  SizedBox(height: sh * 0.014),

                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('GSTIN / ID'),
                        tf(
                          _gstinCtrl,
                          '15-char GSTIN',
                          maxLength: 15,
                          errorText: _gstinError,
                          onClearError: () =>
                              setState(() => _gstinError = null),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Type'),
                        ddTypeRequired(
                          _accountType,
                          _typeOptions,
                              (v) => setState(() => _accountType = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Section 1: Personal Info ───────────────────────────────
            section(
              index: 1,
              title: 'Personal Info',
              hasError: _section1HasError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  lbl('Email'),
                  tf(
                    _emailCtrl,
                    'example@email.com',
                    kb: TextInputType.emailAddress,
                    errorText: _emailError,
                    onClearError: () => setState(() => _emailError = null),
                  ),
                  if (_emailError == null) hint('Optional – valid email format'),
                  SizedBox(height: sh * 0.012),

                  lbl('Aadhaar No'),
                  tf(
                    _aadhaarCtrl,
                    '0000 0000 0000',
                    kb: TextInputType.number,
                    maxLength: 14, // 12 digits + 2 spaces
                    errorText: _aadhaarError,
                    onClearError: () => setState(() => _aadhaarError = null),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _AadhaarFormatter(),
                    ],
                  ),
                  if (_aadhaarError == null)
                    hint('12 digits (spaces allowed)'),
                  SizedBox(height: sh * 0.012),

                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [lbl('Code'), tf(_codeCtrl, 'Code')],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Phone'),
                        tf(
                          _phoneCtrl,
                          'Phone',
                          kb: TextInputType.phone,
                          maxLength: 10,
                          errorText: _phoneError,
                          onClearError: () => setState(() => _phoneError = null),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: sh * 0.012),

                  lbl('Date of Joining'),
                  dateFld(),
                  SizedBox(height: sh * 0.012),

                  lbl('Address'),
                  tf(_addressCtrl, 'Address', lines: 3),
                ],
              ),
            ),

            // ── Section 2: Bank Details ────────────────────────────────
            section(
              index: 2,
              title: 'Bank Details',
              hasError: _section2HasError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  lbl('Bank Name'),
                  tf(_bankNameCtrl, 'Bank Name'),
                  SizedBox(height: sh * 0.012),

                  lbl('Bank Branch'),
                  tf(_bankBranchCtrl, 'Branch'),
                  SizedBox(height: sh * 0.012),

                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Account No'),
                        tf(_accountNoCtrl, 'Account No'),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('IFSC Code'),
                        tf(
                          _ifscCtrl,
                          'e.g. SBIN0001234',
                          maxLength: 11,
                          errorText: _ifscError,
                          onClearError: () =>
                              setState(() => _ifscError = null),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Section 3: Credit & Pricing ───────────────────────────
            section(
              index: 3,
              title: 'Credit & Pricing',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Credit Limit'),
                        tf(
                          _creditLimitCtrl,
                          '0',
                          kb: TextInputType.number,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Credit Days'),
                        tf(
                          _creditDaysCtrl,
                          '0',
                          kb: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      lbl('Price Group'),
                      dd(
                        _priceGroup,
                        ['K', 'lacs', 'Rupees', 'paise'],
                        'Select Option',
                            (v) => setState(() => _priceGroup = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Section 4: Location ───────────────────────────────────
            section(
              index: 4,
              title: 'Location',
              hasError: _section4HasError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: sh * 0.012),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Location'),
                        tf(_locationCtrl, 'Location'),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Pincode'),
                        tf(
                          _pincodeCtrl,
                          '6-digit PIN',
                          kb: TextInputType.number,
                          maxLength: 6,
                          errorText: _pincodeError,
                          onClearError: () =>
                              setState(() => _pincodeError = null),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: sh * 0.012),
                  lbl('KM'),
                  tf(_kmCtrl, 'KM', kb: TextInputType.number),
                ],
              ),
            ),

            SizedBox(height: sh * 0.016),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveLedger,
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
                      const Icon(
                        Icons.save_outlined,
                        size: 18,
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
    );

    // ── View List Body ────────────────────────────────────────────────────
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
                        hintText: 'Search name, code, phone...',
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
            padding: EdgeInsets.fromLTRB(
              sw * 0.040,
              0,
              sw * 0.040,
              sh * 0.008,
            ),
            child: Row(
              children: [
                Text(
                  '${list.length} customer${list.length == 1 ? '' : 's'}',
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
                'No customers found',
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
              itemBuilder: (_, i) => _CustomerCard(
                record: list[i],
                onTap: () => _openDetail(list[i]),
                onShare: () => _shareRecord(list[i]),
                onDownload: () => _downloadRecord(list[i]),
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: widget.showAppBar
          ? AppBar(
        title: const Text(
          'Ledger',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      )
          : null,
      body: SafeArea(
        child: Column(
          children: [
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
//  CUSTOMER CARD
// ══════════════════════════════════════════════════════════════════════════════
class _CustomerCard extends StatelessWidget {
  final CustomerRecord record;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onDownload;

  const _CustomerCard({
    required this.record,
    required this.onTap,
    required this.onShare,
    required this.onDownload,
  });

  Color get _catColor {
    final cat = record.category.toLowerCase();
    if (cat.contains('supplier')) return AppColors.red;
    if (cat.contains('bank')) return AppColors.blue;
    if (cat.contains('cash')) return AppColors.cyan;
    if (cat.contains('indirect income')) return AppColors.green;
    if (cat.contains('indirect expense')) return AppColors.yellow;
    if (cat.contains('share')) return AppColors.primaryLight;
    if (cat.contains('employee')) return AppColors.cyan;
    return AppColors.green;
  }

  IconData get _catIcon {
    final cat = record.category.toLowerCase();
    if (cat.contains('supplier')) return Icons.factory_outlined;
    if (cat.contains('bank')) return Icons.account_balance_outlined;
    if (cat.contains('cash')) return Icons.payments_outlined;
    if (cat.contains('indirect income')) return Icons.trending_up_rounded;
    if (cat.contains('indirect expense')) return Icons.trending_down_rounded;
    if (cat.contains('share')) return Icons.pie_chart_outline_rounded;
    if (cat.contains('employee')) return Icons.badge_outlined;
    return Icons.person_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final fontName = sw * 0.034;
    final fontId = sw * 0.028;
    final fontCat = sw * 0.024;
    final padH = sw * 0.040;
    final padV = sh * 0.014;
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
                Container(width: sw * 0.012, color: _catColor),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: padH,
                      vertical: padV,
                    ),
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
                                      borderRadius:
                                      BorderRadius.circular(radiusSm),
                                      border: Border.all(
                                        color: AppColors.primary.withOpacity(0.18),
                                      ),
                                    ),
                                    child: Text(
                                      record.code,
                                      style: TextStyle(
                                        fontSize: fontId,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryLight,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: gapSm),
                                  GestureDetector(
                                    onTap: () async {
                                      final phone = record.phone.trim();
                                      if (phone.isNotEmpty) {
                                        final uri = Uri.parse('tel:$phone');
                                        if (await canLaunchUrl(uri)) {
                                          await launchUrl(uri);
                                        }
                                      }
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: gapSm,
                                        vertical: sw * 0.007,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.cyan.withOpacity(0.08),
                                        borderRadius:
                                        BorderRadius.circular(radiusSm),
                                      ),
                                      child: Text(
                                        record.phone,
                                        style: TextStyle(
                                          fontSize: sw * 0.027,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.cyan,
                                          decoration:
                                          TextDecoration.underline,
                                        ),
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
                                color: _catColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _catIcon,
                                    size: sw * 0.030,
                                    color: _catColor,
                                  ),
                                  SizedBox(width: sw * 0.008),
                                  Text(
                                    record.category,
                                    style: TextStyle(
                                      fontSize: fontCat,
                                      fontWeight: FontWeight.w700,
                                      color: _catColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: sh * 0.006),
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
//  CUSTOMER DETAIL SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _CustomerDetailSheet extends StatelessWidget {
  final CustomerRecord record;
  const _CustomerDetailSheet({required this.record});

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
        VoidCallback? onTap,
      }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: Text(
                label,
                style:
                const TextStyle(fontSize: 12.5, color: AppColors.textMid),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Text(
                  value.isEmpty ? '—' : value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: value.isEmpty
                        ? AppColors.textLight
                        : (customColor ??
                        (accent
                            ? AppColors.primaryLight
                            : AppColors.textDark)),
                    decoration:
                    onTap != null ? TextDecoration.underline : null,
                  ),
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

  @override
  Widget build(BuildContext context) {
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
                            record.code,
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
                                record.shortName,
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
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            record.category,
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

            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                children: [
                  _sectionLabel('KEY INFORMATION'),
                  _infoBox([
                    _infoRow('Category', record.category, accent: true),
                    _infoRow('Name', record.name),
                    _infoRow(
                      'Mobile',
                      record.mobile,
                      accent: true,
                      onTap: () async {
                        final phone = record.mobile.trim();
                        if (phone.isNotEmpty) {
                          final uri = Uri.parse('tel:$phone');
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri);
                          }
                        }
                      },
                    ),
                    _infoRow('GSTIN', record.gstin, accent: true),
                    _infoRow('Type', record.accountType),
                  ]),

                  _sectionLabel('PERSONAL INFO'),
                  _infoBox([
                    _infoRow('Code', record.code, accent: true),
                    _infoRow('Short Name', record.shortName),
                    _infoRow(
                      'Phone',
                      record.phone,
                      onTap: () async {
                        final phone = record.phone.trim();
                        if (phone.isNotEmpty) {
                          final uri = Uri.parse('tel:$phone');
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri);
                          }
                        }
                      },
                    ),
                    _infoRow('Email', record.email),
                    _infoRow('Aadhaar No', record.aadhaar),
                    _infoRow('Date of Joining', record.doj),
                    _infoRow('Address', record.address),
                  ]),

                  _sectionLabel('BANK DETAILS'),
                  _infoBox([
                    _infoRow('Bank Name', record.bankName),
                    _infoRow('Bank Branch', record.bankBranch),
                    _infoRow('Account No', record.accountNo, accent: true),
                    _infoRow('IFSC Code', record.ifscCode, accent: true),
                  ]),

                  _sectionLabel('CREDIT & PRICING'),
                  _infoBox([
                    _infoRow(
                      'Credit Limit',
                      '\u20B9 ${record.creditLimit.toStringAsFixed(0)}',
                      accent: true,
                    ),
                    _infoRow('Credit Days', '${record.creditDays} days'),
                  ]),

                  _sectionLabel('LOCATION'),
                  _infoBox([
                    _infoRow('Price Group', record.priceGroup),
                    _infoRow('Location', record.location),
                    _infoRow('Pincode', record.pincode),
                    _infoRow('KM', record.km),
                  ]),

                  const SizedBox(height: 8),
                ],
              ),
            ),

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
            ),
          ],
        ),
      ),
    );
  }
}
