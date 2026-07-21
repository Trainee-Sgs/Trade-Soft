import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

class TokenValidationProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isValidated = false;
  bool get isValidated => _isValidated;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  Timer? _validationTimer;

  void startAutoValidation(BuildContext context, {Duration interval = const Duration(minutes: 3)}) {
    stopAutoValidation();

    // Run initial validation check
    validateToken(context: context);

    // Periodically run token validation every 3-5 minutes (default 3 mins)
    _validationTimer = Timer.periodic(interval, (_) {
      validateToken(context: context);
    });
    debugPrint('[TokenValidation] Periodic auto-check started (Interval: ${interval.inMinutes} mins)');
  }

  void stopAutoValidation() {
    _validationTimer?.cancel();
    _validationTimer = null;
    debugPrint('[TokenValidation] Periodic auto-check stopped');
  }

  Future<bool> validateToken({BuildContext? context}) async {
    _isLoading = true;
    _isValidated = false;
    _errorMessage = '';
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final userId = await SessionManager.getUserId();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final token = await SessionManager.getToken();

      final body = {
        'type': '107',
        'cid': (cid != 0 ? cid : '21472147').toString(),
        'device_id': deviceId.isNotEmpty ? deviceId : '123',
        'ln': (ln != 0.0 ? ln : 34.0).toString(),
        'lt': (lt != 0.0 ? lt : 45.0).toString(),
        'user_id': userId.isNotEmpty ? userId : (uid.isNotEmpty ? uid : '895835'),
        'token': token.isNotEmpty ? token : '49213fc2962d94b1be168eae658f372b',
      };

      debugPrint('[TokenValidation] Validating token payload: $body');

      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('[TokenValidation] Response: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json != null && json['error'] == false) {
          _isValidated = true;
          _errorMessage = '';
        } else {
          _isValidated = false;
          _errorMessage = json['error_msg']?.toString() ??
              json['message']?.toString() ??
              'Token validation failed';
          if (context != null && context.mounted) {
            SessionManager.showSessionExpiredDialog(context,
                message: _errorMessage);
          }
        }
      } else {
        _isValidated = false;
        _errorMessage = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      debugPrint('[TokenValidation] Exception: $e');
      _isValidated = false;
      _errorMessage = 'Network error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _isValidated;
  }

  @override
  void dispose() {
    stopAutoValidation();
    super.dispose();
  }
}
