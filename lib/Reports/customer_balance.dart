import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import '../Services/report_export_service.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  CUSTOMER BALANCE PAGE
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

// ── Data Model ────────────────────────────────────────────────────────────────
class _BalanceItem {
  final int sno;
  final String id;
  final String name;
  final String mobile;
  final String address;
  final String ledgerType;
  final double pv;
  final double balance;

  const _BalanceItem({
    required this.sno,
    required this.id,
    required this.name,
    required this.mobile,
    required this.address,
    required this.ledgerType,
    required this.pv,
    required this.balance,
  });

  factory _BalanceItem.fromJson(Map<String, dynamic> json) =>
      _BalanceItem(
        sno: int.tryParse(json['sno']?.toString() ?? '') ?? 0,
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString().trim() ?? '',
        mobile: json['mobile']?.toString() ?? '',
        address: json['address']?.toString().trim() ?? '',
        ledgerType: json['ledger_type']?.toString() ?? '',
        pv: double.tryParse(json['pv']?.toString() ?? '') ?? 0,
        balance: double.tryParse(json['balance']?.toString() ?? '') ?? 0,
      );
}

class _CustomerBalanceReport {
  final double totalPv;
  final double totalBalance;
  final List<_BalanceItem> data;

  const _CustomerBalanceReport({
    required this.totalPv,
    required this.totalBalance,
    required this.data,
  });

  factory _CustomerBalanceReport.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List? ?? [];
    return _CustomerBalanceReport(
      totalPv: double.tryParse(json['total_pv']?.toString() ?? '') ?? 0,
      totalBalance: double.tryParse(json['total_balance']?.toString() ?? '') ?? 0,
      data: list.map((e) => _BalanceItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
// ── Page ──────────────────────────────────────────────────────────────────────
class CustomerBalancePage extends StatefulWidget {
  const CustomerBalancePage({super.key});
  @override
  State<CustomerBalancePage> createState() => _CustomerBalancePageState();
}

class _CustomerBalancePageState extends State<CustomerBalancePage> {
  // false = ADD NEW (filter form), true = VIEW LIST
  bool _showList = false;

  // Form fields
  String _orderOption = 'Ascending';
  String _balanceOption = 'With Balance';
  String? _ledgerType = '';
  String _destination = 'EXCEL';
  bool _isLoading = false;

  List<dynamic> _ledgerTypes = [];
  bool _loadingLedgerTypes = false;

  @override
  void initState() {
    super.initState();
    _fetchLedgerTypes();
  }

  Future<void> _fetchLedgerTypes() async {
    setState(() => _loadingLedgerTypes = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': '77',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '123' : deviceId,
        'lt': (lt == 0.0) ? '123' : lt.toString(),
        'ln': (ln == 0.0) ? '123' : ln.toString(),
        'form': 'sm_main_form_83',
        'select': 'id,name',
      };

      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _ledgerTypes = json['data'] as List? ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching ledger types: $e');
    } finally {
      if (mounted) setState(() => _loadingLedgerTypes = false);
    }
  }

  // Report results state
  _CustomerBalanceReport? _report;
  String? _errorMsg;

  // View list
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _currentPage = 0;
  static const int _pageSize = 10;

  Future<void> _fetchBalanceReport() async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final lType = _ledgerType ?? '';

      // balance_filter mapping: With Balance -> with_balance, Without Balance -> without_balance
      final balFilter = _balanceOption == 'With Balance' ? 'with_balance' : 'without_balance';

      // order_type mapping: Ascending -> asc, Descending -> desc
      final ordType = _orderOption == 'Ascending' ? 'asc' : 'desc';

      final body = {
        'type': '84',
        'cid': (cid == 0 || cid.toString().isEmpty) ? '' : cid.toString(),
        'device_id': (deviceId.isEmpty) ? '145' : deviceId,
        'lt': (lt == 0.0) ? '145' : lt.toString(),
        'ln': (ln == 0.0) ? '145' : ln.toString(),
        'report_type': 'customer balance',
        'ledger_type': lType,
        'balance_filter': balFilter,
        'order_type': ordType,
      };

      debugPrint('[Customer Balance] Request payload: $body');
      final response = await http
          .post(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'), body: body)
          .timeout(const Duration(seconds: 20));
      debugPrint('[Customer Balance] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          setState(() {
            _report = _CustomerBalanceReport.fromJson(json);
            _isLoading = false;
            _showList = true;
            _query = '';
            _currentPage = 0;
            _searchCtrl.clear();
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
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

  Widget _radioRow(
      List<MapEntry<String, String>> options,
      String groupValue,
      ValueChanged<String?> onChanged,
      ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: _AppColors.border),
    ),
    child: Row(
      children: options
          .map(
            (e) => Row(
          children: [
            Radio<String>(
              value: e.key,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: _AppColors.primaryLight,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            Text(
              e.value,
              style: const TextStyle(
                fontSize: 13.5,
                color: _AppColors.textDark,
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
      )
          .toList(),
    ),
  );

  // ── ADD NEW Body ───────────────────────────────────────────────────────────
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Order
        _lbl('Order'),
        _radioRow(
          [
            const MapEntry('Ascending', 'Ascending'),
            const MapEntry('Descending', 'Descending'),
          ],
          _orderOption,
              (v) => setState(() => _orderOption = v!),
        ),

        // Balance Option
        _lbl('Balance Filter'),
        _radioRow(
          [
            const MapEntry('With Balance', 'With Balance'),
            const MapEntry('Without Balance', 'Without Balance'),
          ],
          _balanceOption,
              (v) => setState(() => _balanceOption = v!),
        ),

        _lbl('Ledger Type'),
        _loadingLedgerTypes
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _AppColors.primaryLight),
                ),
              )
            : DropdownButtonFormField<String>(
                initialValue: _ledgerType,
                onChanged: (v) => setState(() => _ledgerType = v),
                isExpanded: true,
                hint: const Text(
                  'Select Option',
                  style: TextStyle(color: _AppColors.textLight, fontSize: 13.5),
                ),
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: _AppColors.textMid,
                ),
                style: const TextStyle(fontSize: 13.5, color: _AppColors.textDark),
                decoration: _dec(''),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Both', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)),
                  ..._ledgerTypes.map(
                    (e) => DropdownMenuItem(
                      value: e['id']?.toString() ?? '',
                      child: Text(e['name']?.toString() ?? '', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false),
                    ),
                  ),
                ],
              ),

        // Destination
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
            onPressed: _isLoading
                ? null
                : _fetchBalanceReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: _AppColors.primaryLight,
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

  // ── VIEW LIST Body ─────────────────────────────────────────────────────────
  String _fmtAmt(double amt) {
    final parts = amt.toStringAsFixed(0);
    String result = '';
    int count = 0;
    for (int i = parts.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
      result = parts[i] + result;
      count++;
    }
    return 'Rs. $result';
  }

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
      }) => Padding(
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

  Widget _buildTotalRow() {
    final double totalBalance = _report?.totalBalance ?? 0.0;
    return Padding(
      padding: const EdgeInsets.only(right: 14, bottom: 14, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'TOTAL :  ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.textMid,
                  ),
                ),
                Text(
                  _fmtAmt(totalBalance),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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
                onPressed: _currentPage > 0
                    ? () => setState(() => _currentPage--)
                    : null,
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

  // ── Back bar shown at top of VIEW LIST ────────────────────────────────────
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
            _showList = false;   // â† go back to ADD NEW
          }),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 48.0),
              child: const Text(
                'Balance',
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

  Widget _viewListBody() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final q = _query.toLowerCase().trim();
    final rawList = _report?.data ?? [];
    final list = q.isEmpty
        ? rawList
        : rawList
        .where(
          (r) =>
      r.name.toLowerCase().contains(q) ||
          r.ledgerType.toLowerCase().contains(q) ||
          r.mobile.contains(q),
    )
        .toList();

    int startIndex = _currentPage * _pageSize;
    if (startIndex >= list.length) {
      _currentPage = 0;
      startIndex = 0;
    }
    final endIndex = (startIndex + _pageSize) < list.length
        ? (startIndex + _pageSize)
        : list.length;
    final pageList =
    list.isEmpty ? <_BalanceItem>[] : list.sublist(startIndex, endIndex);

    return SingleChildScrollView(
      key: const ValueKey('viewList'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // ── Back button bar ──
          _backBar(),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          // Search bar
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
                  hintText: 'Search customer, ledger type...',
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
            padding: EdgeInsets.fromLTRB(
                sw * 0.040, 0, sw * 0.040, sh * 0.010),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${list.length} record${list.length == 1 ? '' : 's'}',
                  style: TextStyle(
                      fontSize: sw * 0.030, color: _AppColors.textLight),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _AppColors.border),

          list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No records found',
                      style: TextStyle(
                        fontSize: sw * 0.034,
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
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2.2),
                              1: FlexColumnWidth(1.6),
                              2: FlexColumnWidth(1.6),
                              3: FlexColumnWidth(1.4),
                            },
                            border: TableBorder(
                              horizontalInside: BorderSide(
                                color: _AppColors.border,
                                width: 1,
                              ),
                              verticalInside: BorderSide(
                                color: _AppColors.border,
                                width: 1,
                              ),
                            ),
                            children: [
                              TableRow(
                                decoration: const BoxDecoration(
                                  color: _AppColors.primary,
                                ),
                                children: [
                                  _buildHeaderCell('Name'),
                                  _buildHeaderCell('Mobile'),
                                  _buildHeaderCell('Address'),
                                  _buildHeaderCell('Amount',
                                      alignRight: true),
                                ],
                              ),
                              for (int i = 0; i < pageList.length; i++)
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: i % 2 == 0
                                        ? Colors.white
                                        : const Color(0xFFF8FAFC),
                                  ),
                                  children: [
                                    _buildDataCell(
                                        pageList[i].name,
                                        isBold: true),
                                    _buildDataCell(
                                        pageList[i].mobile),
                                    _buildDataCell(
                                        pageList[i].address),
                                    _buildDataCell(
                                      _fmtAmt(
                                          pageList[i].balance),
                                      alignRight: true,
                                      color: _AppColors.primary,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildTotalRow(),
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
