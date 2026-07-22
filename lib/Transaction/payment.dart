import 'dart:convert';
import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────
//  COLORS  (same as PurchaseOrderPage)
// ─────────────────────────────────────────────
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
}

// ─────────────────────────────────────────────
//  DATA MODELS
// ─────────────────────────────────────────────

class _SupplierModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const _SupplierModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory _SupplierModel.fromJson(Map<String, dynamic> json) => _SupplierModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString().trim() ?? '',
    mobile: json['mobile']?.toString() ?? '',
    address: json['address']?.toString().trim() ?? '',
  );
}

class _AccountModel {
  final String id;
  final String name;

  const _AccountModel({required this.id, required this.name});

  factory _AccountModel.fromJson(Map<String, dynamic> json) => _AccountModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString().trim() ?? '',
  );
}

// NEW: Pay Type Model from type:71 dropdown API
class _PayTypeModel {
  final String id;     // "id" field (172, 173...)
  final String value;  // "value" field (1, 2, 3, 4)
  final String label;  // "label" field (CASH, CHEQUE, NEFT, UPI)

  const _PayTypeModel({
    required this.id,
    required this.value,
    required this.label,
  });

  factory _PayTypeModel.fromJson(Map<String, dynamic> json) => _PayTypeModel(
    id: json['id']?.toString() ?? '',
    value: json['value']?.toString() ?? '',
    label: json['label']?.toString().trim() ?? '',
  );
}

class ReceiptRecord {
  final int id;
  final String receiptNo;
  final String supplierId;
  final String supplierName;
  final String payType;
  final String payAccount;
  final String date;
  final String chequeDate;
  final double amount;
  final double balance;
  final String remarks;

  const ReceiptRecord({
    required this.id,
    required this.receiptNo,
    required this.supplierId,
    required this.supplierName,
    required this.payType,
    required this.payAccount,
    required this.date,
    required this.chequeDate,
    required this.amount,
    required this.balance,
    this.remarks = '',
  });
}

const kPayAccounts = [
  'Petty Cash',
  'HDFC Bank',
  'SBI Account',
  'Axis Bank',
  'ICICI Bank',
  'Bank of Baroda',
];

const List<ReceiptRecord> kReceiptList = [
  ReceiptRecord(
    id: 1,
    receiptNo: 'RECEIPT-01',
    supplierId: '1',
    supplierName: 'Ravi Kumar',
    payType: 'CASH',
    payAccount: 'Petty Cash',
    date: '07-05-2026',
    chequeDate: '07-05-2026',
    amount: 15000,
    balance: 5000,
    remarks: 'Advance payment',
  ),
  ReceiptRecord(
    id: 2,
    receiptNo: 'RECEIPT-02',
    supplierId: '2',
    supplierName: 'Anitha Selvan',
    payType: 'CHEQUE',
    payAccount: 'HDFC Bank',
    date: '06-05-2026',
    chequeDate: '06-05-2026',
    amount: 52000,
    balance: 0,
    remarks: 'Full settlement',
  ),
  ReceiptRecord(
    id: 3,
    receiptNo: 'RECEIPT-03',
    supplierId: '3',
    supplierName: 'Murugan Traders',
    payType: 'UPI',
    payAccount: 'SBI Account',
    date: '05-05-2026',
    chequeDate: '05-05-2026',
    amount: 8500,
    balance: 1500,
    remarks: 'Partial payment',
  ),
  ReceiptRecord(
    id: 4,
    receiptNo: 'RECEIPT-04',
    supplierId: '4',
    supplierName: 'Lakshmi Stores',
    payType: 'NEFT',
    payAccount: 'Axis Bank',
    date: '04-05-2026',
    chequeDate: '04-05-2026',
    amount: 120000,
    balance: 20000,
    remarks: 'Laptop order',
  ),
  ReceiptRecord(
    id: 5,
    receiptNo: 'RECEIPT-05',
    supplierId: '5',
    supplierName: 'Suresh Electronics',
    payType: 'CASH',
    payAccount: 'Petty Cash',
    date: '03-05-2026',
    chequeDate: '03-05-2026',
    amount: 3200,
    balance: 0,
    remarks: '',
  ),
];

// ─────────────────────────────────────────────
//  RECEIPT TRANSACTION PAGE
// ─────────────────────────────────────────────

class paymentPage extends StatefulWidget {
  const paymentPage({super.key});

  @override
  State<paymentPage> createState() => _paymentPageState();
}

class _paymentPageState extends State<paymentPage> {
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

  // 0 = ADD NEW  |  1 = VIEW LIST
  int _tab = 1;
  bool _isLoading = false;

  // ── Form state ────────────────────────────────────────────────────────────
  DateTime _date = DateTime.now();
  DateTime _chequeDate = DateTime.now();
  // Pay type: stores the "value" field from API (e.g. "1", "2", "3", "4")
  String _payType = '';
  String _payAccount = '';

  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  bool _nameError = false;
  bool _amountError = false;

  // ── List / search ─────────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  String _query = '';

  final FocusNode _nameFocusNode = FocusNode();
  bool _isListLoading = false;

  List<_SupplierModel> _searchedSuppliers = [];
  bool _searchingSuppliers = false;
  _SupplierModel? _selectedSupplier;

  Map<String, String> _ledgerMap = {};
  Map<String, String> _accountMap = {};
  List<_AccountModel> _accounts = [];

  // NEW: Pay Type list from type:71 API
  List<_PayTypeModel> _payTypes = [];
  // value â†’ label map for display in list (e.g. "1" â†’ "CASH")
  Map<String, String> _payTypeValueToLabel = {};

  @override
  void initState() {
    super.initState();
    _nameFocusNode.addListener(_onNameFocusChange);
    _fetchLookupData().then((_) => _fetchReceipts());
  }

  Future<void> _fetchLookupData() async {
    final session = await SessionManager.getAll();
    final cid = session['cid']?.toString() ?? '';
    final uid = session['uid']?.toString() ?? '12';
    final deviceId = session['device_id']?.toString() ?? '123';
    final lt = session['lt']?.toString() ?? '123';
    final ln = session['ln']?.toString() ?? '123';

    // 1. Fetch Ledgers (for name lookups)
    try {
      final ledgerRes = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '77',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'form': 'sm_main_form_51',
          'select': '*',
        },
      );

      if (ledgerRes.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(ledgerRes.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final Map<String, String> ledgerMap = Map.from(_ledgerMap);
          for (var item in data) {
            final idVal = item['id']?.toString().trim() ?? '';
            final nameVal = (item['name'] ?? item['title'] ?? item['sname'])?.toString().trim() ?? '';
            if (idVal.isNotEmpty && nameVal.isNotEmpty) {
              ledgerMap[idVal] = nameVal;
            }
          }
          setState(() {
            _ledgerMap = ledgerMap;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching ledger lookup data: $e');
    }

    // 1b. Fetch Suppliers (type 73) to populate _ledgerMap
    try {
      final supplierRes = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '73',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'search': '',
        },
      );
      if (supplierRes.statusCode == 200) {
        final json = jsonDecode(supplierRes.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List list = json['data'] ?? [];
          final Map<String, String> updatedMap = Map.from(_ledgerMap);
          for (var item in list) {
            final id = item['id']?.toString().trim() ?? '';
            final name = item['name']?.toString().trim() ?? '';
            if (id.isNotEmpty && name.isNotEmpty) {
              updatedMap[id] = name;
            }
          }
          setState(() {
            _ledgerMap = updatedMap;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching suppliers lookup data: $e');
    }

    // 2. Fetch Accounts (type 59)
    try {
      final payMethodRes = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '59',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
        },
      );

      if (payMethodRes.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(payMethodRes.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_AccountModel> accounts = [];
          final Map<String, String> accountMap = {};
          for (var item in data) {
            final model = _AccountModel.fromJson(item);
            if (model.id.isNotEmpty && model.name.isNotEmpty) {
              accountMap[model.id] = model.name;
              accounts.add(model);
            }
          }
          setState(() {
            _accountMap = accountMap;
            _accounts = accounts;
            _payAccount = _accounts.isNotEmpty ? _accounts.first.id : '';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching account lookup data: $e');
    }

    // 3. NEW: Fetch Pay Types (type:71, list_id:22)
    try {
      final payTypeRes = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '71',
          'cid': cid,
          'lt': lt,
          'ln': ln,
          'device_id': deviceId,
          'list_id': '22',
        },
      );

      if (payTypeRes.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(payTypeRes.body);
        debugPrint('PayType API response: $resJson');
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List dropdown = resJson['dropdown'] ?? [];
          final List<_PayTypeModel> payTypes = [];
          final Map<String, String> valueToLabel = {};
          for (var item in dropdown) {
            final model = _PayTypeModel.fromJson(item);
            if (model.value.isNotEmpty && model.label.isNotEmpty) {
              payTypes.add(model);
              valueToLabel[model.value] = model.label;
              if (model.id.isNotEmpty) {
                valueToLabel[model.id] = model.label;
              }
            }
          }
          setState(() {
            _payTypes = payTypes;
            _payTypeValueToLabel = valueToLabel;
            // Set default to first pay type's value
            _payType = payTypes.isNotEmpty ? payTypes.first.value : '';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching pay type dropdown: $e');
    }
  }

  Future<void> _searchSuppliers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _searchedSuppliers = [];
        _searchingSuppliers = false;
      });
      return;
    }
    setState(() {
      _searchingSuppliers = true;
    });

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '12';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final body = {
        'type': '73',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'search': q,
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List list = json['data'] ?? [];
          final suppliers = list.map((e) => _SupplierModel.fromJson(e)).toList();
          for (var s in suppliers) {
            if (s.id.isNotEmpty && s.name.isNotEmpty) {
              _ledgerMap[s.id] = s.name;
            }
          }
          setState(() {
            _searchedSuppliers = suppliers;
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching suppliers: $e');
    } finally {
      setState(() {
        _searchingSuppliers = false;
      });
    }
  }

  Future<void> _fetchReceipts() async {
    setState(() => _isListLoading = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '12';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final body = {
        'type': '77',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'form': 'sm_main_form_67',
        'select': '*',
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final data = resJson['data'];
          if (data is List) {
            final List<ReceiptRecord> loaded = [];
            for (var item in data) {
              final idVal = int.tryParse(item['id']?.toString() ?? '') ?? 0;
              final snoVal = item['sno']?.toString() ?? '';
              final rawNameVal = (item['name']?.toString() ?? '').trim();
              final payTypeVal = item['pay_type']?.toString() ?? '';
              final payAccVal = item['pay_acc']?.toString() ?? '';
              final dateVal = item['date']?.toString() ?? '';
              final dDateVal = item['d_date']?.toString() ?? '';
              final totalVal = double.tryParse(item['total']?.toString() ?? '') ?? 0.0;
              final amountVal = double.tryParse(item['amount']?.toString() ?? '') ?? 0.0;
              final remarkVal = item['remark']?.toString() ?? '';

              // Explicit supplier/party name field from API if available
              final supplierNameInItem = (item['supplier_name'] ?? item['party_name'] ?? item['ledger_name'] ?? item['name_str'] ?? item['supplier'] ?? item['party'])?.toString().trim() ?? '';
              
              String resolvedSupplierName = '';
              if (supplierNameInItem.isNotEmpty && int.tryParse(supplierNameInItem) == null) {
                resolvedSupplierName = supplierNameInItem;
              } else if (rawNameVal.isNotEmpty && rawNameVal != '0') {
                if (int.tryParse(rawNameVal) == null) {
                  // rawNameVal is already a text string name
                  resolvedSupplierName = rawNameVal;
                } else if (_ledgerMap.containsKey(rawNameVal) && _ledgerMap[rawNameVal]!.isNotEmpty) {
                  // rawNameVal is a numeric ID, resolved via _ledgerMap
                  resolvedSupplierName = _ledgerMap[rawNameVal]!;
                } else {
                  resolvedSupplierName = rawNameVal;
                }
              }
              if (resolvedSupplierName.isEmpty || resolvedSupplierName == '0') {
                resolvedSupplierName = '-';
              }

              // pay_type value → label lookup using type:71 data
              final payTypeFmt = _payTypeValueToLabel[payTypeVal] ?? payTypeVal;
              final payAccFmt = _accountMap[payAccVal] ?? payAccVal;
              
              debugPrint('PAY_TYPE raw: $payTypeVal -> resolved: $payTypeFmt | PAY_ACC raw: $payAccVal -> resolved: $payAccFmt | Supplier: $rawNameVal -> $resolvedSupplierName');

              loaded.add(ReceiptRecord(
                id: idVal,
                receiptNo: 'PAYMENT-${snoVal.isNotEmpty ? snoVal : idVal}',
                supplierId: rawNameVal,
                supplierName: resolvedSupplierName,
                payType: payTypeFmt,
                payAccount: payAccFmt,
                date: dateVal,
                chequeDate: dDateVal,
                amount: totalVal,
                balance: amountVal,
                remarks: remarkVal,
              ));
            }
            setState(() {
              _receipts = loaded;
            });
          }
        } else {
          _showErrorSnackBar(resJson['message']?.toString() ?? 'Failed to fetch receipts');
        }
      } else {
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
    } finally {
      setState(() => _isListLoading = false);
    }
  }

  void _onNameFocusChange() {
    if (!_nameFocusNode.hasFocus) {
      _fetchBalance();
    }
  }

  Future<void> _fetchBalance() async {
    String supplierId = '';
    if (_selectedSupplier != null) {
      supplierId = _selectedSupplier!.id;
    } else {
      final inputName = _nameCtrl.text.trim().toLowerCase();
      for (var entry in _ledgerMap.entries) {
        if (entry.value.toLowerCase() == inputName) {
          supplierId = entry.key;
          break;
        }
      }
      if (supplierId.isEmpty) {
        supplierId = _nameCtrl.text.trim();
      }
    }
    if (supplierId.isEmpty) return;

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '5';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '67';
      final ln = session['ln']?.toString() ?? '45';

      final body = {
        'type': '90',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'name': supplierId,
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final totalAmount = resJson['total_amount'];
          if (totalAmount != null) {
            setState(() {
              _balanceCtrl.text = totalAmount.toString();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching balance: $e');
    }
  }

  // ── Receipt counter ───────────────────────────────────────────────────────
  int _receiptCounter = 66;
  String get _receiptLabel => 'RECEIPT-$_receiptCounter';

  List<ReceiptRecord> _receipts = [];

  List<ReceiptRecord> get _filtered {
    List<ReceiptRecord> baseList = _receipts.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();

    if (_query.trim().isEmpty) return baseList;
    final q = _query.toLowerCase();
    return baseList
        .where(
          (r) =>
      r.supplierName.toLowerCase().contains(q) ||
          r.receiptNo.toLowerCase().contains(q) ||
          r.payType.toLowerCase().contains(q) ||
          r.payAccount.toLowerCase().contains(q) ||
          r.remarks.toLowerCase().contains(q),
    )
        .toList();
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_onNameFocusChange);
    _nameFocusNode.dispose();
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _balanceCtrl.dispose();
    _remarksCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  double get _computedRemainingBalance {
    final initialBal = double.tryParse(_balanceCtrl.text) ?? 0.0;
    final amt = double.tryParse(_amountCtrl.text) ?? 0.0;
    return initialBal - amt;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.year}';

  Future<void> _pickDate(bool isCheque) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isCheque ? _chequeDate : _date,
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
      setState(() => isCheque ? _chequeDate = picked : _date = picked);
    }
  }

  Future<String> _getOrFetchSupplierId(String input) async {
    if (_selectedSupplier != null && _selectedSupplier!.id.isNotEmpty) {
      return _selectedSupplier!.id;
    }
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    if (int.tryParse(trimmed) != null) return trimmed;

    // 1. Search _ledgerMap (case-insensitive)
    for (var entry in _ledgerMap.entries) {
      if (entry.value.toLowerCase() == trimmed.toLowerCase()) {
        return entry.key;
      }
    }

    // 2. Search type 73 API dynamically for matching supplier
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '12';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '73',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'search': trimmed,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List list = json['data'] ?? [];
          for (var item in list) {
            final s = _SupplierModel.fromJson(item);
            if (s.id.isNotEmpty && s.name.isNotEmpty) {
              _ledgerMap[s.id] = s.name;
              if (s.name.toLowerCase() == trimmed.toLowerCase()) {
                return s.id;
              }
            }
          }
          if (list.isNotEmpty) {
            final s = _SupplierModel.fromJson(list.first);
            if (s.id.isNotEmpty) return s.id;
          }
        }
      }
    } catch (e) {
      debugPrint('Error looking up supplier ID via API: $e');
    }

    return '';
  }

  Future<void> _save() async {
    final nameEmpty = _nameCtrl.text.trim().isEmpty;
    final amountEmpty = _amountCtrl.text.trim().isEmpty;
    setState(() {
      _nameError = nameEmpty;
      _amountError = amountEmpty;
    });
    if (nameEmpty || amountEmpty) return;

    setState(() => _isLoading = true);

    try {
      final supplierIdToSave = await _getOrFetchSupplierId(_nameCtrl.text.trim());
      if (supplierIdToSave.isEmpty) {
        _showErrorSnackBar('Supplier not found. Please select a valid supplier.');
        setState(() => _isLoading = false);
        return;
      }

      final supplierNameForRecord = _selectedSupplier?.name ?? _ledgerMap[supplierIdToSave] ?? _nameCtrl.text.trim();

      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '5';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '67';
      final ln = session['ln']?.toString() ?? '45';

      final rawAmtStr = _amountCtrl.text.trim();
      final amtNum = double.tryParse(rawAmtStr) ?? 0.0;
      final negAmtStr = amtNum > 0 ? '-${amtNum.toStringAsFixed(2)}' : rawAmtStr;

      final body = {
        'type': '91',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'name': supplierIdToSave,
        'date': _fmt(_date),
        'total': negAmtStr,
        'amount': negAmtStr,
        'pay_type': _payType,
        'pay_acc': _payAccount,
        'remark': _remarksCtrl.text.trim(),
        'd_date': _fmt(_chequeDate),
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final insertedId = resJson['id']?.toString() ?? '';
          final sno = resJson['sno']?.toString() ?? '';

          // Get label for display in newly added record
          final payTypeLabel = _payTypeValueToLabel[_payType] ?? _payType;
          final payAccLabel = _accountMap[_payAccount] ?? _payAccount;

          final newRecord = ReceiptRecord(
            id: int.tryParse(insertedId) ?? (_receipts.length + 1),
            receiptNo: 'PAYMENT-${sno.isNotEmpty ? sno : insertedId}',
            supplierId: supplierIdToSave,
            supplierName: supplierNameForRecord,
            payType: payTypeLabel,
            payAccount: payAccLabel,
            date: _fmt(_date),
            chequeDate: _fmt(_chequeDate),
            amount: double.tryParse(_amountCtrl.text) ?? 0,
            balance: _computedRemainingBalance,
            remarks: _remarksCtrl.text.trim(),
          );

          setState(() {
            _receipts.insert(0, newRecord);
            _receiptCounter++;
            _nameCtrl.clear();
            _amountCtrl.clear();
            _balanceCtrl.clear();
            _remarksCtrl.clear();
            _payType = _payTypes.isNotEmpty ? _payTypes.first.value : '';
            _payAccount = _accounts.isNotEmpty ? _accounts.first.id : '';
            _date = DateTime.now();
            _chequeDate = DateTime.now();
            _nameError = false;
            _amountError = false;
            _tab = 1;
            _selectedSupplier = null;
            _searchedSuppliers = [];
          });

          _fetchReceipts();

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Payment saved successfully'),
              backgroundColor: AppColors.green,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          _showErrorSnackBar(resJson['message']?.toString() ?? 'Save failed');
        }
      } else {
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackBar('Network error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openDetail(ReceiptRecord r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReceiptDetailSheet(record: r),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  COMMON WIDGETS
  // ─────────────────────────────────────────────────────────────────────────

  Widget _lbl(String t) => Padding(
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
        bool hasError = false,
        VoidCallback? onChange,
        FocusNode? focusNode,
      }) => TextField(
    controller: c,
    keyboardType: kb,
    focusNode: focusNode,
    onChanged: onChange != null ? (_) => onChange() : null,
    style: TextStyle(
      fontSize: 13.5,
      color: hasError ? AppColors.red : AppColors.textDark,
    ),
    decoration: _dec(hint, hasError: hasError),
  );

  Widget _ddDynamic(String val, List<MapEntry<String, String>> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val.isNotEmpty && opts.any((e) => e.key == val) ? val : (opts.isNotEmpty ? opts.first.key : null),
        onChanged: fn,
        isExpanded: true,
        dropdownColor: Colors.white,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: AppColors.textMid,
        ),
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(''),
        items: opts
            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
            .toList(),
      );

  Widget _dateFld(DateTime dt, bool isCheque) => GestureDetector(
    onTap: () => _pickDate(isCheque),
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

  // ─────────────────────────────────────────────────────────────────────────
  //  TAB BAR
  // ─────────────────────────────────────────────────────────────────────────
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
              onTap: () => setState(() => _tab = 1),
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
                    color: _tab == 1 ? AppColors.primaryLight : AppColors.border,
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
                    color: _tab == 0 ? AppColors.primaryLight : AppColors.border,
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

  // ─────────────────────────────────────────────────────────────────────────
  //  RECEIPT NUMBER ROW
  // ─────────────────────────────────────────────────────────────────────────
  Widget _receiptNumberRow() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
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
                  Icons.receipt_rounded,
                  size: sw * 0.035,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: sw * 0.015),
                Text(
                  'Receipt No: ',
                  style: TextStyle(
                    fontSize: sw * 0.031,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _receiptLabel,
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

  // ─────────────────────────────────────────────────────────────────────────
  //  ADD NEW BODY
  // ─────────────────────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Date | Balance
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Date'), _dateFld(_date, false)],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Balance'),
                    _tf(
                      _balanceCtrl,
                      'Balance',
                      kb: TextInputType.number,
                      onChange: () => setState(() {}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Name — full width
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _lbl('Supplier Name *'),
                  _tf(
                    _nameCtrl,
                    'Supplier Name',
                    focusNode: _nameFocusNode,
                    hasError: _nameError,
                    onChange: () {
                      setState(() {
                        _nameError = false;
                        _selectedSupplier = null;
                      });
                      _searchSuppliers(_nameCtrl.text);
                    },
                  ),
                  if (_searchingSuppliers)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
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
                    ),
                  if (_searchedSuppliers.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        itemCount: _searchedSuppliers.length,
                        separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final s = _searchedSuppliers[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              s.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                            subtitle: s.mobile.isNotEmpty
                                ? Text(
                              s.mobile,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMid,
                              ),
                            )
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedSupplier = s;
                                _nameCtrl.text = s.name;
                                _searchedSuppliers = [];
                              });
                              _fetchBalance();
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Amount — full width
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _lbl('Amount *'),
                  _tf(
                    _amountCtrl,
                    'Amount',
                    kb: TextInputType.number,
                    hasError: _amountError,
                    onChange: () => setState(() => _amountError = false),
                  ),
                  if (_balanceCtrl.text.isNotEmpty || _amountCtrl.text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Remaining Balance:',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMid,
                          ),
                        ),
                        Text(
                          '\u20B9 ${_computedRemainingBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _computedRemainingBalance < 0
                                ? AppColors.red
                                : AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Pay Type'),
                    // NEW: Dynamic dropdown from type:71 API using "value" as key, "label" as display
                    _ddDynamic(
                      _payType,
                      _payTypes.map((e) => MapEntry(e.value, e.label)).toList(),
                          (v) => setState(() => _payType = v!),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Pay Account'),
                    _ddDynamic(
                      _payAccount,
                      _accounts.map((e) => MapEntry(e.id, e.name)).toList(),
                          (v) => setState(() => _payAccount = v!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Row 4: Remarks | Cheque Date
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Remarks'), _tf(_remarksCtrl, 'Remarks')],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_lbl('Cheque Date'), _dateFld(_chequeDate, true)],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Save button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Text(
              'Save Payment',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ),
  );

  // ─────────────────────────────────────────────────────────────────────────
  //  VIEW LIST BODY
  // ─────────────────────────────────────────────────────────────────────────
  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final list = _filtered;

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
                      hintText: 'Search name, receipt no, pay type...',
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
                      _fetchReceipts();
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
                      _fetchReceipts();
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
          child: Row(
            children: [
              Text(
                '${list.length} receipt${list.length == 1 ? '' : 's'}',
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
          child: _isListLoading
              ? const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryLight,
            ),
          )
              : list.isEmpty
              ? Center(
            child: Text(
              'No receipts found',
              style: TextStyle(
                fontSize: sw * 0.034,
                color: AppColors.textLight,
              ),
            ),
          )
              : RefreshIndicator(
            onRefresh: _fetchReceipts,
            color: AppColors.primaryLight,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                sw * 0.035,
                sh * 0.015,
                sw * 0.035,
                sh * 0.020,
              ),
              itemCount: list.length,
              separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
              itemBuilder: (_, i) => _ReceiptCard(
                record: list[i],
                onTap: () => _openDetail(list[i]),
                onViewDetails: () => _openDetail(list[i]),
              ),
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
            if (_tab == 0) _receiptNumberRow(),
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

// =============================================================================
//  RECEIPT CARD
// =============================================================================
class _ReceiptCard extends StatelessWidget {
  final ReceiptRecord record;
  final VoidCallback onTap;
  final VoidCallback onViewDetails;

  const _ReceiptCard({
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
      Color(0xFF17A2B8),
    ];
    return colors[(record.id - 1) % colors.length];
  }

  String _fmtAmt(double amt) {
    final parts = amt.abs().toStringAsFixed(0).split('.');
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
                // Left Accent bar
                Container(
                  width: sw * 0.012,
                  color: _barColor,
                ),
                // Left Side Content
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sw * 0.030, vertical: sh * 0.016),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Supplier Name
                        Text(
                          record.supplierName,
                          style: TextStyle(
                            fontSize: sw * 0.034,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: sh * 0.005),
                        // Badges Row: Receipt No & Account Name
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
                                record.receiptNo,
                                style: TextStyle(
                                  fontSize: sw * 0.028,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryLight,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            if (record.payAccount.isNotEmpty)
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
                                  record.payAccount,
                                  style: TextStyle(
                                    fontSize: sw * 0.026,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.cyan,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: sh * 0.005),
                        // Sub-Info Row: Pay Type & Date
                        Wrap(
                          spacing: sw * 0.012,
                          children: [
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
                                record.payType,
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
                // Right Side Content
                Padding(
                  padding: EdgeInsets.only(right: sw * 0.030),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _fmtAmt(record.amount),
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
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(sw * 0.012),
                          border: Border.all(
                            color: AppColors.green.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          'Paid',
                          style: TextStyle(
                            fontSize: sw * 0.026,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green,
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
                          SizedBox(width: sw * 0.002),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: sw * 0.032,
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

// =============================================================================
//  RECEIPT DETAIL SHEET
// =============================================================================
class _ReceiptDetailSheet extends StatefulWidget {
  final ReceiptRecord record;
  const _ReceiptDetailSheet({required this.record});

  @override
  State<_ReceiptDetailSheet> createState() => _ReceiptDetailSheetState();
}

class _ReceiptDetailSheetState extends State<_ReceiptDetailSheet> {
  double? _liveBalance;
  bool _loadingBalance = true;

  @override
  void initState() {
    super.initState();
    _fetchLiveBalance();
  }

  Future<void> _fetchLiveBalance() async {
    final nameStr = widget.record.supplierId;
    if (nameStr.isEmpty) {
      setState(() {
        _liveBalance = widget.record.balance;
        _loadingBalance = false;
      });
      return;
    }

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '5';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '67';
      final ln = session['ln']?.toString() ?? '45';

      final body = {
        'type': '90',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'name': nameStr,
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final totalAmount = resJson['total_amount'];
          if (totalAmount != null) {
            setState(() {
              _liveBalance = double.tryParse(totalAmount.toString());
              _loadingBalance = false;
            });
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching live balance in details: $e');
    }
    setState(() {
      _liveBalance = widget.record.balance;
      _loadingBalance = false;
    });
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

  String _fmtAmt(double amt) {
    final parts = amt.abs().toStringAsFixed(2).split('.');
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
      Color(0xFF185FA5),
      Color(0xFF3B6D11),
      Color(0xFF534AB7),
      Color(0xFFA0522D),
      Color(0xFF17A2B8),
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
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.record.supplierName,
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
                            widget.record.receiptNo,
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
                          'Rs. ${_fmtAmt(widget.record.amount)}',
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
                            widget.record.payType,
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
              _infoRow('Receipt No', widget.record.receiptNo, accent: true),
              _infoRow('Supplier Name', widget.record.supplierName),
              _infoRow('Date', widget.record.date, accent: true),
              if (widget.record.remarks.isNotEmpty)
                _infoRow('Remarks', widget.record.remarks),
            ]),
            _sectionLabel('PAYMENT DETAILS'),
            _infoBox([
              _infoRow('Pay Type', widget.record.payType, accent: true),
              _infoRow('Pay Account', widget.record.payAccount),
              _infoRow('Cheque Date', widget.record.chequeDate),
            ]),
            _sectionLabel('AMOUNT'),
            _infoBox([
            _infoRow('Balance', _loadingBalance ? 'Loading...' : 'Rs. ${_fmtAmt(_liveBalance ?? 0.0)}'),
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Amount Received',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMid,
                    ),
                  ),
                  Text(
                    'Rs. ${_fmtAmt(widget.record.amount)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
            ),
        ),
            ]),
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Downloading ${widget.record.receiptNo}...'),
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Sharing ${widget.record.receiptNo}...'),
                            ),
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
