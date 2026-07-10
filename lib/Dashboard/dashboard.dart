import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';

class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryMid   = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Colors.white;
  static const cardBg       = Colors.white;
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF4A6380);
  static const textLight    = Color(0xFF8BA3BC);
  static const success      = Color(0xFF2E7D32);
  static const green        = Color(0xFF43A047);
}

// ── Filter Period ──────────────────────────────────────────────────────────────
enum FilterPeriod { all, day}

extension FilterPeriodExt on FilterPeriod {
  String get label {
    switch (this) {
      case FilterPeriod.all:         return 'All';
      case FilterPeriod.day:         return 'Day';
      // case FilterPeriod.monthly:     return 'Monthly';
      // case FilterPeriod.threeMonths: return '3 Months';
      // case FilterPeriod.sixMonths:   return '6 Months';
      // case FilterPeriod.yearly:      return 'Yearly';
    }
  }

  String get apiValue {
    switch (this) {
      case FilterPeriod.all:         return 'all';
      case FilterPeriod.day:         return 'day';
      // case FilterPeriod.monthly:     return 'monthly';
      // case FilterPeriod.threeMonths: return '3months';
      // case FilterPeriod.sixMonths:   return '6months';
      // case FilterPeriod.yearly:      return 'yearly';
    }
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _apiData;
  FilterPeriod _selectedPeriod = FilterPeriod.day;
  DateTime _selectedDate = DateTime.now();
  String _userName = '';
  String? _cashBalance;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primaryLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _fetchDashboardData();
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _fetchDashboardData() async {
    setState(() {
      _isLoading = true;
      _error     = null;
    });

    try {
      final cid      = await SessionManager.getCid();
      final uid      = await SessionManager.getUid();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();
      final userName = await SessionManager.getUserName();

      final dateStr = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";

      final body = {
        'cid':       (cid != 0 ? cid : '').toString(),
        'type':      '87',
        'device_id': deviceId.isNotEmpty ? deviceId : '123',
        'lt':        (lt != 0.0 ? lt : 123.0).toString(),
        'ln':        (ln != 0.0 ? ln : 987.0).toString(),
        'uid':       uid.isNotEmpty ? uid : '2',
        'filter':    _selectedPeriod.apiValue,
        if (_selectedPeriod != FilterPeriod.all) 'date': dateStr,
      };

      final body86 = {
        'cid':       (cid != 0 ? cid : '').toString(),
        'type':      '86',
        'device_id': deviceId.isNotEmpty ? deviceId : '123',
        'lt':        (lt != 0.0 ? lt : 123.0).toString(),
        'ln':        (ln != 0.0 ? ln : 987.0).toString(),
        'uid':       uid.isNotEmpty ? uid : '2',
      };

      final responses = await Future.wait([
        http.post(
          Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body,
        ).timeout(const Duration(seconds: 15)),
        http.post(
          Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: body86,
        ).timeout(const Duration(seconds: 15)),
      ]);

      final response = responses[0];
      final response86 = responses[1];

      if (response.statusCode == 200 && response86.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        final Map<String, dynamic> json86 = jsonDecode(response86.body);
        
        if (json['error'] == false) {
          setState(() {
            _apiData   = json;
            _cashBalance = json86['error'] == false ? json86['totalbalance']?.toString() : null;
            _error     = null;
            _isLoading = false;
            _userName  = userName;
          });
        } else {
          setState(() {
            _error     = json['message'] ?? 'Failed to load dashboard data';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _error     = 'Server returned code: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('DASHBOARD API ERROR: $e');
      setState(() {
        _error     = 'Failed to connect. Please try again.';
        _isLoading = false;
      });
    }
  }

  String _fmtAmt(dynamic amt) {
    if (amt == null) return '₹0.00';
    final parsed     = double.tryParse(amt.toString()) ?? 0.0;
    final isNegative = parsed < 0;
    final absAmt     = parsed.abs();
    final parts      = absAmt.toStringAsFixed(2).split('.');
    final intPart    = parts[0];
    String result    = '';
    int count        = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
      result = intPart[i] + result;
      count++;
    }
    final formatted = '$result.${parts[1]}';
    return isNegative ? '-₹$formatted' : '₹$formatted';
  }

  void _onPeriodSelected(FilterPeriod period) {
    if (period != _selectedPeriod) {
      setState(() => _selectedPeriod = period);
      _fetchDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq         = MediaQuery.of(context);
    final sw         = mq.size.width;
    final sh         = mq.size.height;
    final outerPad   = sw * 0.040;
    final sectionGap = sh * 0.022;
    final cardGap    = sh * 0.014;
    final cardRowGap = sw * 0.028;

    Widget row(List<Widget> cards) => Row(
      children: [
        Expanded(child: cards[0]),
        SizedBox(width: cardRowGap),
        Expanded(child: cards[1]),
      ],
    );

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryLight),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.redAccent, size: 60),
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _fetchDashboardData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data             = _apiData ?? {};
    final totalSales       = _fmtAmt(data['total_sales']);
    final totalCashSales   = _fmtAmt(data['total_cash_sales']);
    final totalReceipt     = _fmtAmt(data['total_receipt']);
    final totalCreditSales = _fmtAmt(data['total_credit_sales']);
    final totalPayment     = _fmtAmt(data['total_payment']);
    final customerBalance  = _fmtAmt(data['customer_balance']);
    final supplierBalance  = _fmtAmt(data['supplier_balance']);
    final totalCount       = (data['total_count'] ?? 0).toString();
    final totalCustomers   =
        int.tryParse(data['total_customers']?.toString() ?? '0') ?? 0;
    final totalSuppliers   =
        int.tryParse(data['total_suppliers']?.toString() ?? '0') ?? 0;

    final topPadding = mq.padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Blue Header Container ───────────────────────────────────
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryMid],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(36),
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(16, topPadding + 16, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row (Menu icon & Title)
                      Row(
                        children: [
                          Builder(
                            builder: (scaffoldContext) => GestureDetector(
                              onTap: () => Scaffold.of(scaffoldContext).openDrawer(),
                              child: const Icon(
                                Icons.menu_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Text(
                            'Dashboard',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      // Welcome Back Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Welcome Back !!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      // Three Header Cards
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _HeaderSmallCard(
                              icon: Icons.people_rounded,
                              value: totalCustomers.toString(),
                              label: 'Customers',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: _HeaderSmallCard(
                              icon: Icons.local_shipping_rounded,
                              value: totalSuppliers.toString(),
                              label: 'Suppliers',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 4,
                            child: _HeaderSmallCard(
                              icon: Icons.payments_rounded,
                              value: _cashBalance != null ? _fmtAmt(_cashBalance) : '-',
                              label: 'Cash Balance',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // ── Body Content ─────────────────────────────────────────────
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchDashboardData,
                    color: AppColors.primaryLight,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Padding(
                  padding: EdgeInsets.fromLTRB(outerPad, 20, outerPad, outerPad + mq.padding.bottom + 80),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sales Summary with Filter Period Label
                      _SectionLabelWithFilter(
                        label: 'Sales Summary',
                        sw: sw,
                        selected: _selectedPeriod,
                        onSelected: _onPeriodSelected,
                        formattedDate: _fmtDate(_selectedDate),
                        onDatePickerTap: _pickDate,
                      ),
                      const SizedBox(height: 16),
                      row([
                        _WaveCard(
                          title: 'Total Sales',
                          value: totalSales,
                          icon: Icons.shopping_bag_rounded,
                          cardColor: const Color(0xFFE8F5E9),
                          waveColor: const Color(0xFFC8E6C9),
                          iconBg: const Color(0xFF43A047),
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                        _WaveCard(
                          title: 'Total Cash Sales',
                          value: totalCashSales,
                          icon: Icons.payments_rounded,
                          cardColor: const Color(0xFFE3F0FF),
                          waveColor: const Color(0xFFBBD6F5),
                          iconBg: AppColors.primaryLight,
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                      ]),
                      const SizedBox(height: 16),
                      row([
                        _WaveCard(
                          title: 'Total Receipt',
                          value: totalReceipt,
                          icon: Icons.receipt_long_rounded,
                          cardColor: const Color(0xFFF3E5F5),
                          waveColor: const Color(0xFFE1BEE7),
                          iconBg: const Color(0xFF7B1FA2),
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                        _WaveCard(
                          title: 'Total Credit Sales',
                          value: totalCreditSales,
                          icon: Icons.credit_card_rounded,
                          cardColor: const Color(0xFFFFF8E1),
                          waveColor: const Color(0xFFFFECB3),
                          iconBg: const Color(0xFFF57F17),
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                      ]),
                      const SizedBox(height: 24),
                      _SectionLabel('Finance', sw: sw),
                      const SizedBox(height: 16),
                      row([
                        _WaveCard(
                          title: 'Total Payment',
                          value: totalPayment,
                          icon: Icons.account_balance_wallet_rounded,
                          cardColor: const Color(0xFFE3F2FD),
                          waveColor: const Color(0xFFBBDEFB),
                          iconBg: AppColors.primaryMid,
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                        _WaveCard(
                          title: 'Customer Balance',
                          value: customerBalance,
                          icon: Icons.person_pin_rounded,
                          cardColor: const Color(0xFFFCE4EC),
                          waveColor: const Color(0xFFF8BBD0),
                          iconBg: const Color(0xFFC62828),
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                      ]),
                      const SizedBox(height: 16),
                      row([
                        _WaveCard(
                          title: 'Supplier Balance',
                          value: supplierBalance,
                          icon: Icons.local_shipping_rounded,
                          cardColor: const Color(0xFFF1F8E9),
                          waveColor: const Color(0xFFDCEDC8),
                          iconBg: AppColors.green,
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                        _WaveCard(
                          title: 'Total Sales Count',
                          value: totalCount,
                          icon: Icons.bar_chart_rounded,
                          cardColor: const Color(0xFFE8EAF6),
                          waveColor: const Color(0xFFC5CAE9),
                          iconBg: const Color(0xFF3949AB),
                          textColor: AppColors.textDark,
                          sw: sw, sh: sh,
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Label with Filter Icon + Overlay Dropdown ─────────────────────────
class _SectionLabelWithFilter extends StatefulWidget {
  final String label;
  final double sw;
  final FilterPeriod selected;
  final ValueChanged<FilterPeriod> onSelected;
  final String formattedDate;
  final VoidCallback onDatePickerTap;

  const _SectionLabelWithFilter({
    required this.label,
    required this.sw,
    required this.selected,
    required this.onSelected,
    required this.formattedDate,
    required this.onDatePickerTap,
  });

  @override
  State<_SectionLabelWithFilter> createState() =>
      _SectionLabelWithFilterState();
}

class _SectionLabelWithFilterState extends State<_SectionLabelWithFilter>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggleDropdown() {
    if (_isOpen) {
      _closeDropdown();
    } else {
      _openDropdown();
    }
  }

  void _openDropdown() {
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) => _DropdownOverlay(
        layerLink: _layerLink,
        fadeAnim: _fadeAnim,
        selected: widget.selected,
        sw: widget.sw,
        onSelected: (period) {
          _closeDropdown();
          widget.onSelected(period);
        },
        onDismiss: _closeDropdown,
      ),
    );
    overlay.insert(_overlayEntry!);
    _animCtrl.forward(from: 0);
    setState(() => _isOpen = true);
  }

  void _closeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) {
      _animCtrl.reverse();
      setState(() => _isOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw        = widget.sw;
    final barW      = sw * 0.010;
    final barH      = sw * 0.045;
    final barRadius = sw * 0.005;
    final barGap    = sw * 0.020;
    final fontSize  = sw * 0.038;
    final iconSize  = sw * 0.052;
    final chipH     = sw * 0.060;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CompositedTransformTarget(
          link: _layerLink,
          child: Row(
            children: [
              // left accent bar
              Container(
                width: barW,
                height: barH,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(barRadius),
                ),
              ),
              SizedBox(width: barGap),
              // label
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              // selected period chip + filter icon button
              GestureDetector(
                onTap: _toggleDropdown,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: chipH,
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.028),
                  decoration: BoxDecoration(
                    color: _isOpen
                        ? AppColors.primaryLight
                        : AppColors.primaryLight.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(sw * 0.030),
                    border: Border.all(
                      color: AppColors.primaryLight.withOpacity(0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.selected.label,
                        style: TextStyle(
                          fontSize: sw * 0.030,
                          fontWeight: FontWeight.w600,
                          color: _isOpen ? Colors.white : AppColors.primaryLight,
                        ),
                      ),
                      SizedBox(width: sw * 0.014),
                      Icon(
                        Icons.filter_list_rounded,
                        size: iconSize,
                        color: _isOpen ? Colors.white : AppColors.primaryLight,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.selected == FilterPeriod.day) ...[
          SizedBox(height: sw * 0.018),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Date selection chip
              GestureDetector(
                onTap: widget.onDatePickerTap,
                child: Container(
                  height: chipH,
                  padding: EdgeInsets.symmetric(horizontal: sw * 0.028),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(sw * 0.030),
                    border: Border.all(
                      color: AppColors.primaryLight.withOpacity(0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.formattedDate,
                        style: TextStyle(
                          fontSize: sw * 0.030,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryLight,
                        ),
                      ),
                      SizedBox(width: sw * 0.014),
                      Icon(
                        Icons.calendar_today_rounded,
                        size: sw * 0.035,
                        color: AppColors.primaryLight,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ── Dropdown Overlay ───────────────────────────────────────────────────────────
class _DropdownOverlay extends StatelessWidget {
  final LayerLink layerLink;
  final Animation<double> fadeAnim;
  final FilterPeriod selected;
  final double sw;
  final ValueChanged<FilterPeriod> onSelected;
  final VoidCallback onDismiss;

  const _DropdownOverlay({
    required this.layerLink,
    required this.fadeAnim,
    required this.selected,
    required this.sw,
    required this.onSelected,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // tap outside to dismiss
        Positioned.fill(
          child: GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.translucent,
            child: const SizedBox.expand(),
          ),
        ),
        // dropdown positioned below the chip (right-aligned)
        CompositedTransformFollower(
          link: layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, sw * 0.068),
          targetAnchor: Alignment.topRight,
          followerAnchor: Alignment.topRight,
          child: FadeTransition(
            opacity: fadeAnim,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: sw * 0.44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(sw * 0.030),
                  border: Border.all(
                    color: AppColors.primaryLight.withOpacity(0.20),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.14),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(sw * 0.030),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: FilterPeriod.values.map((period) {
                      final isSelected = period == selected;
                      final isLast =
                          period == FilterPeriod.values.last;
                      return _DropdownItem(
                        period: period,
                        isSelected: isSelected,
                        isLast: isLast,
                        sw: sw,
                        onTap: () => onSelected(period),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownItem extends StatelessWidget {
  final FilterPeriod period;
  final bool isSelected;
  final bool isLast;
  final double sw;
  final VoidCallback onTap;

  const _DropdownItem({
    required this.period,
    required this.isSelected,
    required this.isLast,
    required this.sw,
    required this.onTap,
  });

  IconData get _icon {
    switch (period) {
      case FilterPeriod.all:         return Icons.all_inclusive_rounded;
      case FilterPeriod.day:         return Icons.today_rounded;
      // case FilterPeriod.monthly:     return Icons.calendar_month_rounded;
      // case FilterPeriod.threeMonths: return Icons.date_range_rounded;
      // case FilterPeriod.sixMonths:   return Icons.calendar_view_month_rounded;
      // case FilterPeriod.yearly:      return Icons.event_note_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: sw * 0.036,
          vertical: sw * 0.030,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryLight.withOpacity(0.08)
              : Colors.transparent,
          border: isLast
              ? null
              : Border(
            bottom: BorderSide(
              color: AppColors.textLight.withOpacity(0.25),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              _icon,
              size: sw * 0.045,
              color: isSelected
                  ? AppColors.primaryLight
                  : AppColors.textMid,
            ),
            SizedBox(width: sw * 0.026),
            Text(
              period.label,
              style: TextStyle(
                fontSize: sw * 0.034,
                fontWeight:
                isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? AppColors.primaryLight
                    : AppColors.textDark,
              ),
            ),
            if (isSelected) ...[
              const Spacer(),
              Icon(
                Icons.check_rounded,
                size: sw * 0.042,
                color: AppColors.primaryLight,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Summary Strip ──────────────────────────────────────────────────────────────
class _SummaryStrip extends StatelessWidget {
  final double sw, sh;
  final int customersCount;
  final int suppliersCount;

  const _SummaryStrip({
    required this.sw,
    required this.sh,
    required this.customersCount,
    required this.suppliersCount,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _StripItem(icon: Icons.account_balance_wallet_rounded, label: 'Cash Balance', value: '₹3.57 Cr'),
      _StripItem(icon: Icons.people_rounded,                 label: 'Customers',    value: customersCount.toString()),
      _StripItem(icon: Icons.local_shipping_rounded,         label: 'Suppliers',    value: suppliersCount.toString()),
      _StripItem(icon: Icons.account_balance_rounded,        label: 'Bank Balance', value: '₹1.37 Cr'),
    ];

    final pad        = sw * 0.028;
    final radius     = sw * 0.040;
    final iconSize   = sw * 0.055;
    final valFont    = sw * 0.036;
    final lblFont    = sw * 0.026;
    final iconBoxW   = sw * 0.100;
    final iconBoxH   = sw * 0.100;
    final iconBoxRad = sw * 0.028;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          return Expanded(
            child: Column(
              children: [
                Container(
                  width: iconBoxW,
                  height: iconBoxH,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(iconBoxRad),
                  ),
                  child: Icon(item.icon, color: Colors.white, size: iconSize),
                ),
                SizedBox(height: sh * 0.006),
                Text(
                  item.value,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: valFont,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                Text(
                  item.label,
                  style: TextStyle(color: Colors.white70, fontSize: lblFont),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StripItem {
  final IconData icon;
  final String label;
  final String value;
  const _StripItem({required this.icon, required this.label, required this.value});
}

// ── Wave Card ──────────────────────────────────────────────────────────────────
class _WaveCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color cardColor;
  final Color waveColor;
  final Color iconBg;
  final Color textColor;
  final double sw, sh;

  const _WaveCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.cardColor,
    required this.waveColor,
    required this.iconBg,
    required this.textColor,
    required this.sw,
    required this.sh,
  });

  @override
  Widget build(BuildContext context) {
    final cardRadius  = sw * 0.040;
    final cardPadH    = sw * 0.036;
    final cardPadTop  = sh * 0.016;
    final cardPadBot  = sh * 0.010;
    final iconBoxSize = sw * 0.110;
    final iconBoxRad  = sw * 0.030;
    final iconSize    = sw * 0.058;
    final titleFont   = sw * 0.030;
    final valueFont   = sw * 0.042;
    final waveHeight  = sh * 0.060;

    return ClipRRect(
      borderRadius: BorderRadius.circular(cardRadius),
      child: Container(
        color: cardColor,
        child: Stack(
          children: [
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: waveHeight,
              child: CustomPaint(
                painter: _WavePainter(color: waveColor),
                child: const SizedBox.expand(),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  cardPadH, cardPadTop, cardPadH, cardPadBot),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: titleFont,
                            color: AppColors.textMid,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: sw * 0.010),
                      Container(
                        width: iconBoxSize,
                        height: iconBoxSize,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(iconBoxRad),
                        ),
                        child: Icon(icon, color: Colors.white, size: iconSize),
                      ),
                    ],
                  ),
                  SizedBox(height: sh * 0.010),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: valueFont,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      letterSpacing: -0.3,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: sh * 0.008),
                  SizedBox(height: waveHeight * 0.4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Wave Painter ───────────────────────────────────────────────────────────────
class _WavePainter extends CustomPainter {
  final Color color;
  const _WavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height * 0.5);
    path.cubicTo(
      size.width * 0.25, size.height * 0.1,
      size.width * 0.55, size.height * 0.9,
      size.width, size.height * 0.35,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);

    final paint2 = Paint()
      ..color = color.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final path2 = Path();
    path2.moveTo(0, size.height * 0.75);
    path2.cubicTo(
      size.width * 0.30, size.height * 0.35,
      size.width * 0.65, size.height * 0.95,
      size.width, size.height * 0.55,
    );
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}

// ── Section Label (plain — for Finance section) ────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final double sw;
  const _SectionLabel(this.label, {required this.sw});

  @override
  Widget build(BuildContext context) {
    final barW      = sw * 0.010;
    final barH      = sw * 0.045;
    final barRadius = sw * 0.005;
    final barGap    = sw * 0.020;
    final fontSize  = sw * 0.038;

    return Row(
      children: [
        Container(
          width: barW,
          height: barH,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(barRadius),
          ),
        ),
        SizedBox(width: barGap),
        Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

// ── Header Small Card (for Blue Container in Dashboard) ──────────────────────────
class _HeaderSmallCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _HeaderSmallCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
