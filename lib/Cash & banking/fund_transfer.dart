import 'dart:convert';
import '../Services/http_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:trade_soft/shared_preference.dart';

// ── Account Model ─────────────────────────────────────────────────────────────
class AccountOption {
  final int id;
  final String name;

  const AccountOption({required this.id, required this.name});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountOption &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ── Fund Transfer Provider ────────────────────────────────────────────────────
class FundTransferProvider extends ChangeNotifier {
  static const String _baseUrl =
      'https://tradesoft.co.in/api/mobile/index.php';

  // ── Save state ──
  bool _isSaving = false;
  String? _saveError;
  bool _saveSuccess = false;

  bool get isSaving => _isSaving;
  String? get saveError => _saveError;
  bool get saveSuccess => _saveSuccess;

  void resetSaveState() {
    _isSaving = false;
    _saveError = null;
    _saveSuccess = false;
    notifyListeners();
  }

  // ── Dynamic account options ──
  List<AccountOption> _accountOptions = const [
    AccountOption(id: 5, name: 'Cash Account'),
    AccountOption(id: 6, name: 'Bank Account - SBI'),
    AccountOption(id: 7, name: 'Bank Account - HDFC'),
    AccountOption(id: 8, name: 'Petty Cash'),
    AccountOption(id: 9, name: 'Savings Account'),
  ];
  List<AccountOption> get accountOptions => _accountOptions;

  bool _isLoadingAccounts = false;
  bool get isLoadingAccounts => _isLoadingAccounts;

  Future<void> fetchAccountOptions() async {
    _isLoadingAccounts = true;
    notifyListeners();
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final body = {
        'type': '59',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<AccountOption> fetched = [];
          final Set<int> seenIds = {};
          for (final item in data) {
            final map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;
            final name = map['name']?.toString() ?? '';
            if (id != 0 && name.isNotEmpty && seenIds.add(id)) {
              fetched.add(AccountOption(id: id, name: name));
            }
          }
          if (fetched.isNotEmpty) {
            _accountOptions = fetched;
          }
        }
      }
    } catch (e) {
      debugPrint('FETCH ACCOUNTS ERROR: $e');
    } finally {
      _isLoadingAccounts = false;
      notifyListeners();
    }
  }

  // ── Dynamic records ──
  List<FundTransferRecord> _records = [];
  List<FundTransferRecord> get records => _records;

  bool _isLoadingRecords = false;
  bool get isLoadingRecords => _isLoadingRecords;

  Future<void> fetchFundTransfers() async {
    _isLoadingRecords = true;
    notifyListeners();
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final body = {
        'type': '85',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<FundTransferRecord> fetched = [];
          for (final item in data) {
            final map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;
            
            final fromAccount = map['from_acc']?.toString() ?? '—';
            final toAccount = map['to_acc']?.toString() ?? '—';

            final dateRaw = map['date']?.toString() ?? '';
            String dateFmt = dateRaw;
            if (dateRaw.isNotEmpty) {
              try {
                final parts = dateRaw.split('-');
                if (parts.length == 3) {
                  dateFmt = '${parts[2]}-${parts[1]}-${parts[0]}';
                }
              } catch (_) {}
            }

            fetched.add(
              FundTransferRecord(
                id: id,
                refNo: 'FT-${id.toString().padLeft(3, '0')}',
                date: dateFmt,
                fromAccount: fromAccount,
                toAccount: toAccount,
                reference: map['refr']?.toString() ?? '',
                amount: double.tryParse(map['amount']?.toString() ?? '') ?? 0.0,
              ),
            );
          }
          _records = fetched;
        }
      }
    } catch (e) {
      debugPrint('FETCH FUND TRANSFERS ERROR: $e');
    } finally {
      _isLoadingRecords = false;
      notifyListeners();
    }
  }

  // ── Save Fund Transfer ────────────────────────────────────────────────────
  void deleteFundTransfer(int id) {
    _records.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  void updateFundTransfer({
    required int id,
    required String date,
    required String fromAccount,
    required String toAccount,
    required double amount,
    required String reference,
  }) {
    final idx = _records.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _records[idx] = FundTransferRecord(
        id: id,
        refNo: _records[idx].refNo,
        date: date,
        fromAccount: fromAccount,
        toAccount: toAccount,
        amount: amount,
        reference: reference,
      );
      notifyListeners();
    }
  }

  Future<bool> saveFundTransfer({
    required int cid,
    required int uid,
    required String date,     // format: YYYY-MM-DD
    required int fromAccId,
    required int toAccId,
    required double amount,
    required String reference,
    int lt = 123,
    int ln = 123,
    String deviceId = '123',
  }) async {
    _isSaving = true;
    _saveError = null;
    _saveSuccess = false;
    notifyListeners();

    try {
      final body = {
        'type': '100',
        'cid': cid.toString(),
        'lt': lt.toString(),
        'ln': ln.toString(),
        'device_id': deviceId,
        'uid': uid.toString(),
        'date': date,
        'from_acc': fromAccId.toString(),
        'to_acc': toAccId.toString(),
        'amount': amount.toString(),
        'refr': reference,
      };

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      if (response.statusCode == 200) {
        // Handle concatenated JSON (multiple JSON objects in response)
        final raw = response.body.trim();
        final firstJson = _parseFirstJson(raw);
        final json = jsonDecode(firstJson) as Map<String, dynamic>;

        if (json['error'] == false || json['error'] == 'false') {
          _saveSuccess = true;
          _isSaving = false;
          notifyListeners();
          return true;
        } else {
          _saveError = json['message']?.toString() ?? 'Insert failed';
        }
      } else {
        _saveError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _saveError = 'Network error: $e';
    }

    _isSaving = false;
    notifyListeners();
    return false;
  }


  // ── Parse first valid JSON from potentially concatenated response ──────────
  String _parseFirstJson(String raw) {
    int depth = 0;
    bool inString = false;
    bool escape = false;
    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (escape) {
        escape = false;
        continue;
      }
      if (ch == '\\' && inString) {
        escape = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '{') depth++;
      if (ch == '}') {
        depth--;
        if (depth == 0) return raw.substring(0, i + 1);
      }
    }
    return raw;
  }
}

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF0F4F8);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const cyan = Color(0xFF17A2B8);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
}

// ── Fund Transfer Record Model ────────────────────────────────────────────────
class FundTransferRecord {
  final int id;
  final String refNo;
  final String date;
  final String fromAccount;
  final String toAccount;
  final String reference;
  final double amount;

  const FundTransferRecord({
    required this.id,
    required this.refNo,
    required this.date,
    required this.fromAccount,
    required this.toAccount,
    required this.reference,
    required this.amount,
  });
}

// ══════════════════════════════════════════════════════════════════════════════
//  FUND TRANSFER PAGE
// ══════════════════════════════════════════════════════════════════════════════
class FundTransferPage extends StatefulWidget {
  const FundTransferPage({super.key});
  @override
  State<FundTransferPage> createState() => _FundTransferPageState();
}

class _FundTransferPageState extends State<FundTransferPage> {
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

  // 0 = VIEW LIST, 1 = ADD NEW
  int _tab = 0;
  FundTransferRecord? _editingRecord;

  final _formKey = GlobalKey<FormState>();

  // ── Form State ──
  DateTime _date = DateTime.now();
  AccountOption? _fromAccount;
  AccountOption? _toAccount;
  final _amountCtrl = TextEditingController();
  final _referenceCtrl = TextEditingController();

  // ── Search / Filter ──
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _showFilter = false;
  AccountOption? _filterFrom;
  AccountOption? _filterTo;

  // ── Ref counter ──
  int _refNo = 69;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<FundTransferProvider>(context, listen: false);
      provider.fetchAccountOptions().then((_) {
        provider.fetchFundTransfers();
      });
    });
  }

  List<FundTransferRecord> _filtered(List<FundTransferRecord> allRecords) {
    var list = allRecords.where((r) => _isDateInRange(r.date, _listFromDate, _listToDate)).toList();
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where(
            (r) =>
        r.fromAccount.toLowerCase().contains(q) ||
            r.toAccount.toLowerCase().contains(q) ||
            r.refNo.toLowerCase().contains(q) ||
            r.reference.toLowerCase().contains(q),
      )
          .toList();
    }
    if (_filterFrom != null) {
      list = list.where((r) => r.fromAccount == _filterFrom!.name).toList();
    }
    if (_filterTo != null) {
      list = list.where((r) => r.toAccount == _filterTo!.name).toList();
    }
    return list;
  }

  // ── Date formatters ──
  static String _fmtDisplay(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.year}';

  static String _fmtApi(DateTime d) =>
      '${d.year}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _amountCtrl.dispose();
    _referenceCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme:
          const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (p != null) setState(() => _date = p);
  }

  void _clearForm() {
    _amountCtrl.clear();
    _referenceCtrl.clear();
    setState(() {
      _fromAccount = null;
      _toAccount = null;
      _date = DateTime.now();
      _editingRecord = null;
    });
  }

  void _startEditTransfer(FundTransferRecord rec) {
    final provider = Provider.of<FundTransferProvider>(context, listen: false);
    
    final fromAcc = provider.accountOptions.firstWhere(
      (a) => a.name == rec.fromAccount,
      orElse: () => AccountOption(id: 0, name: rec.fromAccount),
    );
    final toAcc = provider.accountOptions.firstWhere(
      (a) => a.name == rec.toAccount,
      orElse: () => AccountOption(id: 0, name: rec.toAccount),
    );

    DateTime parsedDate;
    try {
      final parts = rec.date.split('-');
      if (parts.length == 3) {
        parsedDate = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      } else {
        parsedDate = DateTime.now();
      }
    } catch (_) {
      parsedDate = DateTime.now();
    }

    setState(() {
      _editingRecord = rec;
      _fromAccount = fromAcc;
      _toAccount = toAcc;
      _amountCtrl.text = rec.amount.toStringAsFixed(0);
      _referenceCtrl.text = rec.reference;
      _date = parsedDate;
      _tab = 1;
    });
  }

  void _showDeleteDialog(FundTransferRecord rec) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Transfer',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: const Text(
          'Are you sure you want to delete this fund transfer record?',
          style: TextStyle(color: AppColors.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              Provider.of<FundTransferProvider>(context, listen: false)
                  .deleteFundTransfer(rec.id);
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

  void _openDetail(FundTransferRecord rec) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FundTransferDetailSheet(
        record: rec,
        onEdit: () {
          Navigator.pop(context);
          _startEditTransfer(rec);
        },
        onDelete: () {
          Navigator.pop(context);
          _showDeleteDialog(rec);
        },
      ),
    );
  }

  // ── Save Fund Transfer via API ────────────────────────────────────────────
  Future<void> _saveFundTransfer() async {
    if (!_formKey.currentState!.validate()) return;

    final provider =
    Provider.of<FundTransferProvider>(context, listen: false);

    if (_editingRecord != null) {
      provider.updateFundTransfer(
        id: _editingRecord!.id,
        date: _fmtDisplay(_date),
        fromAccount: _fromAccount!.name,
        toAccount: _toAccount!.name,
        amount: double.tryParse(_amountCtrl.text.trim()) ?? 0,
        reference: _referenceCtrl.text.trim(),
      );

      setState(() {
        _tab = 0;
      });
      _clearForm();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Fund transfer updated successfully'),
            ],
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Read real session data
    final int cid = await SessionManager.getCid();
    final String uidStr = await SessionManager.getUid();
    final int uid = int.tryParse(uidStr) ?? 4;

    final String deviceId = await SessionManager.getDeviceId();
    final double lt = await SessionManager.getLt();
    final double ln = await SessionManager.getLn();

    final success = await provider.saveFundTransfer(
      cid: cid,
      uid: uid,
      date: _fmtApi(_date),
      fromAccId: _fromAccount!.id,
      toAccId: _toAccount!.id,
      amount: double.tryParse(_amountCtrl.text.trim()) ?? 0,
      reference: _referenceCtrl.text.trim(),
      deviceId: deviceId.isEmpty ? '123' : deviceId,
      lt: lt == 0.0 ? 123 : lt.toInt(),
      ln: ln == 0.0 ? 123 : ln.toInt(),
    );

    if (!mounted) return;

    if (success) {
      setState(() {
        _refNo++;
        _tab = 0;
      });
      _clearForm();
      provider.resetSaveState();
      provider.fetchFundTransfers(); // Refresh list after saving
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Fund transfer saved successfully'),
            ],
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      // Show error snackbar
      final errMsg = provider.saveError ?? 'Save failed. Try again.';
      provider.resetSaveState();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(errMsg)),
            ],
          ),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final fontField = sw * 0.033;
    final fontFieldH = sw * 0.033;
    final fontTabLbl = sw * 0.030;
    final fontTabIcon = sw * 0.038;
    final fontSaveBtn = sw * 0.035;
    final fontSaveBtnI = sw * 0.040;
    final fontDDArrow = sw * 0.040;
    final fontCompact = sw * 0.030;
    final fontPoLbl = sw * 0.031;
    final fontPoVal = sw * 0.033;
    final fontPoIcon = sw * 0.035;

    final padH = sw * 0.035;
    final padV = sh * 0.013;
    final gap = sw * 0.025;
    final gapSm = sw * 0.015;
    final gapRow = sh * 0.014;
    final radius = sw * 0.020;
    final radiusSm = sw * 0.012;
    final fieldPadH = sw * 0.030;
    final fieldPadV = sh * 0.013;

    // ── Field decoration ──
    InputDecoration dec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle:
      TextStyle(color: AppColors.textLight, fontSize: fontFieldH),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: Colors.white,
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
        }) =>
        TextFormField(
          controller: c,
          keyboardType: kb,
          readOnly: readOnly,
          onTap: onTap,
          validator: validator,
          style: TextStyle(fontSize: fontField, color: AppColors.textDark),
          decoration: dec(hint),
        );

    // ── Account Dropdown (uses AccountOption) ──
    Widget accDd(
        AccountOption? val,
        List<AccountOption> opts,
        String hint,
        ValueChanged<AccountOption?> fn, {
          String? Function(AccountOption?)? validator,
        }) =>
        DropdownButtonFormField<AccountOption>(
          value: val,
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
            style:
            TextStyle(color: AppColors.textLight, fontSize: fontFieldH),
          ),
          items: opts
              .map((e) =>
              DropdownMenuItem(value: e, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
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

    Widget dateTf() => TextFormField(
      controller: TextEditingController(text: _fmtDisplay(_date)),
      readOnly: true,
      onTap: _pickDate,
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: dec('DD-MM-YYYY').copyWith(
        suffixIcon: Icon(
          Icons.calendar_today_rounded,
          size: sw * 0.040,
          color: AppColors.textMid,
        ),
      ),
    );

    // ── Accent line ──
    Widget accentLine() => Container(
      height: sh * 0.004,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, AppColors.cyan],
        ),
      ),
    );

    // ── Ref No Badge ──
    Widget refNoBadge() => Padding(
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
              border:
              Border.all(color: AppColors.primary.withOpacity(0.15)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.compare_arrows_rounded,
                  size: fontPoIcon,
                  color: AppColors.primaryLight,
                ),
                SizedBox(width: gapSm),
                Text(
                  'Fund Transfer No: ',
                  style: TextStyle(
                    fontSize: fontPoLbl,
                    color: AppColors.textMid,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _editingRecord != null ? _editingRecord!.refNo : 'FUND_TRANSFER-$_refNo',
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

    // ── 2-segment tab bar ──
    Widget toggleTabBar() => Padding(
      padding:
      EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      child: Row(
        children: [
          // VIEW LIST
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _tab = 0;
                _showFilter = false;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 0
                      ? AppColors.primaryLight
                      : Colors.white,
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
                      color: _tab == 0
                          ? Colors.white
                          : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      'VIEW LIST',
                      style: TextStyle(
                        fontSize: fontTabLbl,
                        fontWeight: FontWeight.w700,
                        color: _tab == 0
                            ? Colors.white
                            : AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ADD NEW
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _tab = 1;
                _showFilter = false;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1
                      ? AppColors.primaryLight
                      : Colors.white,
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
                      color: _tab == 1
                          ? Colors.white
                          : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      _editingRecord != null ? 'EDIT TRANSFER' : 'ADD NEW',
                      style: TextStyle(
                        fontSize: fontTabLbl,
                        fontWeight: FontWeight.w700,
                        color: _tab == 1
                            ? Colors.white
                            : AppColors.textMid,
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

    // ── Filter Panel ──
    Widget filterPanel() {
      final provider = Provider.of<FundTransferProvider>(context);
      final accounts = provider.accountOptions;
      return AnimatedCrossFade(
        duration: const Duration(milliseconds: 200),
        crossFadeState: _showFilter
            ? CrossFadeState.showSecond
            : CrossFadeState.showFirst,
        firstChild: const SizedBox.shrink(),
        secondChild: Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
              padH, sh * 0.012, padH, sh * 0.016),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(height: 1, color: AppColors.border),
              SizedBox(height: sh * 0.012),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('From Account'),
                        DropdownButtonFormField<AccountOption>(
                          value: _filterFrom,
                          onChanged: (v) =>
                              setState(() => _filterFrom = v),
                          isExpanded: true,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: fontDDArrow,
                            color: AppColors.textMid,
                          ),
                          style: TextStyle(
                            fontSize: fontField,
                            color: AppColors.textDark,
                          ),
                          decoration: dec('All'),
                          hint: Text(
                            'All',
                            style: TextStyle(
                              color: AppColors.textLight,
                              fontSize: fontFieldH,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('All', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                            ...accounts.map((e) => DropdownMenuItem(
                                value: e, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('To Account'),
                        DropdownButtonFormField<AccountOption>(
                          value: _filterTo,
                          onChanged: (v) =>
                              setState(() => _filterTo = v),
                          isExpanded: true,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: fontDDArrow,
                            color: AppColors.textMid,
                          ),
                          style: TextStyle(
                            fontSize: fontField,
                            color: AppColors.textDark,
                          ),
                          decoration: dec('All'),
                          hint: Text(
                            'All',
                            style: TextStyle(
                              color: AppColors.textLight,
                              fontSize: fontFieldH,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('All', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                            ...accounts.map((e) => DropdownMenuItem(
                                value: e, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: sh * 0.012),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    _filterFrom = null;
                    _filterTo = null;
                  }),
                  icon: Icon(Icons.clear_all_rounded,
                      size: sw * 0.038, color: AppColors.red),
                  label: Text(
                    'Clear Filter',
                    style: TextStyle(
                      fontSize: sw * 0.030,
                      color: AppColors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ══ ADD NEW BODY ════════════════════════════════════════════════════════
    Widget addNewBody() {
      final provider = Provider.of<FundTransferProvider>(context);
      final accounts = provider.accountOptions;

      return Stack(
        children: [
          Form(
            key: _formKey,
            child: SingleChildScrollView(
              key: const ValueKey('addNew'),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    padH, sh * 0.008, padH, padH),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    refNoBadge(),

                    // ── Date ──
                    lbl('Date'),
                    dateTf(),
                    SizedBox(height: gapRow),

                    // ── From Account ──
                    lbl('From Account'),
                    accDd(
                      _fromAccount,
                      accounts,
                      'Select Option',
                          (v) => setState(() => _fromAccount = v),
                      validator: (v) =>
                      v == null ? 'Select account' : null,
                    ),
                    SizedBox(height: gapRow),

                    // ── To Account ──
                    lbl('To Account'),
                    accDd(
                      _toAccount,
                      accounts,
                      'Select Option',
                          (v) => setState(() => _toAccount = v),
                      validator: (v) =>
                      v == null ? 'Select account' : null,
                    ),
                    SizedBox(height: gapRow),

                    // ── Amount ──
                    lbl('Amount'),
                    tf(
                      _amountCtrl,
                      'Amount',
                      kb: TextInputType.number,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter amount'
                          : null,
                    ),
                    SizedBox(height: gapRow),

                    // ── Reference ──
                    lbl('Reference'),
                    tf(_referenceCtrl, 'Reference'),

                    SizedBox(height: sh * 0.028),

                    // ── Save button ──
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: provider.isSaving
                            ? null
                            : _saveFundTransfer,
                        icon: provider.isSaving
                            ? SizedBox(
                          width: fontSaveBtnI,
                          height: fontSaveBtnI,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : Icon(Icons.save_rounded,
                            size: fontSaveBtnI),
                        label: Text(
                          _editingRecord != null ? 'UPDATE' : (provider.isSaving ? 'SAVING...' : 'SAVE'),
                          style: TextStyle(
                            fontSize: fontSaveBtn,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                          AppColors.primaryLight.withOpacity(0.6),
                          disabledForegroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                              vertical: sh * 0.018),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(radius),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),

                    SizedBox(height: sh * 0.040),
                  ],
                ),
              ),
            ),
          ),

          // ── Loading overlay ──
          if (provider.isSaving)
            Positioned.fill(
              child: Container(
                color: Colors.white.withOpacity(0.5),
              ),
            ),
        ],
      );
    }

    // ══ VIEW LIST BODY ═══════════════════════════════════════════════════════
    Widget viewListBody() {
      final provider = Provider.of<FundTransferProvider>(context);
      final list = _filtered(provider.records);

      return Column(
        key: const ValueKey('viewList'),
        children: [
          // Search bar
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
                padH, sh * 0.012, padH, sh * 0.012),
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
                    fontSize: fontField, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: 'Search account, ref no...',
                  hintStyle: TextStyle(
                    color: AppColors.textLight,
                    fontSize: fontCompact,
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
          ),          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(padH, sh * 0.006, padH, sh * 0.012),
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
                      provider.fetchFundTransfers();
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
                      provider.fetchFundTransfers();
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

          // Record count
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
                sw * 0.040, 0, sw * 0.040, sh * 0.010),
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
            child: provider.isLoadingRecords
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryLight,
                    ),
                  )
                : list.isEmpty
                    ? Center(
                  child: Text(
                    'No fund transfers found',
                    style: TextStyle(
                      fontSize: fontField,
                      color: AppColors.textLight,
                    ),
                  ),
                )
                    : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    padH,
                    sh * 0.015,
                    padH,
                    sh * 0.030,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) =>
                      SizedBox(height: sh * 0.012),
                  itemBuilder: (_, i) => _FundTransferCard(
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
            filterPanel(),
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
//  FUND TRANSFER CARD
// ══════════════════════════════════════════════════════════════════════════════
class _FundTransferCard extends StatelessWidget {
  final FundTransferRecord record;
  final VoidCallback onTap;
  const _FundTransferCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final fontId = sw * 0.028;
    final fontSub = sw * 0.026;
    final fontAmt = sw * 0.034;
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
                // ── Left accent bar (Full height) ──
                Container(
                  width: sw * 0.012,
                  color: AppColors.primaryLight,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Center ──
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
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
                                  record.refNo,
                                  style: TextStyle(
                                    fontSize: fontId,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryLight,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              SizedBox(height: sh * 0.008),
                              Text(
                                record.reference.isEmpty ? 'Ref: —' : 'Ref: ${record.reference}',
                                style: TextStyle(
                                  fontSize: fontSub * 1.1,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textDark,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: sw * 0.020),
                        // ── Right ──
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '\u20B9 ${record.amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: fontAmt * 1.1,
                                fontWeight: FontWeight.w800,
                                color: Colors.blueAccent,
                              ),
                            ),
                            SizedBox(height: sh * 0.004),
                            Text(
                              record.date,
                              style: TextStyle(
                                fontSize: fontSub,
                                color: Colors.blueGrey,
                              ),
                            ),
                            SizedBox(height: sh * 0.004),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Details',
                                  style: TextStyle(
                                    fontSize: fontSub,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(width: sw * 0.005),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: sw * 0.038,
                                  color: Colors.black,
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
//  FUND TRANSFER DETAIL SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _FundTransferDetailSheet extends StatelessWidget {
  final FundTransferRecord record;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FundTransferDetailSheet({
    required this.record,
    required this.onEdit,
    required this.onDelete,
  });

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
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textMid),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: customColor ??
                      (accent
                          ? AppColors.primaryLight
                          : AppColors.textDark),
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
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Header ──
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin:
                    const EdgeInsets.only(top: 10, bottom: 6),
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding:
                    const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            record.refNo,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      record.fromAccount,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 6),
                                    child: Icon(
                                      Icons.arrow_right_alt_outlined,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      record.toAccount,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.date,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color:
                                  Colors.white.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '\u20B9 ${record.amount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 16, color: Colors.white),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: onEdit,
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.delete_forever_rounded, size: 16, color: Colors.white),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: onDelete,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppColors.border),

            // ── Content ──
            Expanded(
              child: ListView(
                controller: ctrl,
                padding:
                const EdgeInsets.fromLTRB(14, 0, 14, 30),
                children: [
                  _sectionLabel('TRANSFER INFO'),
                  _infoBox([
                    _infoRow('Ref No', record.refNo, accent: true),
                    _infoRow('Date', record.date),
                    _infoRow('From Account', record.fromAccount),
                    _infoRow('To Account', record.toAccount),
                  ]),
                  _sectionLabel('AMOUNT DETAILS'),
                  _infoBox([
                    _infoRow(
                      'Amount',
                      '\u20B9 ${record.amount.toStringAsFixed(0)}',
                      customColor: AppColors.cyan,
                    ),
                    _infoRow(
                      'Reference',
                      record.reference,
                      customColor: AppColors.primaryLight,
                    ),
                  ]),
                  const SizedBox(height: 24),
                ],
              ),
            ),

            // ── Action Bar ──
            SafeArea(
              top: false,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(
                        color: AppColors.border, width: 1),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  sw * 0.040,
                  sh * 0.014,
                  sw * 0.040,
                  sh * 0.013,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: Icon(Icons.download_rounded,
                            size: sw * 0.045,
                            color: AppColors.primaryLight),
                        label: Text(
                          'Download',
                          style: TextStyle(
                            fontSize: sw * 0.033,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                              vertical: sh * 0.016),
                          side: const BorderSide(
                              color: AppColors.primaryLight,
                              width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(sw * 0.025),
                          ),
                          backgroundColor:
                          AppColors.primaryLight.withOpacity(0.06),
                        ),
                      ),
                    ),
                    SizedBox(width: sw * 0.030),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: Icon(Icons.share_rounded,
                            size: sw * 0.045, color: Colors.white),
                        label: Text(
                          'Share',
                          style: TextStyle(
                            fontSize: sw * 0.033,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                              vertical: sh * 0.016),
                          backgroundColor: AppColors.primaryLight,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(sw * 0.025),
                          ),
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
    );
  }
}