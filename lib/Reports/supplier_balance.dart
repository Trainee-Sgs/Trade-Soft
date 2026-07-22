import 'dart:async';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═  
//  SUPPLIER BALANCE REPORT PAGE
// ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═ ═  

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
class _SupplierBalanceItem {
  final int sno;
  final String name;
  final String mobile;
  final String address;
  final double amount;

  const _SupplierBalanceItem({
    required this.sno,
    required this.name,
    required this.mobile,
    required this.address,
    required this.amount,
  });

  factory _SupplierBalanceItem.fromJson(Map<String, dynamic> json) => _SupplierBalanceItem(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        name: json['name']?.toString().trim() ?? '',
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString().trim() ?? '',
        amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
      );
}

class _SupplierBalanceReport {
  final int totalRows;
  final double total;
  final List<_SupplierBalanceItem> data;

  const _SupplierBalanceReport({
    required this.totalRows,
    required this.total,
    required this.data,
  });

  factory _SupplierBalanceReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _SupplierBalanceReport(
      totalRows: int.tryParse(json['total_rows']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      data: list.map((e) => _SupplierBalanceItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────
class SupplierBalancePage extends StatefulWidget {
  const SupplierBalancePage({super.key});

  @override
  State<SupplierBalancePage> createState() => _SupplierBalancePageState();
}

class _SupplierBalancePageState extends State<SupplierBalancePage> {
  bool _showList = false;

  String _destination = 'EXCEL';
  bool _isLoadingReport = false;
  String? _errorMsg;

  _SupplierBalanceReport? _report;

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
        'report_type': 'supplier balance',
      };

      debugPrint('[Supplier Balance] Request payload: $body');

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));

      debugPrint('[Supplier Balance] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _SupplierBalanceReport.fromJson(json);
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
              value: _destination,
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

  Future<void> _shareExcel() async {
    final list = _report?.data ?? [];
    
    final rows = <List<dynamic>>[];
    for (var item in list) {
      rows.add([
        item.sno,
        item.name,
        item.mobile,
        item.address,
        item.amount,
      ]);
    }

    await ReportExportService.shareExcel(
      context: context,
      title: 'Supplier Balance',
      fileName: 'supplier_balance_report',
      headers: ['S.No', 'Supplier Name', 'Mobile', 'Address', 'Amount (₹)'],
      rows: rows,
      totalRow: [
        '', '', '', 'TOTAL',
        _report?.total ?? 0.0,
      ],
    );
  }

  Future<void> _sharePdf() async {
    final list = _report?.data ?? [];
    
    final rows = <List<String>>[];
    for (var item in list) {
      rows.add([
        item.sno.toString(),
        item.name,
        item.mobile,
        item.address,
        'Rs. ${item.amount.toStringAsFixed(2)}',
      ]);
    }

    await ReportExportService.sharePdf(
      context: context,
      title: 'Supplier Balance',
      fileName: 'supplier_balance_report',
      headers: ['S.No', 'Supplier Name', 'Mobile', 'Address', 'Amount (₹)'],
      rows: rows,
      totalRow: [
        '', '', '', 'TOTAL',
        'Rs. ${(_report?.total ?? 0.0).toStringAsFixed(2)}',
      ],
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
                child: Text(
                  'Supplier Balance',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _AppColors.textDark,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share, color: _AppColors.primary, size: 20),
              onPressed: _shareExcel,
              tooltip: 'Share Excel',
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: _AppColors.primary, size: 20),
              onPressed: _sharePdf,
              tooltip: 'Share PDF',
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
              const Text('Total Amount:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _AppColors.textMid)),
              Text('\u20B9${_report!.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.primaryLight)),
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
              (r) => r.name.toLowerCase().contains(q) || r.mobile.contains(q),
            )
            .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final pageList = list.isEmpty ? <_SupplierBalanceItem>[] : list.skip(startIndex).take(_pageSize).toList();

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _backBar(),
          _buildTotalStrip(),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),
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
                  hintText: 'Search supplier name/mobile...',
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
          list.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No supplier balance records found',
                      style: TextStyle(
                        fontSize: 13,
                        color: _AppColors.textLight,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      child: Container(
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
                            child: Table(
                              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                              columnWidths: const {
                                0: FixedColumnWidth(50),  // S.No
                                1: FixedColumnWidth(160), // Supplier Name
                                2: FixedColumnWidth(100), // Mobile
                                3: FixedColumnWidth(180), // Address
                                4: FixedColumnWidth(90),  // Amount
                              },
                              border: const TableBorder(
                                horizontalInside: BorderSide(color: _AppColors.border, width: 1),
                                verticalInside: BorderSide(color: _AppColors.border, width: 1),
                              ),
                              children: [
                                TableRow(
                                  decoration: const BoxDecoration(color: _AppColors.primary),
                                  children: [
                                    _buildHeaderCell('S.No'),
                                    _buildHeaderCell('Supplier Name'),
                                    _buildHeaderCell('Mobile'),
                                    _buildHeaderCell('Address'),
                                    _buildHeaderCell('Amount', alignRight: true),
                                  ],
                                ),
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
                                      _buildDataCell(pageList[i].mobile.isEmpty ? '-' : pageList[i].mobile),
                                      _buildDataCell(pageList[i].address.isEmpty ? '-' : pageList[i].address),
                                      _buildDataCell(
                                        pageList[i].amount.toStringAsFixed(2),
                                        alignRight: true,
                                        isBold: true,
                                        color: pageList[i].amount < 0
                                            ? _AppColors.red
                                            : (pageList[i].amount > 0 ? _AppColors.green : _AppColors.textDark),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildPaginationRow(list.length),
                  ],
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
          child: _showList ? _viewListBody() : _addNewBody(),
        ),
      ),
    );
  }
}
