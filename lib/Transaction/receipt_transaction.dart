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

class ReceiptRecord {
  final int id;
  final String receiptNo;
  final String customerId;
  final String customerName;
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
    required this.customerId,
    required this.customerName,
    required this.payType,
    required this.payAccount,
    required this.date,
    required this.chequeDate,
    required this.amount,
    required this.balance,
    this.remarks = '',
  });
}

class _CustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String address;

  const _CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
  });

  factory _CustomerModel.fromJson(Map<String, dynamic> json) => _CustomerModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString().trim() ?? '',
    mobile: (json['mobile'] ?? json['phone'] ?? '').toString(),
    address: (json['address'] ?? '').toString().trim(),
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

class _PayTypeModel {
  final String id;
  final String value;
  final String label;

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

class _PendingBillModel {
  final String id;
  final String sno;
  final String cusId;
  final String name;
  final String date;
  final String billId;
  final double originalAmount;
  final double paidSum;
  final double amount;
  final double leftToAllocate;
  double thisAllocation;
  final String dateFormatted;
  final TextEditingController controller;

  _PendingBillModel({
    required this.id,
    required this.sno,
    required this.cusId,
    required this.name,
    required this.date,
    required this.billId,
    required this.originalAmount,
    required this.paidSum,
    required this.amount,
    required this.leftToAllocate,
    required this.thisAllocation,
    required this.dateFormatted,
  }) : controller = TextEditingController(text: thisAllocation > 0 ? thisAllocation.toStringAsFixed(2) : '');

  factory _PendingBillModel.fromJson(Map<String, dynamic> json) => _PendingBillModel(
    id: json['id']?.toString() ?? '',
    sno: json['sno']?.toString() ?? '',
    cusId: json['cus_id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    date: json['date']?.toString() ?? '',
    billId: json['bill_id']?.toString() ?? '',
    originalAmount: double.tryParse(json['original_amount']?.toString() ?? '0') ?? 0.0,
    paidSum: double.tryParse(json['paid_sum']?.toString() ?? '0') ?? 0.0,
    amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
    leftToAllocate: double.tryParse(json['left_to_allocate']?.toString() ?? json['left_toallocate']?.toString() ?? '0') ?? 0.0,
    thisAllocation: double.tryParse(json['this_allocation']?.toString() ?? '0') ?? 0.0,
    dateFormatted: json['date_formatted']?.toString() ?? '',
  );
}


// ─────────────────────────────────────────────
//  RECEIPT TRANSACTION PAGE
// ─────────────────────────────────────────────

class ReceiptTransactionPage extends StatefulWidget {
  const ReceiptTransactionPage({super.key});

  @override
  State<ReceiptTransactionPage> createState() => _ReceiptTransactionPageState();
}

class _ReceiptTransactionPageState extends State<ReceiptTransactionPage> {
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
  bool _isListLoading = false;

  // ── Form state ────────────────────────────────────────────────────────────
  DateTime _date = DateTime.now();
  DateTime _chequeDate = DateTime.now();
  String _payType = '';
  String _payAccount = '';

  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  bool _nameError = false;
  bool _amountError = false;

  final FocusNode _nameFocusNode = FocusNode();

  // ── List / search ─────────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  String _query = '';

  // ── Lookups and API State ──────────────────────────────────────────────────
  List<_CustomerModel> _searchedCustomers = [];
  bool _searchingCustomers = false;
  _CustomerModel? _selectedCustomer;

  List<_PendingBillModel> _pendingBills = [];

  Map<String, String> _ledgerMap = {};
  Map<String, String> _accountMap = {};
  List<_AccountModel> _accounts = [];

  List<_PayTypeModel> _payTypes = [];
  Map<String, String> _payTypeValueToLabel = {};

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
              r.customerName.toLowerCase().contains(q) ||
              r.receiptNo.toLowerCase().contains(q) ||
              r.payType.toLowerCase().contains(q) ||
              r.payAccount.toLowerCase().contains(q) ||
              r.remarks.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _nameFocusNode.addListener(_onNameFocusChange);
    _amountCtrl.addListener(_autoAllocate);
    _fetchLookupData().then((_) => _fetchReceipts());
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_onNameFocusChange);
    _nameFocusNode.dispose();
    _amountCtrl.removeListener(_autoAllocate);
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _balanceCtrl.dispose();
    _remarksCtrl.dispose();
    _searchCtrl.dispose();
    for (var b in _pendingBills) {
      b.controller.dispose();
    }
    super.dispose();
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

  // ── API Fetch Lookups ──────────────────────────────────────────────────────
  Future<void> _fetchLookupData() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      // 1. Fetch Ledgers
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
          'select': 'id,name',
        },
      );

      if (ledgerRes.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(ledgerRes.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final Map<String, String> ledgerMap = {};
          for (var item in data) {
            final idVal = item['id']?.toString() ?? '';
            final nameVal = item['name']?.toString().trim() ?? '';
            if (idVal.isNotEmpty && nameVal.isNotEmpty) {
              ledgerMap[idVal] = nameVal;
            }
          }
          setState(() {
            _ledgerMap = ledgerMap;
          });
        }
      }

      // 2. Fetch Accounts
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

      // 3. Fetch Pay Types (type 71)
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
            _payType = payTypes.isNotEmpty ? payTypes.first.value : '';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching lookup data: $e');
    }
  }

  // ── Fetch Saved Receipts ───────────────────────────────────────────────────
  Future<void> _fetchReceipts() async {
    setState(() => _isListLoading = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '77',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'form': 'sm_main_form_66',
          'select': '*',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final data = resJson['data'];
          if (data is List) {
            final List<ReceiptRecord> loaded = [];
            for (var item in data) {
              final idVal = int.tryParse(item['id']?.toString() ?? '') ?? 0;
              final nameVal = item['name']?.toString() ?? '';
              final dateVal = item['date']?.toString() ?? '';
              final totalVal = double.tryParse(item['total']?.toString() ?? '') ?? 0.0;
              final payTypeVal = item['pay_type']?.toString() ?? '';
              final payAccVal = item['pay_acc']?.toString() ?? '';
              final remarkVal = item['remark']?.toString() ?? '';
              final snoVal = item['sno']?.toString() ?? '';
              final dDateVal = item['d_date']?.toString() ?? '';

              final customerName = _ledgerMap[nameVal] ?? nameVal;
              final payTypeLabel = _payTypeValueToLabel[payTypeVal] ?? payTypeVal;
              final payAccLabel = _accountMap[payAccVal] ?? payAccVal;

              loaded.add(ReceiptRecord(
                id: idVal,
                receiptNo: snoVal.isNotEmpty ? 'RECEIPT-$snoVal' : 'RECEIPT-$idVal',
                customerId: nameVal,
                customerName: customerName,
                payType: payTypeLabel,
                payAccount: payAccLabel,
                date: dateVal,
                chequeDate: dDateVal.isNotEmpty ? dDateVal : dateVal,
                amount: totalVal,
                balance: 0,
                remarks: remarkVal,
              ));
            }
            setState(() {
              _receipts = loaded;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching receipts: $e');
    } finally {
      setState(() => _isListLoading = false);
    }
  }

  // ── Customer Search (Autocomplete) ─────────────────────────────────────────
  Future<void> _searchCustomers(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _searchedCustomers = [];
        _searchingCustomers = false;
      });
      return;
    }
    setState(() => _searchingCustomers = true);

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '56',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'search': q,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List list = json['data'] ?? [];
          setState(() {
            _searchedCustomers = list.map((e) => _CustomerModel.fromJson(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error searching customers: $e');
    } finally {
      setState(() => _searchingCustomers = false);
    }
  }

  void _onNameFocusChange() {
    if (!_nameFocusNode.hasFocus) {
      _fetchPendingBills();
    }
  }

  String _resolveLedgerId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    if (int.tryParse(trimmed) != null) return trimmed;
    for (var entry in _ledgerMap.entries) {
      if (entry.value.toLowerCase() == trimmed.toLowerCase()) {
        return entry.key;
      }
    }
    return trimmed;
  }

  // ── Fetch Overall Customer Balance ──────────────────────────────────────────
  Future<void> _fetchBalance() async {
    final rawName = _selectedCustomer != null ? _selectedCustomer!.id : _nameCtrl.text.trim();
    final nameStr = _resolveLedgerId(rawName);
    if (nameStr.isEmpty) return;

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '90',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'name': nameStr,
        },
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
      debugPrint('Error fetching customer balance: $e');
    }
  }

  // ── Fetch Pending Bills (type 92) ──────────────────────────────────────────
  Future<void> _fetchPendingBills() async {
    final nameStr = _selectedCustomer != null ? _selectedCustomer!.name : _nameCtrl.text.trim();
    if (nameStr.isEmpty) return;

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '92',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'search': nameStr,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_PendingBillModel> bills = [];
          double totalLeftToAllocate = 0.0;
          for (var item in data) {
            final bill = _PendingBillModel.fromJson(item);
            bills.add(bill);
            totalLeftToAllocate += bill.leftToAllocate;
          }
          setState(() {
            for (var old in _pendingBills) {
              old.controller.dispose();
            }
            _pendingBills = bills;
            if (bills.isNotEmpty) {
              _balanceCtrl.text = totalLeftToAllocate.toStringAsFixed(2);
            }
          });
          _autoAllocate();
          
          if (bills.isEmpty) {
            await _fetchBalance();
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching pending bills: $e');
    }
  }

  // ── Automatic and Manual Allocation ────────────────────────────────────────
  void _autoAllocate() {
    final text = _amountCtrl.text.trim();
    double totalToAllocate = double.tryParse(text) ?? 0.0;
    for (var bill in _pendingBills) {
      if (totalToAllocate <= 0) {
        bill.thisAllocation = 0.0;
      } else if (totalToAllocate >= bill.leftToAllocate) {
        bill.thisAllocation = bill.leftToAllocate;
        totalToAllocate -= bill.leftToAllocate;
      } else {
        bill.thisAllocation = totalToAllocate;
        totalToAllocate = 0.0;
      }
      bill.controller.text = bill.thisAllocation > 0 ? bill.thisAllocation.toStringAsFixed(2) : '';
    }
    setState(() {});
  }

  void _onAllocationChanged(_PendingBillModel bill, String val) {
    final parsedVal = double.tryParse(val) ?? 0.0;
    bill.thisAllocation = parsedVal > bill.leftToAllocate ? bill.leftToAllocate : parsedVal;

    if (parsedVal > bill.leftToAllocate) {
      bill.controller.text = bill.leftToAllocate.toStringAsFixed(2);
    }

    double sum = 0.0;
    for (var b in _pendingBills) {
      sum += b.thisAllocation;
    }

    _amountCtrl.removeListener(_autoAllocate);
    _amountCtrl.text = sum > 0 ? sum.toStringAsFixed(2) : '';
    _amountCtrl.addListener(_autoAllocate);
    setState(() {});
  }

  double get _computedRemainingBalance {
    final initialBal = double.tryParse(_balanceCtrl.text) ?? 0.0;
    final amt = double.tryParse(_amountCtrl.text) ?? 0.0;
    return initialBal - amt;
  }

  // ── Save Receipt ───────────────────────────────────────────────────────────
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
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      // Build data allocations list
      final List<Map<String, dynamic>> allocations = [];
      for (var bill in _pendingBills) {
        if (bill.thisAllocation > 0) {
          allocations.add({
            'sid': bill.id,
            'total': bill.amount,
            'amount': bill.thisAllocation,
          });
        }
      }

      final resolvedLedgerId = _resolveLedgerId(_selectedCustomer != null ? _selectedCustomer!.id : _nameCtrl.text.trim());

      final body = {
        'type': '93',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'date': _fmt(_date),
        'name': resolvedLedgerId,
        'total': _amountCtrl.text.trim(),
        'pay_acc': _payAccount,
        'pay_type': _payType,
        'rec_type': '1',
        'remark': _remarksCtrl.text.trim(),
        'data': jsonEncode(allocations),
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

          final payTypeLabel = _payTypeValueToLabel[_payType] ?? _payType;
          final payAccLabel = _accountMap[_payAccount] ?? _payAccount;

          final newRecord = ReceiptRecord(
            id: int.tryParse(insertedId) ?? (_receipts.length + 1),
            receiptNo: 'RECEIPT-$insertedId',
            customerId: resolvedLedgerId,
            customerName: _nameCtrl.text.trim(),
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
            _selectedCustomer = null;
            _searchedCustomers = [];
            for (var b in _pendingBills) {
              b.controller.dispose();
            }
            _pendingBills = [];
          });

          _fetchReceipts();

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Receipt Saved Successfully'),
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

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val,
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
            .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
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
          // VIEW LIST — left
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
          // ADD NEW — right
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
              // Name — full width with Autocomplete Search
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _lbl('Name *'),
                      if (_selectedCustomer != null)
                        Text(
                          'ID: ${_selectedCustomer!.id}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  _tf(
                    _nameCtrl,
                    'Customer Name',
                    focusNode: _nameFocusNode,
                    hasError: _nameError,
                    onChange: () {
                      setState(() {
                        _nameError = false;
                        _selectedCustomer = null;
                      });
                      _searchCustomers(_nameCtrl.text);
                    },
                  ),
                  if (_searchingCustomers)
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
                  if (_searchedCustomers.isNotEmpty)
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
                        itemCount: _searchedCustomers.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final c = _searchedCustomers[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              c.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                            subtitle: c.mobile.isNotEmpty
                                ? Text(
                                    c.mobile,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textMid,
                                    ),
                                  )
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedCustomer = c;
                                _nameCtrl.text = c.name;
                                _searchedCustomers = [];
                              });
                              _fetchPendingBills();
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
              // Row 3: Pay Type | Pay Account
              _row2(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _lbl('Pay Type'),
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
        
        // Outstanding Pending Bills Section
        if (_pendingBills.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'PENDING BILLS (AUTO-ALLOCATED)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _pendingBills.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final bill = _pendingBills[index];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.billId,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Date: ${bill.dateFormatted}  •  Due: Rs. ${bill.leftToAllocate.toStringAsFixed(1)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 100,
                      height: 38,
                      child: TextField(
                        controller: bill.controller,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryLight,
                        ),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          filled: true,
                          fillColor: AppColors.bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.2),
                          ),
                        ),
                        onChanged: (val) => _onAllocationChanged(bill, val),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        const SizedBox(height: 16),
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
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Save Receipt',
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
        // Search bar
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
        // Count row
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
          child: list.isEmpty
              ? Center(
                  child: Text(
                    'No receipts found',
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

    final fontName = sw * 0.034;
    final fontBadge = sw * 0.026;
    final fontAmt = sw * 0.036;
    final radius = sw * 0.030;
    final radiusSm = sw * 0.012;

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
                // Left color bar
                Container(
                  width: sw * 0.012,
                  color: _barColor,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: sh * 0.014,
                      bottom: sh * 0.014,
                      left: sw * 0.030,
                      right: sw * 0.030,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row 1: Customer name + receipt badge | Amount
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                record.customerName,
                                style: TextStyle(
                                  fontSize: fontName,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: sw * 0.015),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: sw * 0.016,
                                vertical: sw * 0.005,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(radiusSm),
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.18),
                                ),
                              ),
                              child: Text(
                                record.receiptNo,
                                style: TextStyle(
                                  fontSize: fontBadge,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryLight,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _fmtAmt(record.amount),
                              style: TextStyle(
                                fontSize: fontAmt,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: sh * 0.007),
                        // Row 2: Pay Type • Date | View Details
                        Row(
                          children: [
                            Text(
                              '${record.payType}  •  ${record.date}',
                              style: TextStyle(
                                fontSize: fontBadge,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMid,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: onViewDetails,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View Details',
                                    style: TextStyle(
                                      fontSize: fontBadge + sw * 0.002,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryLight,
                                    ),
                                  ),
                                  SizedBox(width: sw * 0.004),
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
    final nameStr = widget.record.customerName;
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
      final uid = session['uid']?.toString() ?? '2';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '92',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'ln': ln,
          'lt': lt,
          'search': nameStr,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          double totalLeftToAllocate = 0.0;
          for (var item in data) {
            final double leftToAllocate = double.tryParse(item['left_to_allocate']?.toString() ?? item['left_toallocate']?.toString() ?? '0') ?? 0.0;
            totalLeftToAllocate += leftToAllocate;
          }
          final double openingBalance = double.tryParse(resJson['openingbalance']?.toString() ?? '0') ?? 0.0;
          setState(() {
            _liveBalance = totalLeftToAllocate + openingBalance;
            _loadingBalance = false;
          });
          return;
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
            // Blue header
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
                                widget.record.customerName,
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
                  _sectionLabel('CUSTOMER DETAILS'),
                  _infoBox([
                    _infoRow('Receipt No', widget.record.receiptNo, accent: true),
                    _infoRow('Customer Name', widget.record.customerName),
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
                    _infoRow(
                      'Balance',
                      _loadingBalance ? 'Loading...' : 'Rs. ${_fmtAmt(_liveBalance ?? 0.0)}',
                    ),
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
                              content: Text(
                                'Downloading ${widget.record.receiptNo}...',
                              ),
                              backgroundColor: AppColors.primaryLight,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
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
                              backgroundColor: AppColors.green,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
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

