import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'auth_widgets.dart';
import 'signup_screen.dart';
import 'package:trade_soft/main.dart';

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryMid = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF4A6380);
  static const textLight = Color(0xFF8BA3BC);
  static const success = Color(0xFF2E7D32);
  static const green = Color(0xFF43A047);
  static const border = Color(0xFFDDE6F0);
  static const inputBg = Color(0xFFF4F8FF);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userIdCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  String _statusMsg = ''; // ← UI-ல status காட்ட
  static const int _type = 88;
  static const String _apiUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String? _validateUserId(String? value) {
    if (value == null || value.trim().isEmpty) return 'User ID is required';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return 'Password is required';
    return null;
  }

  void _setStatus(String msg) {
    if (mounted) setState(() => _statusMsg = msg);
  }

  Future<void> _onGetStarted() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _statusMsg = '';
    });

    try {
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'type': _type.toString(),
        'user': _userIdCtrl.text.trim(),
        'password': _passwordCtrl.text.trim(),
        'device_id': deviceId.isEmpty ? '12345' : deviceId,
        'lt': lt == 0.0 ? '11.0066' : lt.toString(),
        'ln': ln == 0.0 ? '76.9656' : ln.toString(),
      };

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      debugPrint("STATUS CODE : ${response.statusCode}");
      debugPrint("RESPONSE : ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["error"] == false) {
          int fetchedCid = 0;
          if (data["cid"] != null) {
            fetchedCid = int.tryParse(data["cid"].toString()) ?? 0;
          }

          debugPrint("FETCHED CID FROM API: $fetchedCid");

          await SessionManager.saveLoginSession(
            cid: fetchedCid,
            uid: data["uid"]?.toString() ?? data["id"]?.toString() ?? "",
            userId: data["user"]?.toString() ?? data["user_id"]?.toString() ?? "",
            userName: data["uname"]?.toString() ?? "",
            authToken: data["token"]?.toString() ?? "",
          );

          if (!mounted) return;

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainScaffold()),
            (route) => false,
          );
        } else {
          setState(() {
            _statusMsg = data["error_msg"] ?? "Login Failed";
          });
        }
      } else {
        setState(() {
          _statusMsg = "Server Error : ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        _statusMsg = "Exception : $e";
      });
      debugPrint(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // ── Logo ──────────────────────────────────────────────────────
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.only(top: sh * 0.090, bottom: sh * 0.010),
                  child: Center(
                    child: Image.asset(
                      'assets/images/tradesoft.png',
                      width: sw * 0.40,
                      height: sw * 0.40,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.show_chart_rounded,
                        size: sw * 0.30,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),

              Padding(
                padding: EdgeInsets.fromLTRB(
                  sw * 0.065,
                  sh * 0.020,
                  sw * 0.065,
                  sh * 0.030,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AuthField(
                      label: 'User ID',
                      hint: 'Enter your User ID',
                      icon: Icons.badge_outlined,
                      kb: TextInputType.number,
                      ctrl: _userIdCtrl,
                      validator: _validateUserId,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    SizedBox(height: sh * 0.020),

                    AuthField(
                      label: 'Password',
                      hint: 'Enter your password',
                      icon: Icons.lock_outline_rounded,
                      obscure: true,
                      ctrl: _passwordCtrl,
                      validator: _validatePassword,
                    ),
                    SizedBox(height: sh * 0.016),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        RememberMe(sw: sw, sh: sh),
                        GestureDetector(
                          onTap: () {},
                          child: Text(
                            'Forgot Password?',
                            style: TextStyle(
                              color: AppColors.primaryLight,
                              fontSize: sw * 0.032,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: sh * 0.040),

                    // ── Status message (debug) ─────────────────────────────
                    if (_statusMsg.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          _statusMsg,
                          style: TextStyle(
                            fontSize: sw * 0.028,
                            color: _statusMsg.contains('success')
                                ? AppColors.success
                                : _statusMsg.contains('failed') ||
                                      _statusMsg.contains('Exception') ||
                                      _statusMsg.contains('Error')
                                ? Colors.red.shade700
                                : AppColors.textMid,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),

                    SizedBox(height: sh * 0.040),

                    // ── Button ─────────────────────────────────────────────
                    _isLoading
                        ? Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(vertical: sh * 0.019),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryLight,
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(sw * 0.030),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryLight.withOpacity(
                                    0.35,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Center(
                              child: SizedBox(
                                width: sw * 0.055,
                                height: sw * 0.055,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            ),
                          )
                        : PrimaryBtn(
                            label: 'Get Started',
                            onTap: _onGetStarted,
                            sw: sw,
                            sh: sh,
                          ),
                    SizedBox(height: sh * 0.034),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Don't have an account?  ",
                          style: TextStyle(
                            color: AppColors.textMid,
                            fontSize: sw * 0.032,
                          ),
                        ),
                        GestureDetector(
                          onTap: _isLoading
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SignupScreen(),
                                  ),
                                ),
                          child: Text(
                            'Sign Up',
                            style: TextStyle(
                              color: _isLoading
                                  ? AppColors.textLight
                                  : AppColors.primaryLight,
                              fontSize: sw * 0.032,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: sh * 0.020),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
