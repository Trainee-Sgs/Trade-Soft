import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:trade_soft/Splash/login_screen.dart';
import 'package:trade_soft/shared_preference.dart';
import 'package:trade_soft/main.dart';
import 'package:provider/provider.dart';
import 'package:trade_soft/Provider/version_update_provider.dart';
import 'package:url_launcher/url_launcher.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  APP COLORS
// ══════════════════════════════════════════════════════════════════════════════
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

// ══════════════════════════════════════════════════════════════════════════════
//  DEVICE SESSION  —  filled once in splash, readable anywhere
// ══════════════════════════════════════════════════════════════════════════════
class DeviceSession {
  static String deviceId = '';
  static String deviceModel = '';
  static int batteryLevel = -1;
  static double lt = 0.0;
  static double ln = 0.0;

  static String deviceError = '';
  static String batteryError = '';
  static String locationError = '';
}

// ══════════════════════════════════════════════════════════════════════════════
//  SPLASH SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _logoCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _textCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final AnimationController _circleCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();
  late final AnimationController _barCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _logoCtrl,
    curve: Curves.elasticOut,
  );
  late final Animation<double> _logoOpac = CurvedAnimation(
    parent: _logoCtrl,
    curve: Curves.easeIn,
  );
  late final Animation<Offset> _textSlide = Tween<Offset>(
    begin: const Offset(0, 0.4),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));
  late final Animation<double> _textOpac = CurvedAnimation(
    parent: _textCtrl,
    curve: Curves.easeIn,
  );
  late final Animation<double> _barWidth = CurvedAnimation(
    parent: _barCtrl,
    curve: Curves.easeInOut,
  );

  Completer<void>? _resumeCompleter;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_resumeCompleter != null && !_resumeCompleter!.isCompleted) {
        _resumeCompleter!.complete();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startSequence();
  }

  // ── 1. Device ID + Model ─────────────────────────────────────────────────
  Future<void> _fetchDeviceInfo() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final android = await info.androidInfo;
        DeviceSession.deviceId = android.id;
        DeviceSession.deviceModel = '${android.manufacturer} ${android.model}';
      } else if (Platform.isIOS) {
        final ios = await info.iosInfo;
        DeviceSession.deviceId = ios.identifierForVendor ?? 'unknown_ios';
        DeviceSession.deviceModel = ios.utsname.machine ?? ios.model;
      }
    } catch (e) {
      DeviceSession.deviceError = e.toString();
    }
  }

  Future<bool> _showLocationServiceDialog() async {
    bool openSettings = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.location_off_rounded, color: AppColors.primaryLight),
            SizedBox(width: 8),
            Text('Location Disabled', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Please enable location services in your device settings to use this application.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              openSettings = false;
              Navigator.pop(ctx);
            },
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              openSettings = true;
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: Colors.white,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    return openSettings;
  }

  // ── 2. GPS Location ──────────────────────────────────────────────────────
  Future<void> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      while (!serviceEnabled) {
        DeviceSession.locationError = 'Location service disabled';
        if (mounted) {
          final openSettings = await _showLocationServiceDialog();
          if (openSettings) {
            _resumeCompleter = Completer<void>();
            await Geolocator.openLocationSettings();
            // Wait for user to return to the app
            await _resumeCompleter!.future;
            // Brief delay for OS state update
            await Future.delayed(const Duration(milliseconds: 500));
            serviceEnabled = await Geolocator.isLocationServiceEnabled();
          } else {
            // User clicked Cancel, close the application
            await SystemNavigator.pop();
            break;
          }
        } else {
          break;
        }
      }

      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        DeviceSession.locationError = 'Permission $permission';
        return;
      }
      Position? pos = await Geolocator.getLastKnownPosition();
      pos ??= await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 3),
        );
      DeviceSession.lt = pos.latitude;
      DeviceSession.ln = pos.longitude;
    } catch (e) {
      DeviceSession.locationError = e.toString();
    }
  }

  // ── 3. Battery — Native MethodChannel ────────────────────────────────────
  Future<void> _fetchBattery() async {
    if (!Platform.isAndroid) {
      DeviceSession.batteryLevel = -1;
      return;
    }
    try {
      const channel = MethodChannel('com.trade_soft/battery');
      final int level = await channel.invokeMethod('getBatteryLevel');
      DeviceSession.batteryLevel = level;
      debugPrint('🔋 Battery → $level%');
    } on MissingPluginException catch (e) {
      DeviceSession.batteryError = e.toString();
      DeviceSession.batteryLevel = -1;
    } on PlatformException catch (e) {
      DeviceSession.batteryError = e.message ?? e.toString();
      DeviceSession.batteryLevel = -1;
    } catch (e) {
      DeviceSession.batteryError = e.toString();
      DeviceSession.batteryLevel = -1;
    }
  }

  // ── Main sequence ────────────────────────────────────────────────────────
  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    _textCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 400));
    _barCtrl.forward();

    final isLoggedIn = await SessionManager.isLoggedIn();

    await Future.wait([_fetchDeviceInfo(), _fetchLocation(), _fetchBattery()]);

    await SessionManager.saveDeviceInfo(
      deviceId: DeviceSession.deviceId,
      lt: DeviceSession.lt,
      ln: DeviceSession.ln,
    );

    if (mounted) {
      final versionProvider = Provider.of<VersionUpdateProvider>(context, listen: false);
      await versionProvider.checkVersion();
      if (versionProvider.updateRequired) {
        await _showUpdateDialog(versionProvider.message, versionProvider.downloadUrl);
        return; // Halt navigation if update is required
      }
    }

    debugPrint('┌──────────────────────────────────────────────────┐');
    debugPrint('│                 DEVICE SESSION                   │');
    debugPrint('├──────────────────────────────────────────────────┤');
    debugPrint(
      '│ device_id : ${DeviceSession.deviceId.isEmpty ? "❌ EMPTY  ${DeviceSession.deviceError}" : "✅ ${DeviceSession.deviceId}"}',
    );
    debugPrint(
      '│ model     : ${DeviceSession.deviceModel.isEmpty ? "❌ EMPTY" : "✅ ${DeviceSession.deviceModel}"}',
    );
    debugPrint(
      '│ battery   : ${DeviceSession.batteryLevel == -1 ? "❌ unavailable" : "✅ ${DeviceSession.batteryLevel}%"}',
    );
    debugPrint(
      '│ latitude  : ${DeviceSession.lt == 0.0 ? "❌ 0.0" : "✅ ${DeviceSession.lt}"}',
    );
    debugPrint(
      '│ longitude : ${DeviceSession.ln == 0.0 ? "❌ 0.0" : "✅ ${DeviceSession.ln}"}',
    );
    debugPrint(
      '│ logged_in : ${isLoggedIn ? "✅ true → MainScaffold" : "❌ false → LoginScreen"}',
    );
    debugPrint('└──────────────────────────────────────────────────┘');

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => isLoggedIn ? const MainScaffold() : const LoginScreen(),
      ),
    );
  }

  Future<void> _showUpdateDialog(String message, String downloadUrl) async {
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return PopScope(
          canPop: false, // Prevents closing using the back button
          child: Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 10,
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Beautiful animated/themed icon container
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      color: AppColors.primaryLight,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'App Update Required',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textMid,
                      fontFamily: 'Poppins',
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: () async {
                      final uri = Uri.parse(downloadUrl);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } else {
                        try {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        } catch (e) {
                          debugPrint('Error launching URL: $e');
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cloud_download_rounded, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Update Now',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _circleCtrl.dispose();
    _barCtrl.dispose();
    super.dispose();
  }

  Widget _orb(double cx, double cy, double angle, double r, double opacity) {
    final x = cx + math.cos(angle) * r * 0.3;
    final y = cy + math.sin(angle) * r * 0.3;
    return Positioned(
      left: x - r / 2,
      top: y - r / 2,
      child: Container(
        width: r,
        height: r,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(opacity),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.primaryMid,
              AppColors.primaryLight,
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _circleCtrl,
              builder: (_, _) {
                final t = _circleCtrl.value * 2 * math.pi;
                return Stack(
                  children: [
                    _orb(sw * 0.55, sh * 0.18, t, sw * 0.38, 0.07),
                    _orb(sw * 0.30, sh * 0.70, -t * 0.7, sw * 0.28, 0.05),
                    _orb(sw * 0.80, sh * 0.60, t * 0.5, sw * 0.20, 0.08),
                    _orb(sw * 0.10, sh * 0.40, -t * 0.9, sw * 0.15, 0.06),
                    Positioned(
                      right: -sw * 0.15,
                      top: -sw * 0.15,
                      child: Container(
                        width: sw * 0.70,
                        height: sw * 0.70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.04),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -sw * 0.20,
                      bottom: -sw * 0.10,
                      child: Container(
                        width: sw * 0.65,
                        height: sw * 0.65,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.04),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _logoScale,
                    child: FadeTransition(
                      opacity: _logoOpac,
                      child: Image.asset(
                        'assets/images/tradesoft.png',
                        width: sw * 0.50,
                        height: sw * 0.50,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.show_chart_rounded,
                          size: sw * 0.30,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: sh * 0.032),
                  SlideTransition(
                    position: _textSlide,
                    child: FadeTransition(
                      opacity: _textOpac,
                      child: Column(
                        children: [
                          Text(
                            'Trade Soft',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: sw * 0.075,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(height: sh * 0.006),
                          Text(
                            'Yours Smart Business Management',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.70),
                              fontSize: sw * 0.034,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: sh * 0.058),
                  FadeTransition(
                    opacity: _textOpac,
                    child: SizedBox(
                      width: sw * 0.48,
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(sw * 0.020),
                            child: AnimatedBuilder(
                              animation: _barWidth,
                              builder: (_, _) => LinearProgressIndicator(
                                value: _barWidth.value,
                                minHeight:
                                    math.max(4.0, sh * 0.006), // ✅ Fix: ensure minHeight is always > 0 (even when sh is 0 during startup)
                                backgroundColor: Colors.white.withOpacity(0.18),
                                valueColor: const AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: sh * 0.012),
                          Text(
                            'Loading…',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.55),
                              fontSize: sw * 0.028,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              bottom: sh * 0.040,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _textOpac,
                child: Text(
                  '© 2026 Trade Soft. All rights reserved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.40),
                    fontSize: sw * 0.026,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
