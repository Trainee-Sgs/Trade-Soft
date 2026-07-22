import 'dart:convert';
import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';

// ── Reuse AppColors from your existing code ──────────────────────────────────
class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Color(0xFFF0F4F8);
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFAABBCC);
  static const border       = Color(0xFFE2E8F0);
  static const cyan         = Color(0xFF17A2B8);
  static const green        = Color(0xFF28A745);
  static const red          = Color(0xFFDC3545);
}

// ── Model ────────────────────────────────────────────────────────────────────
class CashBankAccount {
  final int    sNo;
  final String name;
  final double balance;

  const CashBankAccount({
    required this.sNo,
    required this.name,
    required this.balance,
  });
}

// ══════════════════════════════════════════════════════════════════════════════
//  CASH & BANK BALANCE PAGE
// ══════════════════════════════════════════════════════════════════════════════
class CashBankBalancePage extends StatefulWidget {
  const CashBankBalancePage({super.key});

  @override
  State<CashBankBalancePage> createState() => _CashBankBalancePageState();
}

class _CashBankBalancePageState extends State<CashBankBalancePage> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  List<CashBankAccount> _accounts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchBalanceData();
  }

  Future<void> _fetchBalanceData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cid      = await SessionManager.getCid();
      final uid      = await SessionManager.getUid();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();

      final body = {
        'cid':       (cid != 0 ? cid : '').toString(),
        'type':      '86',
        'device_id': deviceId.isNotEmpty ? deviceId : '123',
        'lt':        (lt != 0.0 ? lt : 123.0).toString(),
        'ln':        (ln != 0.0 ? ln : 987.0).toString(),
        'uid':       uid.isNotEmpty ? uid : '2',
      };

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] ?? [];
          final List<CashBankAccount> fetched = [];
          for (int i = 0; i < data.length; i++) {
            final item = data[i];
            fetched.add(CashBankAccount(
              sNo: i + 1,
              name: item['name']?.toString() ?? '',
              balance: double.tryParse(item['balance']?.toString() ?? '0') ?? 0.0,
            ));
          }
          setState(() {
            _accounts = fetched;
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = json['message'] ?? 'Failed to load balance data';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _error = 'Server returned code: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to connect. Please try again.';
        _isLoading = false;
      });
    }
  }

  List<CashBankAccount> get _filtered {
    if (_query.trim().isEmpty) return _accounts;
    final q = _query.toLowerCase();
    return _accounts.where((a) => a.name.toLowerCase().contains(q)).toList();
  }

  double get _totalBalance =>
      _filtered.fold(0.0, (sum, a) => sum + a.balance);

  String _fmtAmt(double v) {
    final neg = v < 0;
    final abs = v.abs();
    final str = abs.toStringAsFixed(2);
    return '${neg ? '-' : ''}$str';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final padH       = sw * 0.040;
    final padV       = sh * 0.012;
    final fontTitle  = sw * 0.042;
    final fontHeader = sw * 0.030;
    final fontCell   = sw * 0.031;
    final fontTotal  = sw * 0.033;
    final radiusSm   = sw * 0.012;

    final list = _filtered;

    // ── Accent gradient line ──
    Widget accentLine() => Container(
      height: sh * 0.004,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [AppColors.primaryLight, AppColors.cyan]),
      ),
    );

    // ── Top toolbar: search only ──
    Widget toolbar() => Padding(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV * 0.5),
      child: Row(
        children: [
          // Search field (full width now)
          Expanded(
            child: Container(
              height: sh * 0.048,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(radiusSm),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  )
                ],
              ),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(
                    fontSize: fontCell, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: 'Search',
                  hintStyle: TextStyle(
                      color: AppColors.textLight, fontSize: fontCell),
                  prefixIcon: Icon(Icons.search_rounded,
                      size: sw * 0.042, color: AppColors.textLight),
                  suffixIcon: _query.isNotEmpty
                      ? GestureDetector(
                    onTap: () => setState(() {
                      _searchCtrl.clear();
                      _query = '';
                    }),
                    child: Icon(Icons.close_rounded,
                        size: sw * 0.038, color: AppColors.textLight),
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
    );

    // ── Table header row ──
    Widget tableHeader() => Container(
      color: const Color(0xFF1A4A7A),
      padding: EdgeInsets.symmetric(
          horizontal: padH, vertical: sh * 0.014),
      child: Row(
        children: [
          SizedBox(
            width: sw * 0.140,
            child: Text('S.No',
                style: TextStyle(
                    fontSize: fontHeader,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
                textAlign: TextAlign.center),
          ),
          Expanded(
            child: Text('NAME',
                style: TextStyle(
                    fontSize: fontHeader,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
          Text('BALANCE',
              style: TextStyle(
                  fontSize: fontHeader,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ],
      ),
    );

    // ── Single table row ──
    Widget tableRow(CashBankAccount acc, int index) {
      final isEven   = index % 2 == 0;
      final isNeg    = acc.balance < 0;
      final amtColor = isNeg ? AppColors.red : AppColors.textDark;

      return Container(
        color: isEven ? Colors.white : AppColors.bg,
        padding: EdgeInsets.symmetric(
            horizontal: padH, vertical: sh * 0.014),
        child: Row(
          children: [
            SizedBox(
              width: sw * 0.120,
              child: Text('${acc.sNo}',
                  style: TextStyle(
                      fontSize: fontCell, color: AppColors.textMid),
                  textAlign: TextAlign.center),
            ),
            Expanded(
              child: Text(acc.name,
                  style: TextStyle(
                      fontSize: fontCell, color: AppColors.textDark)),
            ),
            Text(
              _fmtAmt(acc.balance),
              style: TextStyle(
                  fontSize: fontCell,
                  fontWeight: FontWeight.w600,
                  color: amtColor),
            ),
          ],
        ),
      );
    }

    // ── Total row (shown just after the last filtered item) ──
    Widget totalRow() => Container(
      decoration: const BoxDecoration(
        color: Color(0xFFEAF1FB),
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1.5),
          bottom: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      padding: EdgeInsets.symmetric(
          horizontal: padH, vertical: sh * 0.014),
      child: Row(
        children: [
          SizedBox(width: sw * 0.120),
          Expanded(
            child: Text(
              'Total :',
              style: TextStyle(
                fontSize: fontTotal,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryLight,
              ),
            ),
          ),
          Text(
            _fmtAmt(_totalBalance),
            style: TextStyle(
              fontSize: fontTotal,
              fontWeight: FontWeight.w800,
              color: AppColors.textMid,
            ),
          ),
        ],
      ),
    );

    // ── Bottom action buttons: Download | Share ──
    Widget bottomButtons() => Container(
      padding: EdgeInsets.fromLTRB(padH, sh * 0.014, padH, padV),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Download button
          Expanded(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                height: sh * 0.052,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(radiusSm),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download,
                        color: Colors.white, size: sw * 0.042),
                    SizedBox(width: sw * 0.020),
                    Text(
                      'Download',
                      style: TextStyle(
                        fontSize: fontCell,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: sw * 0.030),
          // Share button
          Expanded(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                height: sh * 0.052,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(radiusSm),
                  border: Border.all(
                    color: AppColors.primaryLight,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.share_rounded,
                        color: AppColors.primaryLight, size: sw * 0.042),
                    SizedBox(width: sw * 0.020),
                    Text(
                      'Share',
                      style: TextStyle(
                        fontSize: fontCell,
                        fontWeight: FontWeight.w700,
                        color:  AppColors.primaryLight,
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

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Accent line ──
            accentLine(),

            // ── Page title ──
            Padding(
              padding: EdgeInsets.fromLTRB(padH, sh * 0.018, padH, 0),
              child: Text(
                'Cash & Bank Balance',
                style: TextStyle(
                  fontSize: fontTitle,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: 0.2,
                ),
              ),
            ),

            // ── Toolbar (search only) ──
            toolbar(),

            // ── Table ──
            Expanded(
              child: Column(
                children: [
                  // Header
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: AppColors.border, width: 1),
                        bottom: BorderSide(color: AppColors.border, width: 1),
                      ),
                    ),
                    child: tableHeader(),
                  ),

                  // Rows + total inline
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primaryLight))
                        : _error != null
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _error!,
                                      style: TextStyle(fontSize: fontCell, color: AppColors.red),
                                    ),
                                    SizedBox(height: sh * 0.02),
                                    ElevatedButton(
                                      onPressed: _fetchBalanceData,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              )
                            : list.isEmpty
                                ? Center(
                                    child: Text(
                                      'No accounts found',
                                      style: TextStyle(
                                          fontSize: fontCell,
                                          color: AppColors.textLight),
                                    ),
                                  )
                        : ListView.builder(
                      // +1 for the total row appended after last item
                      itemCount: list.length + 1,
                      itemBuilder: (_, i) {
                        if (i == list.length) {
                          // Total row right after last account
                          return totalRow();
                        }
                        return Column(
                          children: [
                            tableRow(list[i], i),
                            const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.border),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ── Bottom buttons: Download | Share ──
            bottomButtons(),
          ],
        ),
      ),
    );
  }
}