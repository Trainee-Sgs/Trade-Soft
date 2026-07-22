import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  BILLWISE PAYMENT REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

class _AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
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

  factory _PayTypeModel.fromJson(Map<String, dynamic> json) {
    return _PayTypeModel(
      id: json['id']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}

class _NameModel {
  final String id;
  final String name;

  const _NameModel({
    required this.id,
    required this.name,
  });

  factory _NameModel.fromJson(Map<String, dynamic> json) {
    return _NameModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class _AccountModel {
  final String id;
  final String name;

  const _AccountModel({
    required this.id,
    required this.name,
  });

  factory _AccountModel.fromJson(Map<String, dynamic> json) {
    return _AccountModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class _BillwisePaymentItem {
  final int sno;
  final String date;
  final String billNo;
  final String name;
  final String payType;
  final String payAccount;
  final String remarks;
  final double total;

  const _BillwisePaymentItem({
    required this.sno,
    required this.date,
    required this.billNo,
    required this.name,
    required this.payType,
    required this.payAccount,
    required this.remarks,
    required this.total,
  });

  factory _BillwisePaymentItem.fromJson(Map<String, dynamic> json) {
    return _BillwisePaymentItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      date: json['date']?.toString() ?? '',
      billNo: json['bill_no']?.toString() ?? json['billno']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      payType: json['pay_type']?.toString() ?? json['paytype']?.toString() ?? '',
      payAccount: json['pay_account']?.toString() ?? json['payaccount']?.toString() ?? '',
      remarks: json['remarks']?.toString() ?? '',
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _BillwisePaymentReport {
  final double total;
  final List<_BillwisePaymentItem> items;

  const _BillwisePaymentReport({
    required this.total,
    required this.items,
  });

  factory _BillwisePaymentReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _BillwisePaymentReport(
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      items: list.map((e) => _BillwisePaymentItem.fromJson(e)).toList(),
    );
  }
}

class BillwisePaymentReportPage extends StatefulWidget {
  const BillwisePaymentReportPage({super.key});

  @override
  State<BillwisePaymentReportPage> createState() => _BillwisePaymentReportPageState();
}

class _BillwisePaymentReportPageState extends State<BillwisePaymentReportPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  // Dropdown / Selection states
  List<_PayTypeModel> _payTypes = [];
  _PayTypeModel? _selectedPayType;

  List<_AccountModel> _accounts = [];
  _AccountModel? _selectedAccount;

  List<_NameModel> _names = [];
  _NameModel? _selectedName;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';

  _BillwisePaymentReport? _report;

  // Search & Pagination in UI List
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  // Column widths for the 8 columns
  final List<double> _colWidths = [
    50,  // SNO
    100, // DATE
    90,  // BILL NO
    180, // NAME
    110, // PAY TYPE
    130, // PAY ACCOUNT
    160, // REMARKS
    110  // TOTAL
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

  @override
  void initState() {
    super.initState();
    _fetchPayTypes();
    _fetchAccounts();
    _fetchNames();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchPayTypes() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';
      final deviceId = session['device_id']?.toString() ?? '145';

      final response = await HttpService.post(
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

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List dropdown = resJson['dropdown'] ?? [];
          final List<_PayTypeModel> loaded = [];
          for (var item in dropdown) {
            loaded.add(_PayTypeModel.fromJson(item));
          }
          setState(() {
            _payTypes = loaded;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching pay types: $e');
    }
  }

  Future<void> _fetchAccounts() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final uid = session['uid']?.toString() ?? '1';
      final deviceId = session['device_id']?.toString() ?? '145';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '59',
          'cid': cid,
          'uid': uid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_AccountModel> loaded = [];
          for (var item in data) {
            loaded.add(_AccountModel.fromJson(item));
          }
          setState(() {
            _accounts = loaded;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching accounts: $e');
    }
  }

  Future<void> _fetchNames() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final deviceId = session['device_id']?.toString() ?? '145';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '48',
          'cid': cid,
          'device_id': deviceId,
          'lt': lt,
          'ln': ln,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false || resJson['error'] == 'false') {
          final List data = resJson['data'] ?? [];
          final List<_NameModel> loaded = [];
          for (var item in data) {
            loaded.add(_NameModel.fromJson(item));
          }
          setState(() {
            _names = loaded;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching names: $e');
    }
  }

  void _showNameSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String filterQuery = '';
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredNames = _names
                .where((e) => e.name.toLowerCase().contains(filterQuery.toLowerCase()))
                .toList();

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                width: 300,
                height: 380,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Column(
                  children: [
                    const Text(
                      'Select Name',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) {
                        setDialogState(() {
                          filterQuery = v;
                        });
                      },
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search name...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                        prefixIcon: const Icon(Icons.search_rounded, size: 16, color: _AppColors.textLight),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            dense: true,
                            title: const Text('Select Option', style: TextStyle(fontSize: 13, color: _AppColors.textDark)),
                            onTap: () {
                              setState(() {
                                _selectedName = null;
                              });
                              Navigator.pop(context);
                            },
                          ),
                          const Divider(height: 1, color: _AppColors.border),
                          ...filteredNames.map((e) {
                            return ListTile(
                              dense: true,
                              title: Text(e.name, style: const TextStyle(fontSize: 13, color: _AppColors.textDark)),
                              onTap: () {
                                setState(() {
                                  _selectedName = e;
                                });
                                Navigator.pop(context);
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '84',
        'cid': (cid == 0) ? '21472147' : cid.toString(),
        'device_id': deviceId.isEmpty ? '145' : deviceId,
        'lt': lt == 0.0 ? '145' : lt.toString(),
        'ln': ln == 0.0 ? '145' : ln.toString(),
        'report_type': 'billwise payment',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'filter_name': _selectedName?.id ?? '',
        'pay_acc': _selectedAccount?.id ?? '',
        'pay_type': _selectedPayType?.value ?? '',
      };

      debugPrint('[Billwise Payment Report] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[Billwise Payment Report] Response payload: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _BillwisePaymentReport.fromJson(parsed);
            _isLoading = false;
            _showList = true;
            _currentPage = 0;
            _query = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to load report data';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server responded with status: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error fetching report: $e';
        _isLoading = false;
      });
    }
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(2);
    final dotIdx = parts.indexOf('.');
    final intPart = dotIdx == -1 ? parts : parts.substring(0, dotIdx);
    final decPart = dotIdx == -1 ? '' : parts.substring(dotIdx);

    String result = '';
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) {
        result = ',$result';
      }
      result = intPart[i] + result;
      count++;
    }
    return '$result$decPart';
  }

  Future<void> _pickDate(bool isTo) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isTo ? _toDate : _fromDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _AppColors.primaryLight,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _AppColors.textDark,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isTo) {
          _toDate = picked;
        } else {
          _fromDate = picked;
        }
      });
    }
  }

  void _showPayTypeSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String filterQuery = '';
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredTypes = _payTypes
                .where((e) => e.label.toLowerCase().contains(filterQuery.toLowerCase()))
                .toList();

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                width: 300,
                height: 380,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Column(
                  children: [
                    const Text(
                      'Select Pay Type',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) {
                        setDialogState(() {
                          filterQuery = v;
                        });
                      },
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search pay type...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                        prefixIcon: const Icon(Icons.search_rounded, size: 16, color: _AppColors.textLight),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            dense: true,
                            title: const Text('Select One option', style: TextStyle(fontSize: 13, color: _AppColors.textDark)),
                            onTap: () {
                              setState(() {
                                _selectedPayType = null;
                              });
                              Navigator.pop(context);
                            },
                          ),
                          const Divider(height: 1, color: _AppColors.border),
                          ...filteredTypes.map((e) {
                            return ListTile(
                              dense: true,
                              title: Text(e.label, style: const TextStyle(fontSize: 13, color: _AppColors.textDark)),
                              onTap: () {
                                setState(() {
                                  _selectedPayType = e;
                                });
                                Navigator.pop(context);
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAccountSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String filterQuery = '';
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredAccounts = _accounts
                .where((e) => e.name.toLowerCase().contains(filterQuery.toLowerCase()))
                .toList();

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                width: 300,
                height: 380,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Column(
                  children: [
                    const Text(
                      'Select Pay Account',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) {
                        setDialogState(() {
                          filterQuery = v;
                        });
                      },
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search account...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                        prefixIcon: const Icon(Icons.search_rounded, size: 16, color: _AppColors.textLight),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            dense: true,
                            title: const Text('Select Option', style: TextStyle(fontSize: 13, color: _AppColors.textDark)),
                            onTap: () {
                              setState(() {
                                _selectedAccount = null;
                              });
                              Navigator.pop(context);
                            },
                          ),
                          const Divider(height: 1, color: _AppColors.border),
                          ...filteredAccounts.map((e) {
                            return ListTile(
                              dense: true,
                              title: Text(e.name, style: const TextStyle(fontSize: 13, color: _AppColors.textDark)),
                              onTap: () {
                                setState(() {
                                  _selectedAccount = e;
                                });
                                Navigator.pop(context);
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _lbl(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _AppColors.textDark),
        ),
      );

  InputDecoration _dec() => InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
      );

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('filterForm'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Billwise Payment Reports',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _AppColors.textDark,
              ),
            ),
            const SizedBox(height: 14),

            _lbl('From Date'),
            InkWell(
              onTap: () => _pickDate(false),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(_fromDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('To Date'),
            InkWell(
              onTap: () => _pickDate(true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(_toDate),
                      style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 16, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('Name'),
            InkWell(
              onTap: _showNameSelectionDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedName?.name ?? 'Select Option',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _selectedName == null ? _AppColors.textMid : _AppColors.textDark,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('Pay Type'),
            InkWell(
              onTap: _showPayTypeSelectionDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedPayType?.label ?? 'Select One option',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _selectedPayType == null ? _AppColors.textMid : _AppColors.textDark,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('Pay Account'),
            InkWell(
              onTap: _showAccountSelectionDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedAccount?.name ?? 'Select Option',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _selectedAccount == null ? _AppColors.textMid : _AppColors.textDark,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
                  ],
                ),
              ),
            ),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
            ),

            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: _AppColors.red, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('DISPLAY', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      );

  Widget _buildHeaderCell(String text, double width, {bool alignRight = false}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(text, textAlign: alignRight ? TextAlign.right : TextAlign.left, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
      );

  Widget _buildDataCell(String text, double width, {bool alignRight = false, bool isBold = false, Color? color}) => Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(text, textAlign: alignRight ? TextAlign.right : TextAlign.left, style: TextStyle(fontSize: 11, fontWeight: isBold ? FontWeight.bold : FontWeight.w500, color: color ?? _AppColors.textDark)),
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();

    Widget summaryItem(String label, double val, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: sw * 0.024, fontWeight: FontWeight.bold, color: _AppColors.textMid)),
          const SizedBox(height: 2),
          Text(_fmtAmt(val), style: TextStyle(fontSize: sw * 0.028, fontWeight: FontWeight.w800, color: color)),
        ],
      );
    }

    final rawList = _report?.items ?? [];
    final filtered = q.isEmpty
        ? rawList
        : rawList
            .where((r) =>
                r.name.toLowerCase().contains(q) ||
                r.billNo.toLowerCase().contains(q) ||
                r.payType.toLowerCase().contains(q) ||
                r.payAccount.toLowerCase().contains(q))
            .toList();

    double totalAmount = 0.0;
    for (final item in filtered) {
      totalAmount += item.total;
    }

    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_BillwisePaymentItem>[] : filtered;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _AppColors.textDark),
                onPressed: () => setState(() => _showList = false),
              ),
              const Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(right: 48.0),
                    child: Text(
                      'Billwise Payment Reports',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: sh * 0.045,
                decoration: BoxDecoration(color: _AppColors.bg, borderRadius: BorderRadius.circular(sw * 0.022), border: Border.all(color: _AppColors.border)),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() { _query = v; _currentPage = 0; }),
                  style: TextStyle(fontSize: sw * 0.033, color: _AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: 'Search bill no, name or type...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: sw * 0.030),
                    prefixIcon: Icon(Icons.search_rounded, size: sw * 0.042, color: _AppColors.textLight),
                    suffixIcon: _query.isNotEmpty ? GestureDetector(onTap: () => setState(() { _searchCtrl.clear(); _query = ''; _currentPage = 0; }), child: Icon(Icons.close_rounded, size: sw * 0.038, color: _AppColors.textLight)) : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('$totalRows records', style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.016),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              summaryItem('TOTAL BILLS AMOUNT', totalAmount, _AppColors.green),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: pageList.isEmpty
              ? const Center(child: Text('No records found', style: TextStyle(color: _AppColors.textMid, fontSize: 13, fontWeight: FontWeight.w500)))
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: _tableTotalWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                color: _AppColors.primary,
                                child: Row(
                                  children: [
                                    _buildHeaderCell('SNO', _colWidths[0]),
                                    _buildHeaderCell('DATE', _colWidths[1]),
                                    _buildHeaderCell('BILL NO', _colWidths[2]),
                                    _buildHeaderCell('NAME', _colWidths[3]),
                                    _buildHeaderCell('PAY TYPE', _colWidths[4]),
                                    _buildHeaderCell('PAY ACCOUNT', _colWidths[5]),
                                    _buildHeaderCell('REMARKS', _colWidths[6]),
                                    _buildHeaderCell('TOTAL', _colWidths[7], alignRight: true),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.vertical,
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    children: List.generate(pageList.length, (i) {
                                      final isEven = i % 2 == 0;
                                      final item = pageList[i];
                                      return Container(
                                        color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                                        child: Row(
                                          children: [
                                            _buildDataCell(item.sno.toString(), _colWidths[0]),
                                            _buildDataCell(item.date, _colWidths[1]),
                                            _buildDataCell(item.billNo.isEmpty ? '-' : item.billNo, _colWidths[2]),
                                            _buildDataCell(item.name, _colWidths[3], isBold: true),
                                            _buildDataCell(item.payType, _colWidths[4]),
                                            _buildDataCell(item.payAccount, _colWidths[5]),
                                            _buildDataCell(item.remarks.isEmpty ? '-' : item.remarks.replaceAll('\r\n', ' '), _colWidths[6]),
                                            _buildDataCell(_fmtAmt(item.total), _colWidths[7], alignRight: true, color: _AppColors.primary, isBold: true),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                              Container(
                                decoration: const BoxDecoration(color: Color(0xFFECEFF4), border: Border(top: BorderSide(color: _AppColors.border, width: 1.5))),
                                child: Row(
                                  children: [
                                    _buildDataCell('Total', _colWidths[0], isBold: true),
                                    _buildDataCell('', _colWidths[1]),
                                    _buildDataCell('', _colWidths[2]),
                                    _buildDataCell('', _colWidths[3]),
                                    _buildDataCell('', _colWidths[4]),
                                    _buildDataCell('', _colWidths[5]),
                                    _buildDataCell('', _colWidths[6]),
                                    _buildDataCell(_fmtAmt(totalAmount), _colWidths[7], alignRight: true, color: _AppColors.green, isBold: true),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),

        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Showing ${startIndex + 1} – $endIndex of $totalRows', style: const TextStyle(fontSize: 11.5, color: _AppColors.textMid, fontWeight: FontWeight.w500)),
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13), onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null, style: IconButton.styleFrom(foregroundColor: _AppColors.primaryLight, disabledForegroundColor: _AppColors.textLight, padding: const EdgeInsets.all(6))),
                    Text('${_currentPage + 1} / ${(totalRows / _pageSize).ceil()}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
                    IconButton(icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13), onPressed: (_currentPage + 1) * _pageSize < totalRows ? () => setState(() => _currentPage++) : null, style: IconButton.styleFrom(foregroundColor: _AppColors.primaryLight, disabledForegroundColor: _AppColors.textLight, padding: const EdgeInsets.all(6))),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Scaffold(
          backgroundColor: _AppColors.bg,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _showList ? _viewListBody() : _addNewBody(),
          ),
        ),
      ),
    );
  }
}
