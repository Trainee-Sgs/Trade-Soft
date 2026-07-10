import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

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

class _DatewisePaymentRecord {
  final int sno;
  final String date;
  final double cashBank;
  final double cheque;
  final double neft;
  final double total;

  const _DatewisePaymentRecord({
    required this.sno,
    required this.date,
    required this.cashBank,
    required this.cheque,
    required this.neft,
    required this.total,
  });

  factory _DatewisePaymentRecord.fromJson(Map<String, dynamic> json) =>
      _DatewisePaymentRecord(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        date: json['date']?.toString() ?? '',
        cashBank: double.tryParse((json['cash_bank'] ?? json['cash'] ?? json['cashbank'])?.toString() ?? '') ?? 0,
        cheque: double.tryParse(json['cheque']?.toString() ?? '') ?? 0,
        neft: double.tryParse(json['neft']?.toString() ?? '') ?? 0,
        total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      );
}

class _DatewisePaymentReport {
  final int totalRows;
  final double totalCashBank;
  final double totalCheque;
  final double totalNeft;
  final double total;
  final List<_DatewisePaymentRecord> data;

  const _DatewisePaymentReport({
    required this.totalRows,
    required this.totalCashBank,
    required this.totalCheque,
    required this.totalNeft,
    required this.total,
    required this.data,
  });

  factory _DatewisePaymentReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _DatewisePaymentReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      totalCashBank: double.tryParse((json['total_cash_bank'] ?? json['total_cash'] ?? json['total_cashbank'])?.toString() ?? '') ?? 0,
      totalCheque: double.tryParse(json['total_cheque']?.toString() ?? '') ?? 0,
      totalNeft: double.tryParse(json['total_neft']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      data: list.map((e) => _DatewisePaymentRecord.fromJson(e)).toList(),
    );
  }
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

class DatewisePaymentPage extends StatefulWidget {
  const DatewisePaymentPage({super.key});

  @override
  State<DatewisePaymentPage> createState() => _DatewisePaymentPageState();
}

class _DatewisePaymentPageState extends State<DatewisePaymentPage> {
  bool _showList = false;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';
  bool _isLoading = false;

  _DatewisePaymentReport? _report;
  String? _errorMsg;

  List<_PayTypeModel> _payTypes = [];
  _PayTypeModel? _selectedPayType;

  @override
  void initState() {
    super.initState();
    _fetchPayTypes();
  }

  Future<void> _fetchPayTypes() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '21472147';
      final lt = session['lt']?.toString() ?? '145';
      final ln = session['ln']?.toString() ?? '145';
      final deviceId = session['device_id']?.toString() ?? '145';

      final response = await http.post(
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
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'datewise payment',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'pay_type': _selectedPayType?.value ?? '',
      };

      debugPrint('[Datewise Payment] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Datewise Payment] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _DatewisePaymentReport.fromJson(json);
            _isLoading = false;
            _showList = true;
          });
          return;
        } else {
          setState(() {
            _errorMsg = json['message']?.toString() ?? 'Failed to load report';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error: $e';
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
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _AppColors.primaryLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isTo ? _toDate = picked : _fromDate = picked);
    }
  }

  Widget _dateTile(DateTime dt, bool isTo) => GestureDetector(
        onTap: () => _pickDate(isTo),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: _AppColors.textMid,
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(dt),
                style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              ),
            ],
          ),
        ),
      );

  Widget _lbl(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(
          t,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _AppColors.textDark,
          ),
        ),
      );

  Widget _filterBody() => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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

            _lbl('From Date'),
            _dateTile(_fromDate, false),
            _lbl('To Date'),
            _dateTile(_toDate, true),

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5)),
              ),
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
              width: 120,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5A75E6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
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
                        'DISPLAY',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      );

  Widget _buildHeaderCell(String text, {bool alignRight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: _AppColors.textDark,
          ),
        ),
      );

  Widget _buildDataCell(String text, {
    bool alignRight = false,
    bool isBold = false,
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;

    final list = _report?.data ?? [];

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
                      'Datewise Payment Reports',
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
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'No records found',
                    style: TextStyle(color: _AppColors.textMid, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: sw),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          color: Colors.white,
                          child: Row(
                            children: [
                              SizedBox(width: sw * 0.12, child: _buildHeaderCell('SNO')),
                              SizedBox(width: sw * 0.25, child: _buildHeaderCell('DATE')),
                              SizedBox(width: sw * 0.22, child: _buildHeaderCell('CASH/BANK', alignRight: true)),
                              SizedBox(width: sw * 0.18, child: _buildHeaderCell('CHEQUE', alignRight: true)),
                              SizedBox(width: sw * 0.18, child: _buildHeaderCell('NEFT', alignRight: true)),
                              SizedBox(width: sw * 0.25, child: _buildHeaderCell('TOTAL', alignRight: true)),
                            ],
                          ),
                        ),
                        const Divider(height: 1, thickness: 1, color: _AppColors.border),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Column(
                              children: List.generate(list.length, (i) {
                                final item = list[i];
                                return Container(
                                  decoration: const BoxDecoration(
                                    border: Border(bottom: BorderSide(color: _AppColors.border, width: 0.5)),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(width: sw * 0.12, child: _buildDataCell(item.sno.toString())),
                                      SizedBox(width: sw * 0.25, child: _buildDataCell(item.date)),
                                      SizedBox(width: sw * 0.22, child: _buildDataCell(_fmtAmt(item.cashBank), alignRight: true)),
                                      SizedBox(width: sw * 0.18, child: _buildDataCell(_fmtAmt(item.cheque), alignRight: true)),
                                      SizedBox(width: sw * 0.18, child: _buildDataCell(_fmtAmt(item.neft), alignRight: true)),
                                      SizedBox(width: sw * 0.25, child: _buildDataCell(_fmtAmt(item.total), isBold: true, alignRight: true)),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                        if (list.isNotEmpty)
                          Container(
                            color: Colors.grey[100],
                            child: Row(
                              children: [
                                SizedBox(width: sw * 0.37, child: _buildDataCell('TOTAL', isBold: true, alignRight: true)),
                                SizedBox(width: sw * 0.22, child: _buildDataCell(_fmtAmt(_report?.totalCashBank ?? 0), isBold: true, alignRight: true)),
                                SizedBox(width: sw * 0.18, child: _buildDataCell(_fmtAmt(_report?.totalCheque ?? 0), isBold: true, alignRight: true)),
                                SizedBox(width: sw * 0.18, child: _buildDataCell(_fmtAmt(_report?.totalNeft ?? 0), isBold: true, alignRight: true)),
                                SizedBox(width: sw * 0.25, child: _buildDataCell(_fmtAmt(_report?.total ?? 0), isBold: true, alignRight: true, color: _AppColors.green)),
                              ],
                            ),
                          ),
                      ],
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
      backgroundColor: _AppColors.bg,
      body: SafeArea(
        child: _showList ? _viewListBody() : _filterBody(),
      ),
    );
  }
}
