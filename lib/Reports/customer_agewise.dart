import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  CUSTOMER AGEWISE REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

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

// ── Data Models ───────────────────────────────────────────────────────────────
class _CustomerAgewiseItem {
  final int sno;
  final String name;
  final double agp1;
  final double agp2;
  final double agp3;
  final double agp4;
  final double agp5;
  final double total;

  const _CustomerAgewiseItem({
    required this.sno,
    required this.name,
    required this.agp1,
    required this.agp2,
    required this.agp3,
    required this.agp4,
    required this.agp5,
    required this.total,
  });

  factory _CustomerAgewiseItem.fromJson(Map<String, dynamic> json) => _CustomerAgewiseItem(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        name: json['name']?.toString().trim() ?? '',
        agp1: double.tryParse(json['agp1']?.toString() ?? '') ?? 0.0,
        agp2: double.tryParse(json['agp2']?.toString() ?? '') ?? 0.0,
        agp3: double.tryParse(json['agp3']?.toString() ?? '') ?? 0.0,
        agp4: double.tryParse(json['agp4']?.toString() ?? '') ?? 0.0,
        agp5: double.tryParse(json['agp5']?.toString() ?? '') ?? 0.0,
        total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      );
}

class _CustomerAgewiseReport {
  final int totalRows;
  final List<_CustomerAgewiseItem> data;
  
  // Client-side computed sums
  double sumAgp1 = 0;
  double sumAgp2 = 0;
  double sumAgp3 = 0;
  double sumAgp4 = 0;
  double sumAgp5 = 0;
  double sumTotal = 0;

  _CustomerAgewiseReport({
    required this.totalRows,
    required this.data,
  }) {
    for (var item in data) {
      sumAgp1 += item.agp1;
      sumAgp2 += item.agp2;
      sumAgp3 += item.agp3;
      sumAgp4 += item.agp4;
      sumAgp5 += item.agp5;
      sumTotal += item.total;
    }
  }

  factory _CustomerAgewiseReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerAgewiseReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      data: list.map((e) => _CustomerAgewiseItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class CustomerAgewisePage extends StatefulWidget {
  final VoidCallback? onBack;
  const CustomerAgewisePage({super.key, this.onBack});

  @override
  State<CustomerAgewisePage> createState() => _CustomerAgewisePageState();
}

class _CustomerAgewisePageState extends State<CustomerAgewisePage> {
  bool _showList = false;

  String _destination = 'EXCEL';
  bool _isLoadingReport = false;
  String? _errorMsg;

  _CustomerAgewiseReport? _report;

  // View list pagination & search
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 10;

  Future<void> _fetchReport() async {
    setState(() {
      _isLoadingReport = true;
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
        'report_type': 'customer agewise',
      };

      debugPrint('[Customer Agewise] Request payload: $body');

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('[Customer Agewise] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _CustomerAgewiseReport.fromJson(json);
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = json['message']?.toString() ?? 'Failed to load report';
          });
        }
      } else {
        setState(() {
          _errorMsg = 'Server Error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error loading report: $e';
      });
    } finally {
      if (mounted) setState(() => _isLoadingReport = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _AppColors.textLight, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _AppColors.primaryLight, width: 1.5),
        ),
      );

  Widget _addNewBody() => SingleChildScrollView(
        key: const ValueKey('addNew'),
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _lbl('Destination'),
            DropdownButtonFormField<String>(
              initialValue: _destination,
              onChanged: (v) => setState(() => _destination = v!),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _AppColors.textMid,
              ),
              style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
              decoration: _dec(''),
              items: ['EXCEL', 'PDF', 'SCREEN']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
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
                onPressed: _isLoadingReport ? null : _fetchReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: _isLoadingReport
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
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      );

  Widget _buildHeaderCell(String text, {bool alignRight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );

  Widget _buildDataCell(
    String text, {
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
            fontSize: 11,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: color ?? _AppColors.textDark,
          ),
        ),
      );

  Widget _buildPaginationRow(int totalItems) {
    final int totalPages = (totalItems / _pageSize).ceil();
    final int displayPage = totalPages == 0 ? 0 : _currentPage + 1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing ${totalItems == 0 ? 0 : _currentPage * _pageSize + 1}'
            ' - ${(_currentPage * _pageSize + _pageSize) < totalItems ? (_currentPage * _pageSize + _pageSize) : totalItems}'
            ' of $totalItems',
            style: const TextStyle(
              fontSize: 11.5,
              color: _AppColors.textMid,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 13),
                onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
                style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$displayPage / ${totalPages == 0 ? 1 : totalPages}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.textDark,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 13),
                onPressed: (_currentPage + 1) * _pageSize < totalItems
                    ? () => setState(() => _currentPage++)
                    : null,
                style: IconButton.styleFrom(
                  foregroundColor: _AppColors.primaryLight,
                  disabledForegroundColor: _AppColors.textLight,
                  padding: const EdgeInsets.all(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _backBar() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: _AppColors.primary,
              ),
              onPressed: () => setState(() {
                _showList = false;
              }),
            ),
            const Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(right: 48.0),
                  child: Text(
                    'Customer Agewise',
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
      );

  Widget _buildTotalStrip() {
    if (_report == null) return const SizedBox.shrink();
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total 1-30 Days:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.sumAgp1.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total 31-60 Days:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.sumAgp2.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total 61-90 Days:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.sumAgp3.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total 91-120 Days:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.sumAgp4.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total 120+ Days:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.sumAgp5.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _AppColors.textDark)),
            ],
          ),
          const Divider(height: 8, thickness: 1, color: _AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Overall Total:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _AppColors.textDark)),
              Text('\u20B9${_report!.sumTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.red)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();
    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
            .where(
              (r) => r.name.toLowerCase().contains(q),
            )
            .toList();

    final pageList = list;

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
          child: Container(
            height: sh * 0.045,
            decoration: BoxDecoration(
              color: _AppColors.bg,
              borderRadius: BorderRadius.circular(sw * 0.022),
              border: Border.all(color: _AppColors.border),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _currentPage = 0;
              }),
              style: TextStyle(
                fontSize: sw * 0.033,
                color: _AppColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'Search customer name...',
                hintStyle: TextStyle(
                  color: _AppColors.textLight,
                  fontSize: sw * 0.030,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: sw * 0.042,
                  color: _AppColors.textLight,
                ),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                        onTap: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                          _currentPage = 0;
                        }),
                        child: Icon(
                          Icons.close_rounded,
                          size: sw * 0.038,
                          color: _AppColors.textLight,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${list.length} record${list.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: sw * 0.030, color: _AppColors.textLight),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),
        Expanded(
          child: list.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No customer agewise records found',
                      style: TextStyle(
                        fontSize: 13,
                        color: _AppColors.textLight,
                      ),
                    ),
                  ),
                )
              : Container(
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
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
                        width: 615,
                        child: Column(
                          children: [
                            Table(
                              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                              columnWidths: const {
                                0: FixedColumnWidth(50),  // S.No
                                1: FixedColumnWidth(160), // Customer Name
                                2: FixedColumnWidth(80),  // 1-30
                                3: FixedColumnWidth(80),  // 31-60
                                4: FixedColumnWidth(80),  // 61-90
                                5: FixedColumnWidth(80),  // 91-120
                                6: FixedColumnWidth(80),  // 120+
                                7: FixedColumnWidth(85),  // Total
                              },
                              children: [
                                TableRow(
                                  decoration: const BoxDecoration(color: _AppColors.primary),
                                  children: [
                                    _buildHeaderCell('S.No'),
                                    _buildHeaderCell('Customer Name'),
                                    _buildHeaderCell('1-30', alignRight: true),
                                    _buildHeaderCell('31-60', alignRight: true),
                                    _buildHeaderCell('61-90', alignRight: true),
                                    _buildHeaderCell('91-120', alignRight: true),
                                    _buildHeaderCell('120+', alignRight: true),
                                    _buildHeaderCell('Total', alignRight: true),
                                  ],
                                ),
                              ],
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                physics: const BouncingScrollPhysics(),
                                child: Table(
                                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                                  columnWidths: const {
                                    0: FixedColumnWidth(50),  // S.No
                                    1: FixedColumnWidth(160), // Customer Name
                                    2: FixedColumnWidth(80),  // 1-30
                                    3: FixedColumnWidth(80),  // 31-60
                                    4: FixedColumnWidth(80),  // 61-90
                                    5: FixedColumnWidth(80),  // 91-120
                                    6: FixedColumnWidth(80),  // 120+
                                    7: FixedColumnWidth(85),  // Total
                                  },
                                  border: const TableBorder(
                                    horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                    verticalInside: BorderSide(color: _AppColors.border, width: 1),
                                  ),
                                  children: [
                                    for (int i = 0; i < pageList.length; i++)
                                      TableRow(
                                        decoration: BoxDecoration(
                                          color: i % 2 == 0 ? Colors.white : const Color(0xFFF8FAFC),
                                        ),
                                        children: [
                                          _buildDataCell(pageList[i].sno.toString()),
                                          _buildDataCell(
                                            pageList[i].name.isEmpty ? '-' : pageList[i].name,
                                            isBold: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].agp1.toStringAsFixed(0),
                                            alignRight: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].agp2.toStringAsFixed(0),
                                            alignRight: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].agp3.toStringAsFixed(0),
                                            alignRight: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].agp4.toStringAsFixed(0),
                                            alignRight: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].agp5.toStringAsFixed(0),
                                            alignRight: true,
                                          ),
                                          _buildDataCell(
                                            pageList[i].total.toStringAsFixed(0),
                                            alignRight: true,
                                            isBold: true,
                                            color: pageList[i].total < 0
                                                ? _AppColors.red
                                                : (pageList[i].total > 0 ? _AppColors.green : _AppColors.textDark),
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
                ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),
        _buildTotalStrip(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: _AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () {
            if (_showList) {
              setState(() {
                _showList = false;
              });
            } else {
              widget.onBack?.call();
            }
          },
        ),
        title: Text(
          _showList ? 'Agewise' : 'Customer Agewise',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: _showList ? [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 20),
            onPressed: _shareExcel,
            tooltip: 'Share Excel',
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white, size: 20),
            onPressed: _sharePdf,
            tooltip: 'Share PDF',
          ),
        ] : null,
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }

  Future<void> _shareExcel() async {
    try {
      final dir = await getTemporaryDirectory();
      final list = _report?.data ?? [];

      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      sheetObject.appendRow([
        TextCellValue('S.No'),
        TextCellValue('Customer Name'),
        TextCellValue('1-30'),
        TextCellValue('31-60'),
        TextCellValue('61-90'),
        TextCellValue('91-120'),
        TextCellValue('120+'),
        TextCellValue('Total'),
      ]);

      for (int i = 0; i < list.length; i++) {
        final item = list[i];
        sheetObject.appendRow([
          IntCellValue(i + 1),
          TextCellValue(item.name),
          DoubleCellValue(item.agp1),
          DoubleCellValue(item.agp2),
          DoubleCellValue(item.agp3),
          DoubleCellValue(item.agp4),
          DoubleCellValue(item.agp5),
          DoubleCellValue(item.total),
        ]);
      }

      sheetObject.appendRow([
        TextCellValue(''),
        TextCellValue('TOTAL'),
        DoubleCellValue(_report?.sumAgp1 ?? 0.0),
        DoubleCellValue(_report?.sumAgp2 ?? 0.0),
        DoubleCellValue(_report?.sumAgp3 ?? 0.0),
        DoubleCellValue(_report?.sumAgp4 ?? 0.0),
        DoubleCellValue(_report?.sumAgp5 ?? 0.0),
        DoubleCellValue(_report?.sumTotal ?? 0.0),
      ]);

      var fileBytes = excel.save();
      final file = File('${dir.path}/customer_agewise_report.xlsx');
      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles([XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')], subject: 'Customer Agewise Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing Excel: $e')));
      }
    }
  }

  Future<void> _sharePdf() async {
    try {
      final dir = await getTemporaryDirectory();
      final list = _report?.data ?? [];

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text('Customer Agewise Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            ),
            pw.TableHelper.fromTextArray(
              context: context,
              headers: ['S.No', 'Customer Name', '1-30', '31-60', '61-90', '91-120', '120+', 'Total'],
              data: List<List<dynamic>>.generate(
                list.length,
                (index) => [
                  index + 1,
                  list[index].name,
                  'Rs. ${list[index].agp1.toStringAsFixed(2)}',
                  'Rs. ${list[index].agp2.toStringAsFixed(2)}',
                  'Rs. ${list[index].agp3.toStringAsFixed(2)}',
                  'Rs. ${list[index].agp4.toStringAsFixed(2)}',
                  'Rs. ${list[index].agp5.toStringAsFixed(2)}',
                  'Rs. ${list[index].total.toStringAsFixed(2)}',
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Total 1-30: Rs. ${(_report?.sumAgp1 ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Total 31-60: Rs. ${(_report?.sumAgp2 ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Total 61-90: Rs. ${(_report?.sumAgp3 ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Total 91-120: Rs. ${(_report?.sumAgp4 ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Total 120+: Rs. ${(_report?.sumAgp5 ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Grand Total: Rs. ${(_report?.sumTotal ?? 0.0).toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      );

      final file = File('${dir.path}/customer_agewise_report.pdf');
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles([XFile(file.path, mimeType: 'application/pdf')], subject: 'Customer Agewise Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error sharing PDF: $e')));
      }
    }
  }
}

