import 'dart:convert';
import 'Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'Splash/login_screen.dart';
import 'restart_widget.dart';

// ── Theme Notifier ─────────────────────────────────────────────────────────────
class ThemeNotifier extends ValueNotifier<ThemeMode> {
  ThemeNotifier() : super(ThemeMode.light);
  void toggle() {
    value = value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }
  bool get isDark => value == ThemeMode.dark;
}

final themeNotifier = ThemeNotifier();

// ── App Colors (fixed — drawer never changes color) ────────────────────────────
class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryMid   = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const drawerBg     = Colors.white;
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF4A6380);
  static const textLight    = Color(0xFF8BA3BC);
  static const border       = Color(0xFFE2E8F0);
  static const activeItem   = Color(0x1F2B6CB0);
  static const expandedBg   = Color(0x0F0D2B4E);
}

// ── Drawer ─────────────────────────────────────────────────────────────────────
class AppDrawer extends StatefulWidget {
  final String currentPage;
  final void Function(String) onNavigate;

  const AppDrawer({super.key, required this.currentPage, required this.onNavigate});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> with SingleTickerProviderStateMixin {
  String? _openSection;
  String? _openNestedSection;
  bool    _isDark        = themeNotifier.isDark;
  bool    _themeExpanded = false;

  // Switch Company state
  bool   _isSwitching       = false;
  int?   _activeCid;
  String _activeCompanyName = '';

  static const String _apiUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  late final AnimationController _themeAnimCtrl;
  late final Animation<double>    _themeExpandAnim;

  @override
  void initState() {
    super.initState();
    themeNotifier.addListener(_onThemeChanged);
    _themeAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _themeExpandAnim = CurvedAnimation(
      parent: _themeAnimCtrl,
      curve: Curves.easeOutCubic,
    );
    _loadActiveCid();
  }

  Future<void> _loadActiveCid() async {
    final cid = await SessionManager.getCid();
    if (mounted) setState(() => _activeCid = cid);
  }

  @override
  void dispose() {
    themeNotifier.removeListener(_onThemeChanged);
    _themeAnimCtrl.dispose();
    super.dispose();
  }

  void _onThemeChanged() => setState(() => _isDark = themeNotifier.isDark);

  void _toggleThemePanel() {
    setState(() => _themeExpanded = !_themeExpanded);
    _themeExpanded ? _themeAnimCtrl.forward() : _themeAnimCtrl.reverse();
  }

  void _toggleSection(String section) {
    setState(() {
      _openSection       = _openSection == section ? null : section;
      _openNestedSection = null;
    });
  }

  void _toggleNestedSection(String section) {
    setState(() {
      _openNestedSection = _openNestedSection == section ? null : section;
    });
  }

  // ── Switch Company API ────────────────────────────────────────────────────
  Future<void> _switchCompany(int newCid) async {
    if (_isSwitching) return;
    setState(() => _isSwitching = true);

    try {
      final uid      = await SessionManager.getUid();
      final lt       = await SessionManager.getLt();
      final ln       = await SessionManager.getLn();
      final deviceId = await SessionManager.getDeviceId();

      final body = {
        'type':      '94',
        'uid':       uid.isNotEmpty ? uid : '387953',
        'ln':        (ln  != 0.0 ? ln  : 145.0).toString(),
        'lt':        (lt  != 0.0 ? lt  : 145.0).toString(),
        'device_id': deviceId.isNotEmpty ? deviceId : '123',
        'cid':       newCid.toString(),
      };

      final response = await HttpService.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('SWITCH COMPANY STATUS: ${response.statusCode}');
      debugPrint('SWITCH COMPANY BODY  : ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['error'] == false) {
          // Persist new CID
          await SessionManager.saveCid(newCid);

          // Extract company name from company_map
          final companyMap = data['company_map'] as List<dynamic>? ?? [];
          final matched = companyMap.firstWhere(
            (e) => e['cid'] == newCid,
            orElse: () => null,
          );
          final comData    = matched?['com_data'];
          final compName   = comData?['name']?.toString() ?? 'Company $newCid';

          if (mounted) {
            setState(() {
              _activeCid         = newCid;
              _activeCompanyName = compName;
            });
            Navigator.of(context).pop(); // close bottom sheet
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Switched to $compName',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppColors.primaryLight,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(12),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(data['message']?.toString() ?? 'Switch failed'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(12),
              ),
            );
          }
        }
      } else {
        // Non-200: try to parse error message from body, else show raw body
        String errMsg = 'Server error (${response.statusCode})';
        try {
          final errData = jsonDecode(response.body);
          errMsg = errData['message']?.toString() ?? errMsg;
        } catch (_) {
          if (response.body.isNotEmpty) errMsg = response.body;
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errMsg),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(12),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('SWITCH COMPANY ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSwitching = false);
    }
  }

  // ── Show Switch Company Bottom Sheet ──────────────────────────────────────
  void _showSwitchCompanySheet(double sw, double sh) {
    // Static company list from the API specification
    final companies = [
      {'cid': 21472147, 'name': 'TRADESOFT'},
      {'cid': 21472148, 'name': 'Company 2'},
      {'cid': 21472149, 'name': 'Company 3'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(sw * 0.040, sh * 0.020, sw * 0.040, sh * 0.030 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: sw * 0.100,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: sh * 0.020),

                // Title
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.swap_horiz_rounded,
                          color: AppColors.primaryLight, size: 22),
                    ),
                    SizedBox(width: sw * 0.030),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Switch Company',
                            style: TextStyle(
                                fontSize: sw * 0.042,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark)),
                        Text('Select a company to continue',
                            style: TextStyle(
                                fontSize: sw * 0.030,
                                color: AppColors.textLight)),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: sh * 0.022),

                // Company list
                ...companies.map((company) {
                  final cid      = company['cid'] as int;
                  final name     = company['name'] as String;
                  final isActive = cid == _activeCid;

                  return GestureDetector(
                    onTap: _isSwitching || isActive
                        ? null
                        : () {
                            Navigator.of(ctx).pop();
                            _switchCompany(cid);
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: EdgeInsets.only(bottom: sh * 0.012),
                      padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.040, vertical: sh * 0.016),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primaryLight.withOpacity(0.10)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isActive
                              ? AppColors.primaryLight
                              : AppColors.border,
                          width: isActive ? 1.5 : 1.0,
                        ),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: AppColors.primaryLight.withOpacity(0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                )
                              ]
                            : [],
                      ),
                      child: Row(
                        children: [
                          // Company avatar
                          Container(
                            width: sw * 0.110,
                            height: sw * 0.110,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primaryLight
                                  : AppColors.border.withOpacity(0.60),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'C',
                                style: TextStyle(
                                  fontSize: sw * 0.042,
                                  fontWeight: FontWeight.w800,
                                  color: isActive ? Colors.white : AppColors.textMid,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: sw * 0.034),
                          // Company info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name,
                                    style: TextStyle(
                                        fontSize: sw * 0.036,
                                        fontWeight: FontWeight.w700,
                                        color: isActive
                                            ? AppColors.primaryLight
                                            : AppColors.textDark)),
                                SizedBox(height: 2),
                                Text('CID: $cid',
                                    style: TextStyle(
                                        fontSize: sw * 0.028,
                                        color: AppColors.textLight)),
                              ],
                            ),
                          ),
                          // Active badge / arrow
                          if (isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('Active',
                                  style: TextStyle(
                                      fontSize: sw * 0.026,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            )
                          else
                            Icon(Icons.chevron_right_rounded,
                                color: AppColors.textLight, size: sw * 0.050),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  // ✅ FIX: SessionManager.logout() call பண்ணி session clear பண்றோம்
  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textDark)),
        content: const Text('Are you sure you want to logout?',
            style: TextStyle(color: AppColors.textMid)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx); // Dialog மூடு

              // ✅ KEY FIX: SharedPreferences-ல login keys clear பண்ணு
              await SessionManager.logout();

              // mounted check — async gap-ல widget dispose ஆகி இருக்கா பாரு
              if (!context.mounted) return;

              // Call RestartWidget to rebuild MultiProvider and clear all states
              RestartWidget.restartApp(context);

              // Login screen-kku navigate pandrom - back stack clear aagidum
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────────
  Widget _header(double sw, double sh) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(0, sh * 0.050, 0, sh * 0.030),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: sw * 0.220, height: sw * 0.220,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.40), width: 2.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Image.asset(
                  'assets/images/tradesoft.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, color: AppColors.primary, size: 40),
                ),
              ),
            ),
          ),
          SizedBox(height: sh * 0.016),
          Text('Trade Soft',
              style: TextStyle(
                  color: Colors.white, fontSize: sw * 0.052,
                  fontWeight: FontWeight.w700, letterSpacing: 0.5)),

          SizedBox(height: sh * 0.018),

          // ── Switch Company Button ───────────────────────────────────────
          GestureDetector(
            onTap: () => _showSwitchCompanySheet(sw, sh),
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: sw * 0.060),
              padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.040, vertical: sh * 0.012),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: Colors.white.withOpacity(0.50), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.swap_horiz_rounded,
                      color: Colors.white, size: 18),
                  SizedBox(width: sw * 0.022),
                  Flexible(
                    child: Text(
                      _activeCompanyName.isNotEmpty
                          ? _activeCompanyName
                          : 'Switch Company',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: sw * 0.030,
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: sw * 0.016),
                  _isSwitching
                      ? const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.white, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Divider ───────────────────────────────────────────────────────────
  Widget _sectionDivider(double sw, double sh, String label) {
    return Padding(
      padding: EdgeInsets.fromLTRB(sw * 0.040, sh * 0.014, sw * 0.030, sh * 0.004),
      child: Row(
        children: [
          Text(label.toUpperCase(),
              style: TextStyle(
                  fontSize: sw * 0.024, fontWeight: FontWeight.w700,
                  color: AppColors.textLight, letterSpacing: 1.4)),
          SizedBox(width: sw * 0.014),
          Expanded(child: Container(height: 1,
              color: AppColors.textLight.withOpacity(0.28))),
        ],
      ),
    );
  }

  // ── Nav Item ─────────────────────────────────────────────────────────────────
  Widget _navItem({
    required IconData icon,
    required String label,
    required double sw,
    required double sh,
    bool isSubItem       = false,
    bool isNestedSubItem = false,
  }) {
    final isActive   = widget.currentPage == label;
    final iconSize   = isSubItem ? sw * 0.045 : sw * 0.050;
    final fontSize   = isSubItem ? sw * 0.034 : sw * 0.036;
    final leftMargin = isNestedSubItem
        ? sw * 0.110
        : (isSubItem ? sw * 0.080 : sw * 0.030);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: EdgeInsets.fromLTRB(leftMargin, sh * 0.002, sw * 0.030, sh * 0.002),
      decoration: BoxDecoration(
        color: isActive ? AppColors.activeItem : Colors.transparent,
        borderRadius: BorderRadius.circular(sw * 0.025),
      ),
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.symmetric(
            horizontal: isSubItem ? sw * 0.030 : sw * 0.035),
        leading: Icon(icon, size: iconSize,
            color: isActive ? AppColors.primaryLight : AppColors.textMid),
        title: Text(label,
            style: TextStyle(
                fontSize: fontSize,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? AppColors.primaryLight : AppColors.textDark)),
        onTap: () => widget.onNavigate(label),
      ),
    );
  }

  // ── Expandable ────────────────────────────────────────────────────────────────
  Widget _expandable({
    required IconData icon,
    required String label,
    required String sectionKey,
    required List<Widget> children,
    required double sw,
    required double sh,
  }) {
    final isExpanded = _openSection == sectionKey;

    return Column(
      children: [
        Container(
          margin: EdgeInsets.fromLTRB(sw * 0.030, sh * 0.002, sw * 0.030, sh * 0.002),
          decoration: BoxDecoration(
            color: isExpanded ? AppColors.expandedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(sw * 0.025),
          ),
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: sw * 0.035),
            leading: Icon(icon, size: sw * 0.050,
                color: isExpanded ? AppColors.primary : AppColors.textMid),
            title: Text(label,
                style: TextStyle(
                    fontSize: sw * 0.036,
                    fontWeight: isExpanded ? FontWeight.w700 : FontWeight.w500,
                    color: isExpanded ? AppColors.primary : AppColors.textDark)),
            trailing: AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.keyboard_arrow_down_rounded, size: sw * 0.050,
                  color: isExpanded ? AppColors.primary : AppColors.textMid),
            ),
            onTap: () => _toggleSection(sectionKey),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Column(children: children),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }

  // ── Nested Expandable ─────────────────────────────────────────────────────────
  Widget _nestedExpandable({
    required IconData icon,
    required String label,
    required String nestedKey,
    required List<Widget> children,
    required double sw,
    required double sh,
  }) {
    final isExpanded = _openNestedSection == nestedKey;

    return Column(
      children: [
        Container(
          margin: EdgeInsets.fromLTRB(sw * 0.080, sh * 0.002, sw * 0.030, sh * 0.002),
          decoration: BoxDecoration(
            color: isExpanded ? AppColors.expandedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(sw * 0.025),
          ),
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: sw * 0.030),
            leading: Icon(icon, size: sw * 0.045,
                color: isExpanded ? AppColors.primary : AppColors.textMid),
            title: Text(label,
                style: TextStyle(
                    fontSize: sw * 0.034,
                    fontWeight: isExpanded ? FontWeight.w600 : FontWeight.w400,
                    color: isExpanded ? AppColors.primary : AppColors.textDark)),
            trailing: AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.keyboard_arrow_down_rounded, size: sw * 0.045,
                  color: isExpanded ? AppColors.primary : AppColors.textMid),
            ),
            onTap: () => _toggleNestedSection(nestedKey),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Column(children: children),
          crossFadeState: isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }

  // ── Floating Theme Item ───────────────────────────────────────────────────────
  Widget _floatingThemeItem(double sw, double sh) {
    return Column(
      children: [
        GestureDetector(
          onTap: _toggleThemePanel,
          child: Container(
            margin: EdgeInsets.fromLTRB(sw * 0.080, sh * 0.002, sw * 0.030, sh * 0.002),
            padding: EdgeInsets.symmetric(
                horizontal: sw * 0.030, vertical: sh * 0.010),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(sw * 0.025),
            ),
            child: Row(
              children: [
                Icon(Icons.palette_rounded,
                    size: sw * 0.045, color: AppColors.textMid),
                SizedBox(width: sw * 0.034),
                Expanded(
                  child: Text('Theme',
                      style: TextStyle(
                          fontSize: sw * 0.034,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textDark)),
                ),
                AnimatedRotation(
                  turns: _themeExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 260),
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.040, color: AppColors.textMid),
                ),
              ],
            ),
          ),
        ),

        SizeTransition(
          sizeFactor: _themeExpandAnim,
          axisAlignment: -1,
          child: Container(
            margin: EdgeInsets.fromLTRB(
                sw * 0.090, sh * 0.004, sw * 0.030, sh * 0.006),
            padding: EdgeInsets.all(sw * 0.022),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F6FF),
              borderRadius: BorderRadius.circular(sw * 0.028),
              border: Border.all(color: AppColors.border, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () { if (_isDark) themeNotifier.toggle(); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(vertical: sh * 0.012),
                      decoration: BoxDecoration(
                        color: !_isDark
                            ? AppColors.primaryLight
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(sw * 0.022),
                        border: Border.all(
                          color: !_isDark
                              ? AppColors.primaryLight
                              : AppColors.border,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wb_sunny_rounded,
                              size: sw * 0.048,
                              color: !_isDark
                                  ? Colors.white
                                  : const Color(0xFFFFC107)),
                          SizedBox(height: sh * 0.005),
                          Text('Light',
                              style: TextStyle(
                                fontSize: sw * 0.030,
                                fontWeight: FontWeight.w600,
                                color: !_isDark
                                    ? Colors.white
                                    : AppColors.textMid,
                              )),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(width: sw * 0.020),

                Expanded(
                  child: GestureDetector(
                    onTap: () { if (!_isDark) themeNotifier.toggle(); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(vertical: sh * 0.012),
                      decoration: BoxDecoration(
                        color: _isDark
                            ? AppColors.primaryMid
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(sw * 0.022),
                        border: Border.all(
                          color: _isDark
                              ? AppColors.primaryLight
                              : AppColors.border,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.nightlight_round,
                              size: sw * 0.048,
                              color: _isDark
                                  ? Colors.white
                                  : AppColors.textMid),
                          SizedBox(height: sh * 0.005),
                          Text('Dark',
                              style: TextStyle(
                                fontSize: sw * 0.030,
                                fontWeight: FontWeight.w600,
                                color: _isDark
                                    ? Colors.white
                                    : AppColors.textMid,
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;
    final drawerWidth = (sw * 0.675).clamp(0.0, 270.0);

    return Drawer(
      width: drawerWidth,
      backgroundColor: AppColors.drawerBg,
      child: Column(
        children: [
          _header(sw, sh),

          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: sh * 0.016),
              children: [

                _navItem(icon: Icons.dashboard_rounded,
                    label: 'Dashboard', sw: sw, sh: sh),

                _sectionDivider(sw, sh, 'Menu'),

                _expandable(
                  icon: Icons.folder_special_rounded, label: 'MASTER',
                  sectionKey: 'master', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.account_balance_wallet_rounded,
                        label: 'Ledger', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.inventory_2_rounded,
                        label: 'Product', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.batch_prediction,
                        label: 'Batch & Lot', isSubItem: true, sw: sw, sh: sh),
                    _nestedExpandable(
                      icon: Icons.price_change_rounded, label: 'Price List',
                      nestedKey: 'price_list', sw: sw, sh: sh,
                      children: [
                        _navItem(icon: Icons.attach_money_rounded,
                            label: 'Sales Price', isSubItem: true,
                            isNestedSubItem: true, sw: sw, sh: sh),
                        _navItem(icon: Icons.shopping_bag_rounded,
                            label: 'Purchase Price', isSubItem: true,
                            isNestedSubItem: true, sw: sw, sh: sh),
                      ],
                    ),
                  ],
                ),

                _expandable(
                  icon: Icons.point_of_sale_rounded, label: 'SALES',
                  sectionKey: 'sales', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.receipt_outlined,
                        label: 'Sales Quotation', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.receipt_long_rounded,
                        label: 'Sales Order', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.local_shipping_rounded,
                        label: 'Sales Delivery', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.description_rounded,
                        label: 'Sales Invoice', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.description_outlined,
                        label: 'Sales Return Invoice', isSubItem: true, sw: sw, sh: sh),
                  ],
                ),

                _expandable(
                  icon: Icons.shopping_cart_rounded, label: 'PURCHASE',
                  sectionKey: 'purchase', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.add_shopping_cart_rounded,
                        label: 'Purchase Order', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.inventory_rounded,
                        label: 'GRN', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.request_page_rounded,
                        label: 'Purchase Invoice', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.description_outlined,
                        label: 'Purchase Return Invoice', isSubItem: true, sw: sw, sh: sh),
                  ],
                ),

                _expandable(
                  icon: Icons.swap_horiz_rounded, label: 'TRANSACTION',
                  sectionKey: 'transaction', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.receipt_rounded,
                        label: 'Receipt', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.payments_outlined,
                        label: 'Payment', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.inventory_2_outlined,
                        label: 'Opening Stock', isSubItem: true, sw: sw, sh: sh),
                    // _navItem(icon: Icons.note_add_rounded,
                    //     label: 'Credit Note', isSubItem: true, sw: sw, sh: sh),
                    // _navItem(icon: Icons.note_alt_outlined,
                    //     label: 'Debit Note', isSubItem: true, sw: sw, sh: sh),
                  ],
                ),

                _expandable(
                  icon: Icons.account_balance_rounded, label: 'CASH/BANKING',
                  sectionKey: 'cash_banking', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.compare_arrows_rounded,
                        label: 'Fund Transfer', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.account_balance_wallet_rounded,
                        label: 'Balance', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.check_circle_rounded,
                        label: 'Cheque Received', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.check_circle_outline_rounded,
                        label: 'Cheque Issue', isSubItem: true, sw: sw, sh: sh),
                  ],
                ),

                _navItem(icon: Icons.bar_chart_rounded,
                    label: 'Reports', sw: sw, sh: sh),


                _sectionDivider(sw, sh, 'Settings'),

                _expandable(
                  icon: Icons.settings_rounded, label: 'SETTINGS',
                  sectionKey: 'settings', sw: sw, sh: sh,
                  children: [
                    _navItem(icon: Icons.notifications_rounded,
                        label: 'Notification', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.language,
                        label: 'Languages', isSubItem: true, sw: sw, sh: sh),

                    // ── Theme ──
                    _floatingThemeItem(sw, sh),

                    _navItem(icon: Icons.privacy_tip_rounded,
                        label: 'Privacy Policy', isSubItem: true, sw: sw, sh: sh),
                    _navItem(icon: Icons.help_rounded,
                        label: 'Help & Support', isSubItem: true, sw: sw, sh: sh),
                  ],
                ),

                SizedBox(height: sh * 0.008),
              ],
            ),
          ),

          // ── Logout ────────────────────────────────────────────────────────────
          SafeArea(
            top: false,
            child: Container(
              margin: EdgeInsets.fromLTRB(
                  sw * 0.030, sh * 0.010, sw * 0.030, sh * 0.015),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.09),
                borderRadius: BorderRadius.circular(sw * 0.025),
                border: Border.all(color: Colors.redAccent, width: 0.5),
              ),
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: sw * 0.035),
                leading: Icon(Icons.logout_rounded,
                    size: sw * 0.058, color: Colors.red),
                title: Text('Logout',
                    style: TextStyle(
                        fontSize: sw * 0.036,
                        fontWeight: FontWeight.w600,
                        color: Colors.red)),
                onTap: _confirmLogout,
              ),
            ),
          ),
        ],
      ),
    );
  }
}