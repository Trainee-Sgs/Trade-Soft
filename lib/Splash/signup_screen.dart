import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trade_soft/Splash/login_screen.dart';

class AppColors {
  static const primary = Color(0xFF2D3491);
  static const primaryMid = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFF2D3491);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF4A6380);
  static const textLight = Color(0xFF8BA3BC);
  static const success = Color(0xFF2E7D32);
  static const green = Color(0xFF43A047);
  static const border = Color(0xFFDDE6F0);
  static const inputBg = Color(0xFFF0F0F0);
  static const white = Colors.white;
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _companyCtrl = TextEditingController();
  final _customerCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _hasBranch = true;

  @override
  void dispose() {
    _companyCtrl.dispose();
    _customerCtrl.dispose();
    _mobileCtrl.dispose();
    _gstCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Top Blue Header ──────────────────────────────────
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: sh * 0.010),
                child: Column(
                  children: [
                    // Logo
                    Image.asset(
                      'assets/images/tradesoft.png',
                      width: sw * 0.39,
                      height: sw * 0.39,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.show_chart_rounded,
                        size: sw * 0.10,
                        color: Colors.white,
                      ),
                    ),

                    Text(
                      'Welcome Back!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: sw * 0.060,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                    SizedBox(height: sh * 0.001),
                    Text(
                      'Create a new account',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: sw * 0.038,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── White Card Form ──────────────────────────────────
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(horizontal: sw * 0.030),
              padding: EdgeInsets.fromLTRB(
                sw * 0.055,
                sh * 0.015,
                sw * 0.055,
                sh * 0.010,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Company Name
                  _buildField(
                    ctrl: _companyCtrl,
                    hint: 'Company name',
                    icon: Icons.grid_view_rounded,
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.014),

                  // Customer Name
                  _buildField(
                    ctrl: _customerCtrl,
                    hint: 'Customer name',
                    icon: Icons.person_outline_rounded,
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.014),

                  // Mobile Number
                  _buildField(
                    ctrl: _mobileCtrl,
                    hint: 'Mobile number',
                    icon: Icons.phone_android_outlined,
                    kb: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.014),

                  // GST Number
                  _buildField(
                    ctrl: _gstCtrl,
                    hint: 'GST number',
                    icon: Icons.receipt_long_outlined,
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.014),

                  // Email ID
                  _buildField(
                    ctrl: _emailCtrl,
                    hint: 'Email ID',
                    icon: Icons.mail_outline_rounded,
                    kb: TextInputType.emailAddress,
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.014),

                  // Address
                  _buildField(
                    ctrl: _addressCtrl,
                    hint: 'Address',
                    icon: Icons.home_outlined,
                    sw: sw,
                    sh: sh,
                  ),
                  SizedBox(height: sh * 0.028),

                  // Register Button
                  SizedBox(
                    width: double.infinity,
                    height: sh * 0.065,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.bg,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Register',
                        style: TextStyle(
                          fontSize: sw * 0.045,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: sh * 0.022),

                  // ── Login link — card உள்ளே ──────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account?  ',
                        style: TextStyle(
                          color: AppColors.textMid,
                          fontSize: sw * 0.032,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                        child: Text(
                          'Login',
                          style: TextStyle(
                            color: AppColors.primaryLight,
                            fontSize: sw * 0.032,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.primaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sh * 0.010),
                ],
              ),
            ),

            SizedBox(height: sh * 0.040),
          ],
        ),
      ),
    );
  }

  // ── Reusable Input Field ─────────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    required double sw,
    required double sh,
    TextInputType kb = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool obscure = false,
  }) {
    return Container(
      height: sh * 0.065,
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: ctrl,
        keyboardType: kb,
        obscureText: obscure,
        inputFormatters: inputFormatters,
        style: TextStyle(fontSize: sw * 0.038, color: AppColors.textDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontSize: sw * 0.038,
          ),
          prefixIcon: Icon(icon, color: Colors.grey.shade500, size: sw * 0.055),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: sh * 0.018),
        ),
      ),
    );
  }

  // ── Radio Button ─────────────────────────────────────────────────────────
  Widget _buildRadio(String label, bool value, double sw) {
    final selected = _hasBranch == value;
    return GestureDetector(
      onTap: () => setState(() => _hasBranch = value),
      child: Row(
        children: [
          Container(
            width: sw * 0.058,
            height: sw * 0.058,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.bg : Colors.grey.shade400,
                width: selected ? 5.5 : 1.8,
              ),
            ),
            child: selected
                ? Container(
                    margin: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          SizedBox(width: sw * 0.020),
          Text(
            label,
            style: TextStyle(
              fontSize: sw * 0.036,
              fontWeight: FontWeight.w500,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
