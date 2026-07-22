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
//  CUSTOMER WISE RECEIPT REPORT PAGE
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

class _CustomerwiseReceiptItem {
  final int sno;
  final String cusId;
  final String name;
  final String mobile;
  final String address;
  final double amount;

  const _CustomerwiseReceiptItem({
    required this.sno,
    required this.cusId,
    required this.name,
    required this.mobile,
    required this.address,
    required this.amount,
  });

  factory _CustomerwiseReceiptItem.fromJson(Map<String, dynamic> json) {
    return _CustomerwiseReceiptItem(
      sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
      cusId: json['cus_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _CustomerwiseReceiptReport {
  final double total;
  final List<_CustomerwiseReceiptItem> items;

  const _CustomerwiseReceiptReport({
    required this.total,
    required this.items,
  });

  factory _CustomerwiseReceiptReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerwiseReceiptReport(
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      items: list.map((e) => _CustomerwiseReceiptItem.fromJson(e)).toList(),
    );
  }
}

class CustomerwiseReceiptReportPage extends StatefulWidget {
  const CustomerwiseReceiptReportPage({super.key});

  @override
  State<CustomerwiseReceiptReportPage> createState() => _CustomerwiseReceiptReportPageState();
}

class _CustomerwiseReceiptReportPageState extends State<CustomerwiseReceiptReportPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  // Dropdown / Selection states
  List<_PayTypeModel> _payTypes = [];
  bool _isLoadingPayTypes = false;
  _PayTypeModel? _selectedPayType;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';

  _CustomerwiseReceiptReport? _report;

  // Search & Pagination
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  // Fixed widths for the 5 columns
  final List<double> _colWidths = [
    60,  // S.No
    220, // Name
    120, // Mobile
    280, // Address
    120  // Amount
  ];

  double get _tableTotalWidth => _colWidths.reduce((a, b) => a + b);

  @override
  void initState() {
    super.initState();
    _fetchPayTypes();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchPayTypes() async {
    setState(() => _isLoadingPayTypes = true);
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
    } finally {
      setState(() => _isLoadingPayTypes = false);
    }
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
        'report_type': 'customerwise receipt',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
        'pay_type': _selectedPayType?.value ?? '',
      };

      debugPrint('[Customerwise Receipt Report] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[Customerwise Receipt Report] Response payload: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _CustomerwiseReceiptReport.fromJson(parsed);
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

  // ── Custom Searchable Pay Type Dialog ───────────────────────────────────────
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
                    // Title
                    const Text(
                      'Select Pay Type',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                    ),
                    const SizedBox(height: 12),

                    // Search box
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

                    // List of options
                    Expanded(
                      child: ListView(
                        children: [
                          // Select One option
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

            _lbl('Destination'),
            DropdownButtonFormField<String>(
              value: _destination,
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
                r.mobile.toLowerCase().contains(q) ||
                r.cusId.toLowerCase().contains(q))
            .toList();

    double totalAmount = 0.0;
    for (final item in filtered) {
      totalAmount += item.amount;
    }

    final int totalRows = filtered.length;
    final int startIndex = _currentPage * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalRows) endIndex = totalRows;

    final pageList = filtered.isEmpty ? <_CustomerwiseReceiptItem>[] : filtered;

    return Column(
      children: [
      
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
                    hintText: 'Search customer name or mobile...',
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
              summaryItem('TOTAL RECEIPTS AMOUNT', totalAmount, _AppColors.green),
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
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _AppColors.border), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))]),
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
                                    _buildHeaderCell('NAME', _colWidths[1]),
                                    _buildHeaderCell('MOBILE', _colWidths[2]),
                                    _buildHeaderCell('ADDRESS', _colWidths[3]),
                                    _buildHeaderCell('AMOUNT', _colWidths[4], alignRight: true),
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
                                            _buildDataCell(item.name, _colWidths[1], isBold: true),
                                            _buildDataCell(item.mobile.isEmpty ? '-' : item.mobile, _colWidths[2]),
                                            _buildDataCell(item.address.isEmpty ? '-' : item.address.replaceAll('\r\n', ' '), _colWidths[3]),
                                            _buildDataCell(_fmtAmt(item.amount), _colWidths[4], alignRight: true, color: _AppColors.primary, isBold: true),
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
                                    _buildDataCell(_fmtAmt(totalAmount), _colWidths[4], alignRight: true, color: _AppColors.green, isBold: true),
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
