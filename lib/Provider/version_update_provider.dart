import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'package:trade_soft/Splash/Splash_screen.dart';

class VersionUpdateProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _updateRequired = false;
  bool get updateRequired => _updateRequired;

  String _downloadUrl = '';
  String get downloadUrl => _downloadUrl;

  String _message = '';
  String get message => _message;

  Future<void> checkVersion() async {
    _isLoading = true;
    _updateRequired = false;
    _downloadUrl = '';
    _message = '';
    notifyListeners();

    try {
      final uid = await SessionManager.getUid();
      
      final body = {
        'type': '99',
        'ln': DeviceSession.ln.toString(),
        'lt': DeviceSession.lt.toString(),
        'device_id': DeviceSession.deviceId,
        'version': '1',
        'uid': uid.isEmpty ? '0' : uid,
      };

      debugPrint('[VersionUpdate] Checking version: $body');

      final response = await HttpService.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        debugPrint('[VersionUpdate] Response: $json');
        if (json != null && json['error'] == false) {
          _updateRequired = json['update_required'] == true;
          _downloadUrl = json['download_url']?.toString() ?? '';
          _message = json['message']?.toString() ?? 'Need to update app';
        }
      } else {
        debugPrint('[VersionUpdate] API Error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[VersionUpdate] Exception: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
