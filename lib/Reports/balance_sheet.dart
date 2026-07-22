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
//  BALANCE SHEET REPORT PAGE
// ══════════════════════════════════════════════════════════════════════════════

class _AppColors {
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF28A745);
  static const red = Color(0xFFDC3545);
}

class _BalanceSheetItem {
  final String label;
  final String section;
  final double amount;

  const _BalanceSheetItem({
    required this.label,
    required this.section,
    required this.amount,
  });

  factory _BalanceSheetItem.fromJson(Map<String, dynamic> json) {
    return _BalanceSheetItem(
      label: json['label']?.toString().trim() ?? '',
      section: json['section']?.toString().trim() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0.0,
    );
  }
}

class _BalanceSheetReport {
  final double totalLiability;
  final double totalAsset;
  final List<_BalanceSheetItem> liabilities;
  final List<_BalanceSheetItem> assets;

  const _BalanceSheetReport({
    required this.totalLiability,
    required this.totalAsset,
    required this.liabilities,
    required this.assets,
  });

  factory _BalanceSheetReport.fromJson(Map<String, dynamic> json) {
    final rawLiabilities = json['liabilities'] as List? ?? [];
    final rawAssets = json['assets'] as List? ?? [];

    return _BalanceSheetReport(
      totalLiability: double.tryParse(json['total_liability']?.toString() ?? '') ?? 0.0,
      totalAsset: double.tryParse(json['total_asset']?.toString() ?? '') ?? 0.0,
      liabilities: rawLiabilities.map((e) => _BalanceSheetItem.fromJson(e)).toList(),
      assets: rawAssets.map((e) => _BalanceSheetItem.fromJson(e)).toList(),
    );
  }
}

class BalanceSheetPage extends StatefulWidget {
  const BalanceSheetPage({super.key});

  @override
  State<BalanceSheetPage> createState() => _BalanceSheetPageState();
}

class _BalanceSheetPageState extends State<BalanceSheetPage> {
  bool _showList = false;
  bool _isLoading = false;
  String? _errorMsg;

  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _destination = 'EXCEL';

  _BalanceSheetReport? _report;

  // Search
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
        'report_type': 'balance sheet',
        'sdate': _apiDate(_fromDate),
        'edate': _apiDate(_toDate),
      };

      debugPrint('[Balance Sheet] Request payload: $body');
      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        body: body,
      ).timeout(const Duration(seconds: 20));
      debugPrint('[Balance Sheet] Response: ${response.body}');

      if (response.statusCode == 200) {
        final parsed = jsonDecode(response.body);
        if (parsed['error'] == false) {
          setState(() {
            _report = _BalanceSheetReport.fromJson(parsed);
            _isLoading = false;
            _showList = true;
            _query = '';
            _searchCtrl.clear();
          });
        } else {
          setState(() {
            _errorMsg = parsed['message']?.toString() ?? 'Failed to load balance sheet data';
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
              'Balance Sheet',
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

  Widget _buildSectionTable(String title, List<_BalanceSheetItem> list, double total, Color headerColor, double sw) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: headerColor,
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                ),
                const Text(
                  'AMOUNT (₹)',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text('No records found', style: TextStyle(color: _AppColors.textMid, fontSize: 13))),
            )
          else
            Column(
              children: List.generate(list.length, (i) {
                final item = list[i];
                final isEven = i % 2 == 0;
                return Container(
                  color: isEven ? Colors.white : const Color(0xFFF8FAFC),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.label,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _AppColors.textDark),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.section,
                              style: const TextStyle(fontSize: 11, color: _AppColors.textMid),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        _fmtAmt(item.amount),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                      ),
                    ],
                  ),
                );
              }),
            ),
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFFECEFF4),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(8), bottomRight: Radius.circular(8)),
              border: Border(top: BorderSide(color: _AppColors.border, width: 1.5)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _AppColors.textDark),
                ),
                Text(
                  _fmtAmt(total),
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: headerColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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

    final rawLiabilities = _report?.liabilities ?? [];
    final filteredLiabilities = q.isEmpty
        ? rawLiabilities
        : rawLiabilities
            .where((r) =>
                r.label.toLowerCase().contains(q) ||
                r.section.toLowerCase().contains(q))
            .toList();

    final rawAssets = _report?.assets ?? [];
    final filteredAssets = q.isEmpty
        ? rawAssets
        : rawAssets
            .where((r) =>
                r.label.toLowerCase().contains(q) ||
                r.section.toLowerCase().contains(q))
            .toList();

    double calcLiabilityTotal = 0.0;
    for (final item in filteredLiabilities) {
      calcLiabilityTotal += item.amount;
    }

    double calcAssetTotal = 0.0;
    for (final item in filteredAssets) {
      calcAssetTotal += item.amount;
    }

    final displayLiabilityTotal = q.isEmpty ? (_report?.totalLiability ?? 0.0) : calcLiabilityTotal;
    final displayAssetTotal = q.isEmpty ? (_report?.totalAsset ?? 0.0) : calcAssetTotal;

    final int totalRecords = filteredLiabilities.length + filteredAssets.length;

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
                      'Balance Sheet',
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
                  onChanged: (v) => setState(() { _query = v; }),
                  style: TextStyle(fontSize: sw * 0.033, color: _AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: 'Search liabilities or assets...',
                    hintStyle: TextStyle(color: _AppColors.textLight, fontSize: sw * 0.030),
                    prefixIcon: Icon(Icons.search_rounded, size: sw * 0.042, color: _AppColors.textLight),
                    suffixIcon: _query.isNotEmpty ? GestureDetector(onTap: () => setState(() { _searchCtrl.clear(); _query = ''; }), child: Icon(Icons.close_rounded, size: sw * 0.038, color: _AppColors.textLight)) : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('$totalRecords records', style: const TextStyle(fontSize: 12, color: _AppColors.textLight, fontWeight: FontWeight.w500)),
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
              summaryItem('TOTAL LIABILITIES', displayLiabilityTotal, _AppColors.primaryLight),
              summaryItem('TOTAL ASSETS', displayAssetTotal, _AppColors.green),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _AppColors.border),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                _buildSectionTable('LIABILITIES', filteredLiabilities, displayLiabilityTotal, _AppColors.primaryLight, sw),
                _buildSectionTable('ASSETS', filteredAssets, displayAssetTotal, _AppColors.green, sw),
                const SizedBox(height: 24),
              ],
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
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _showList ? _viewListBody() : _addNewBody(),
      ),
    );
  }
}
