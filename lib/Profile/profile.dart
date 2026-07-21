import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  USER PROFILE DATA MODEL
// ══════════════════════════════════════════════════════════════════════════════
class UserProfileData {
  final int id;
  final int cid;
  final String name;
  final String mobile;
  final String email;
  final String companyName;
  final String shortName;
  final String code;
  final String address;
  final String phone;
  final String companyMobile;
  final String gstin;
  final String companyEmail;
  final String web;
  final String bankName;
  final String bankBranch;
  final String accountNo;
  final String ifsc;
  final String plNo;
  final String slNo;
  final String flNo;

  UserProfileData({
    required this.id,
    required this.cid,
    required this.name,
    required this.mobile,
    required this.email,
    required this.companyName,
    required this.shortName,
    required this.code,
    required this.address,
    required this.phone,
    required this.companyMobile,
    required this.gstin,
    required this.companyEmail,
    required this.web,
    required this.bankName,
    required this.bankBranch,
    required this.accountNo,
    required this.ifsc,
    required this.plNo,
    required this.slNo,
    required this.flNo,
  });

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    final compList = json['company_details'] as List?;
    final comp = (compList != null && compList.isNotEmpty)
        ? compList[0] as Map<String, dynamic>
        : null;
    return UserProfileData(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      cid: int.tryParse(json['cid']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? comp?['mobile']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      companyName: comp?['name']?.toString() ?? '',
      shortName: comp?['sname']?.toString() ?? '',
      code: json['uid']?.toString() ?? comp?['uid']?.toString() ?? '',
      address: comp?['address']?.toString() ?? '',
      phone: comp?['phone']?.toString() ?? '',
      companyMobile: comp?['mobile']?.toString() ?? '',
      gstin: comp?['gstin']?.toString() ?? '',
      companyEmail: comp?['email']?.toString() ?? '',
      web: comp?['web']?.toString() ?? '',
      bankName: comp?['b_name']?.toString() ?? '',
      bankBranch: comp?['b_branch']?.toString() ?? '',
      accountNo: comp?['b_ac']?.toString() ?? '',
      ifsc: comp?['ifsc']?.toString() ?? '',
      plNo: comp?['pl_no']?.toString() ?? '',
      slNo: comp?['sl_no']?.toString() ?? '',
      flNo: comp?['fl_no']?.toString() ?? '',
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  APP COLORS
// ══════════════════════════════════════════════════════════════════════════════
class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryMid = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const cyan = Color(0xFF17A2B8);
  static const viewBg = Color(0xFFF8FAFC);
}

// ══════════════════════════════════════════════════════════════════════════════
//  COLLAPSIBLE SECTION  — controlled externally (isExpanded + onToggle)
// ══════════════════════════════════════════════════════════════════════════════
class CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final bool isExpanded;
  final VoidCallback onToggle;
  final double radius;
  final double secPad;
  final double secMb;
  final double fontCardTitle;
  final double gapSm;

  const CollapsibleSection({
    super.key,
    required this.title,
    required this.child,
    required this.isExpanded,
    required this.onToggle,
    required this.radius,
    required this.secPad,
    required this.secMb,
    required this.fontCardTitle,
    required this.gapSm,
  });

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heightFactor;
  late Animation<double> _iconTurn;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: widget.isExpanded ? 1.0 : 0.0,
    );
    _heightFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _iconTurn = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(CollapsibleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded != oldWidget.isExpanded) {
      widget.isExpanded ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      margin: EdgeInsets.only(bottom: widget.secMb),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          GestureDetector(
            onTap: widget.onToggle,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.secPad,
                vertical: sh * 0.010,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.04),
                borderRadius: widget.isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(widget.radius))
                    : BorderRadius.circular(widget.radius),
                border: widget.isExpanded
                    ? const Border(bottom: BorderSide(color: AppColors.border))
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: sw * 0.008,
                    height: sw * 0.055,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(sw * 0.004),
                    ),
                  ),
                  SizedBox(width: widget.gapSm),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: widget.fontCardTitle,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  RotationTransition(
                    turns: _iconTurn,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.050,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ── Body ──
          ClipRect(
            child: AnimatedBuilder(
              animation: _heightFactor,
              builder: (_, child) => Align(
                alignment: Alignment.topCenter,
                heightFactor: _heightFactor.value,
                child: child,
              ),
              child: Padding(
                padding: EdgeInsets.all(widget.secPad),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PROFILE PAGE
// ══════════════════════════════════════════════════════════════════════════════
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  String? _error;
  UserProfileData? _profileData;


  // ── Section indices ──
  int? _openIndex = 0; // Company Info open by default

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final uid = await SessionManager.getUid();
      final userId = await SessionManager.getUserId();
      final token = await SessionManager.getToken();

      final url = Uri.parse('https://tradesoft.co.in/api/mobile/index.php');
      final body = {
        'type': '89',
        'device_id': (deviceId.isEmpty) ? '44' : deviceId,
        'lt': (lt == 0.0) ? '31' : lt.toString(),
        'ln': (ln == 0.0) ? '80' : ln.toString(),
        'uid': uid.isEmpty ? '62' : uid,
        'user_id': userId.isNotEmpty ? userId : uid,
        'token': token,
      };

      debugPrint('====================================');
      debugPrint('[Profile] Fetching profile with payload: $body');
      debugPrint('====================================');
      final response = await http
          .post(url, body: body)
          .timeout(const Duration(seconds: 15));
      debugPrint('[Profile] Response code: ${response.statusCode}');
      debugPrint('[Profile] Response body: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final err = json['error'];
        final isError = err == true || err == 'true' || err == 1 || err == '1';

        if (isError) {
          final errMsg = json['error_msg']?.toString() ?? json['message']?.toString() ?? 'Error loading profile';
          if (mounted && (errMsg.toLowerCase().contains('login') || errMsg.toLowerCase().contains('session'))) {
            SessionManager.showSessionExpiredDialog(context, message: errMsg);
          }
          setState(() {
            _error = errMsg;
            _isLoading = false;
          });
        }

        if (!isError) {
          var data = json['data'];

          // Handle case where data is a JSON string
          if (data is String) {
            try {
              data = jsonDecode(data);
            } catch (_) {}
          }

          if (data != null && data is Map) {
            setState(() {
              _profileData = UserProfileData.fromJson(
                Map<String, dynamic>.from(data),
              );
              _isLoading = false;
            });
            return;
          } else if (data is List && data.isNotEmpty) {
            setState(() {
              _profileData = UserProfileData.fromJson(
                Map<String, dynamic>.from(data[0] as Map),
              );
              _isLoading = false;
            });
            return;
          }
        }

        setState(() {
          final msg = json['message']?.toString();
          _error = msg != null && msg.isNotEmpty
              ? msg
              : 'Failed to load profile data.';
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load profile data. Server error.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load profile data. Connection error.';
        _isLoading = false;
      });
    }
  }

  void _toggle(int index) {
    setState(() {
      _openIndex = (_openIndex == index) ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final secPad = sw * 0.035;
    final secMb = sh * 0.012;
    final radius = sw * 0.040;
    final fontCardTitle = sw * 0.033;
    final gapSm = sw * 0.015;

    Widget section({
      required int index,
      required String title,
      required Widget child,
    }) => Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.040),
      child: CollapsibleSection(
        title: title,
        isExpanded: _openIndex == index,
        onToggle: () => _toggle(index),
        radius: radius,
        secPad: secPad,
        secMb: secMb,
        fontCardTitle: fontCardTitle,
        gapSm: gapSm,
        child: child,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryLight),
              )
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 50,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _fetchProfileData,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  // ── HEADER CARD ── (Fixed at top)
                  _HeaderCard(sw: sw, sh: sh, profileData: _profileData),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _fetchProfileData,
                      color: AppColors.primaryLight,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: sh * 0.018),

                            // ══ PERSONAL INFORMATION ══
                            _sectionLabel(sw, 'Personal Information'),
                            SizedBox(height: sh * 0.010),
                            _PersonalInfoCard(
                              sw: sw,
                              sh: sh,
                              profileData: _profileData,
                            ),

                            SizedBox(height: sh * 0.022),

                            // ══ COMPANY INFORMATION ══
                            _sectionLabel(sw, 'Company Information'),
                            SizedBox(height: sh * 0.020),

                            // 1. Company Info
                            section(
                              index: 0,
                              title: 'Company Info',
                              child: Column(
                                children: [
                                  _compRow(sw, sh, 'Company Name', _profileData?.companyName ?? ''),
                                  _compRow(sw, sh, 'Code', _profileData?.code ?? ''),
                                  _compRow(sw, sh, 'Address', _profileData?.address ?? ''),
                                  _compRow(sw, sh, 'GSTIN', _profileData?.gstin ?? ''),
                                ],
                              ),
                            ),

                            // 3. Bank Details
                            section(
                              index: 2,
                              title: 'Bank Details',
                              child: Column(
                                children: [
                                  _compRow(sw, sh, 'Bank Name', _profileData?.bankName ?? ''),
                                  _compRow(sw, sh, 'Branch', _profileData?.bankBranch ?? ''),
                                  _compRow(sw, sh, 'Account No', _profileData?.accountNo ?? ''),
                                  _compRow(sw, sh, 'IFSC Code', _profileData?.ifsc ?? ''),
                                ],
                              ),
                            ),

                            // 4. License Numbers (collapsed by default)
                            section(
                              index: 3,
                              title: 'License Numbers',
                              child: Column(
                                children: [
                                  _compRow(sw, sh, 'PL No', _profileData?.plNo ?? ''),
                                  _compRow(sw, sh, 'SL No', _profileData?.slNo ?? ''),
                                  _compRow(sw, sh, 'FL No', _profileData?.flNo ?? ''),
                                ],
                              ),
                            ),

                            SizedBox(height: sh * 0.020),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  static Widget _sectionLabel(double sw, String text) => Padding(
    padding: EdgeInsets.symmetric(horizontal: sw * 0.040),
    child: Text(
      text,
      style: TextStyle(
        fontSize: sw * 0.042,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
        letterSpacing: 0.2,
      ),
    ),
  );

  static Widget _compRow(double sw, double sh, String label, String value) {
    final isEmpty = value.trim().isEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: sh * 0.015),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: sw * 0.260,
            child: Text(
              label,
              style: TextStyle(
                fontSize: sw * 0.030,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            ' : ',
            style: TextStyle(
              fontSize: sw * 0.030,
              fontWeight: FontWeight.w600,
              color: AppColors.textMid,
            ),
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.025,
                vertical: sh * 0.010,
              ),
              decoration: BoxDecoration(
                color: AppColors.viewBg,
                borderRadius: BorderRadius.circular(sw * 0.020),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                isEmpty ? '—' : value,
                style: TextStyle(
                  fontSize: sw * 0.030,
                  color: isEmpty ? AppColors.textLight : AppColors.textDark,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  HEADER CARD
// ══════════════════════════════════════════════════════════════════════════════
class _HeaderCard extends StatelessWidget {
  final double sw, sh;
  final UserProfileData? profileData;
  const _HeaderCard({required this.sw, required this.sh, this.profileData});

  @override
  Widget build(BuildContext context) {
    final displayName = (profileData?.name.isNotEmpty ?? false) ? profileData!.name : '—';
    final displayCompany = (profileData?.companyName.isNotEmpty ?? false) ? profileData!.companyName : '—';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        // gradient: LinearGradient(
        //   colors: [AppColors.primary, AppColors.primaryMid],
        //   begin: Alignment.topCenter,
        //   end: Alignment.bottomCenter,
        // ),
        color: AppColors.primaryMid,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(36),
        ),
      ),
      padding: EdgeInsets.only(bottom: sh * 0.040),
      child: Column(
        children: [
          // Avatar
          Container(
            width: sw * 0.250,
            height: sw * 0.250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: Colors.white.withOpacity(0.60),
                width: sw * 0.008,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(sw * 0.015),
              child: Image.asset(
                'assets/images/tradesoft.png',
                fit: BoxFit.contain,
              ),
            ),
          ),

          SizedBox(height: sh * 0.016),

          // Name
          Text(
            displayName,
            style: TextStyle(
              fontSize: sw * 0.048,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),

          SizedBox(height: sh * 0.005),

          // Company badge
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.030,
              vertical: sh * 0.005,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(sw * 0.040),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.business_rounded,
                  size: sw * 0.032,
                  color: Colors.white.withOpacity(0.85),
                ),
                SizedBox(width: sw * 0.012),
                Text(
                  displayCompany,
                  style: TextStyle(
                    fontSize: sw * 0.032,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.90),
                  ),
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PERSONAL INFO CARD
// ══════════════════════════════════════════════════════════════════════════════
class _PersonalInfoCard extends StatelessWidget {
  final double sw, sh;
  final UserProfileData? profileData;
  const _PersonalInfoCard({
    required this.sw,
    required this.sh,
    this.profileData,
  });

  @override
  Widget build(BuildContext context) {
    final fields = [
      _InfoField(label: 'Full name', value: profileData?.name ?? ''),
      _InfoField(label: 'Mobile Number', value: profileData?.mobile ?? ''),
      _InfoField(label: 'Company Phone', value: profileData?.phone ?? ''),
      _InfoField(label: 'Company Mobile', value: profileData?.companyMobile ?? ''),
      _InfoField(label: 'Company Email', value: profileData?.companyEmail ?? ''),
      _InfoField(label: 'Website', value: profileData?.web ?? ''),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.040),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(sw * 0.040),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            for (int i = 0; i < fields.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: sw * 0.040,
                  endIndent: sw * 0.040,
                  color: AppColors.border,
                ),
              _infoRow(sw: sw, sh: sh, field: fields[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required double sw,
    required double sh,
    required _InfoField field,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.050,
        vertical: sh * 0.014,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: sw * 0.220,
            child: Text(
              field.label,
              style: TextStyle(
                fontSize: sw * 0.034,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            ' : ',
            style: TextStyle(
              fontSize: sw * 0.034,
              fontWeight: FontWeight.w600,
              color: AppColors.textMid,
            ),
          ),
          Expanded(
            child: Text(
              field.value.trim().isEmpty ? '—' : field.value,
              style: TextStyle(
                fontSize: sw * 0.032,
                fontWeight: FontWeight.w400,
                color: AppColors.textMid,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoField {
  final String label;
  final String value;
  const _InfoField({required this.label, required this.value});
}
