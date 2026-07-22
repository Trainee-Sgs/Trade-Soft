import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';

// ── Sale Type Model ───────────────────────────────────────────────────────────
class SaleType {
  final String id;
  final String name;
  const SaleType({required this.id, required this.name});

  factory SaleType.fromJson(Map<String, dynamic> json) => SaleType(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Payment Mode Model (type: 49) ─────────────────────────────────────────────
class PaymentMode {
  final String id;
  final String name;
  const PaymentMode({required this.id, required this.name});

  factory PaymentMode.fromJson(Map<String, dynamic> json) => PaymentMode(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Payment Method Model (type: 59) ───────────────────────────────────────────
class PaymentMethod {
  final String id;
  final String name;
  const PaymentMethod({required this.id, required this.name});

  factory PaymentMethod.fromJson(Map<String, dynamic> json) => PaymentMethod(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Location Model (type: 58) ─────────────────────────────────────────────────
class LocationData {
  final String id;
  final String name;
  const LocationData({required this.id, required this.name});

  factory LocationData.fromJson(Map<String, dynamic> json) => LocationData(
    id: json['id'].toString(),
    name: json['name'].toString().trim(),
  );
}

// ── Provider ──────────────────────────────────────────────────────────────────
class SalesInvoiceProvider extends ChangeNotifier {
  // ── Constants ──────────────────────────────────────────────────────────────
  static const int    _cid                   = 0;
  static const int    _saleTypeApiType       = 48;
  static const int    _paymentModeApiType    = 49;
  static const int    _paymentMethodApiType  = 59;
  static const int    _locationApiType       = 58; // â† NEW
  static const String _deviceId             = '12345';
  static const double _lt                   = 10.1650;
  static const double _ln                   = 77.7600;
  static const String _apiUrl               = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── Sale Type State ────────────────────────────────────────────────────────
  List<SaleType> _saleTypes      = [];
  bool           _loadingTypes   = false;
  String?        _saleTypesError;
  String?        _selectedTypeId;

  // ── Payment Mode State (type: 49) ──────────────────────────────────────────
  List<PaymentMode> _paymentModes          = [];
  bool              _loadingPaymentModes   = false;
  String?           _paymentModesError;
  String?           _selectedPaymentModeId;

  // ── Payment Method State (type: 59) ────────────────────────────────────────
  List<PaymentMethod> _paymentMethods          = [];
  bool                _loadingPaymentMethods   = false;
  String?             _paymentMethodsError;
  String?             _selectedPaymentMethodId;

  // ── Location State (type: 58) ──────────────────────────────────────────────
  List<LocationData> _locations           = [];
  bool               _loadingLocations    = false;
  String?            _locationsError;
  String?            _selectedLocationId;

  // ── Sale Type Getters ──────────────────────────────────────────────────────
  List<SaleType> get saleTypes       => _saleTypes;
  bool           get loadingTypes    => _loadingTypes;
  String?        get saleTypesError  => _saleTypesError;
  String?        get selectedTypeId  => _selectedTypeId;

  String get selectedTypeName {
    if (_saleTypes.isEmpty) return '';
    if (_selectedTypeId == null) return _saleTypes.first.name;
    return _saleTypes
        .firstWhere((t) => t.id == _selectedTypeId,
        orElse: () => _saleTypes.first)
        .name;
  }

  void selectType(String id) {
    _selectedTypeId = id;
    notifyListeners();
  }

  // ── Payment Mode Getters (type: 49) ────────────────────────────────────────
  List<PaymentMode> get paymentModes          => _paymentModes;
  bool              get loadingPaymentModes   => _loadingPaymentModes;
  String?           get paymentModesError     => _paymentModesError;
  String?           get selectedPaymentModeId => _selectedPaymentModeId;

  String get selectedPaymentModeName {
    if (_paymentModes.isEmpty) return '';
    if (_selectedPaymentModeId == null) return _paymentModes.first.name;
    return _paymentModes
        .firstWhere((p) => p.id == _selectedPaymentModeId,
        orElse: () => _paymentModes.first)
        .name;
  }

  void selectPaymentMode(String id) {
    _selectedPaymentModeId = id;
    notifyListeners();
  }

  // ── Payment Method Getters (type: 59) ──────────────────────────────────────
  List<PaymentMethod> get paymentMethods            => _paymentMethods;
  bool                get loadingPaymentMethods     => _loadingPaymentMethods;
  String?             get paymentMethodsError       => _paymentMethodsError;
  String?             get selectedPaymentMethodId   => _selectedPaymentMethodId;

  String get selectedPaymentMethodName {
    if (_paymentMethods.isEmpty) return '';
    if (_selectedPaymentMethodId == null) return _paymentMethods.first.name;
    return _paymentMethods
        .firstWhere((p) => p.id == _selectedPaymentMethodId,
        orElse: () => _paymentMethods.first)
        .name;
  }

  void selectPaymentMethod(String id) {
    _selectedPaymentMethodId = id;
    notifyListeners();
  }

  // ── Location Getters (type: 58) ────────────────────────────────────────────
  List<LocationData> get locations           => _locations;
  bool               get loadingLocations    => _loadingLocations;
  String?            get locationsError      => _locationsError;
  String?            get selectedLocationId  => _selectedLocationId;

  String get selectedLocationName {
    if (_locations.isEmpty) return '';
    if (_selectedLocationId == null) return _locations.first.name;
    return _locations
        .firstWhere((l) => l.id == _selectedLocationId,
        orElse: () => _locations.first)
        .name;
  }

  void selectLocation(String id) {
    _selectedLocationId = id;
    notifyListeners();
  }

  // ── Fetch Sale Types (type: 48) ────────────────────────────────────────────
  Future<void> fetchSaleTypes() async {
    if (_loadingTypes) return;

    _loadingTypes   = true;
    _saleTypesError = null;
    notifyListeners();

    try {
      final body = {
        'cid'      : (await SessionManager.getCid()).toString(),
        'type'     : _saleTypeApiType.toString(),
        'device_id': _deviceId,
        'lt'       : _lt.toString(),
        'ln'       : _ln.toString(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│      SALE TYPES API REQUEST     │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await HttpService.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│      SALE TYPES API RESPONSE    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _saleTypes = data
              .map((e) => SaleType.fromJson(e as Map<String, dynamic>))
              .toList();
          if (_saleTypes.isNotEmpty && _selectedTypeId == null) {
            _selectedTypeId = _saleTypes.first.id;
          }
        } else {
          _saleTypesError = 'API error';
          debugPrint('│ API error: ${json['error_msg']}');
        }
      } else {
        _saleTypesError = 'HTTP ${response.statusCode}';
        debugPrint('│ HTTP error: ${response.statusCode}');
      }
    } catch (e, st) {
      _saleTypesError = e.toString();
      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     SALE TYPES FETCH ERROR      │');
      debugPrint('│ Error : $e');
      debugPrint('│ Stack : $st');
      debugPrint('└─────────────────────────────────┘');
    } finally {
      _loadingTypes = false;
      notifyListeners();
    }
  }

  // ── Fetch Payment Modes (type: 49) ─────────────────────────────────────────
  Future<void> fetchPaymentModes() async {
    if (_loadingPaymentModes) return;

    _loadingPaymentModes = true;
    _paymentModesError   = null;
    notifyListeners();

    try {
      final body = {
        'cid'      : (await SessionManager.getCid()).toString(),
        'type'     : _paymentModeApiType.toString(),
        'device_id': _deviceId,
        'lt'       : _lt.toString(),
        'ln'       : _ln.toString(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    PAYMENT MODES API REQUEST    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await HttpService.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    PAYMENT MODES API RESPONSE   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _paymentModes = data
              .map((e) => PaymentMode.fromJson(e as Map<String, dynamic>))
              .toList();
          if (_paymentModes.isNotEmpty && _selectedPaymentModeId == null) {
            _selectedPaymentModeId = _paymentModes.first.id;
          }
        } else {
          _paymentModesError = 'API error';
          debugPrint('│ API error: ${json['error_msg']}');
        }
      } else {
        _paymentModesError = 'HTTP ${response.statusCode}';
        debugPrint('│ HTTP error: ${response.statusCode}');
      }
    } catch (e, st) {
      _paymentModesError = e.toString();
      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│   PAYMENT MODES FETCH ERROR     │');
      debugPrint('│ Error : $e');
      debugPrint('│ Stack : $st');
      debugPrint('└─────────────────────────────────┘');
    } finally {
      _loadingPaymentModes = false;
      notifyListeners();
    }
  }

  // ── Fetch Payment Methods (type: 59) ───────────────────────────────────────
  Future<void> fetchPaymentMethods() async {
    if (_loadingPaymentMethods) return;

    _loadingPaymentMethods = true;
    _paymentMethodsError   = null;
    notifyListeners();

    try {
      final body = {
        'cid'      : (await SessionManager.getCid()).toString(),
        'type'     : _paymentMethodApiType.toString(),
        'device_id': _deviceId,
        'lt'       : _lt.toString(),
        'ln'       : _ln.toString(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│  PAYMENT METHODS API REQUEST    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await HttpService.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│  PAYMENT METHODS API RESPONSE   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _paymentMethods = data
              .map((e) => PaymentMethod.fromJson(e as Map<String, dynamic>))
              .toList();
          if (_paymentMethods.isNotEmpty && _selectedPaymentMethodId == null) {
            _selectedPaymentMethodId = _paymentMethods.first.id;
          }
        } else {
          _paymentMethodsError = 'API error';
          debugPrint('│ API error: ${json['error_msg']}');
        }
      } else {
        _paymentMethodsError = 'HTTP ${response.statusCode}';
        debugPrint('│ HTTP error: ${response.statusCode}');
      }
    } catch (e, st) {
      _paymentMethodsError = e.toString();
      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│  PAYMENT METHODS FETCH ERROR    │');
      debugPrint('│ Error : $e');
      debugPrint('│ Stack : $st');
      debugPrint('└─────────────────────────────────┘');
    } finally {
      _loadingPaymentMethods = false;
      notifyListeners();
    }
  }

  // ── Fetch Locations (type: 58) ─────────────────────────────────────────────
  Future<void> fetchLocations() async {
    if (_loadingLocations) return;

    _loadingLocations = true;
    _locationsError   = null;
    notifyListeners();

    try {
      final body = {
        'cid'      : (await SessionManager.getCid()).toString(),
        'type'     : _locationApiType.toString(),
        'device_id': _deviceId,
        'lt'       : _lt.toString(),
        'ln'       : _ln.toString(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    MAIN LOCATION API REQUEST    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await HttpService.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│    MAIN LOCATION API RESPONSE   │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false) {
          final List<dynamic> data = json['data'] as List<dynamic>;
          _locations = data
              .map((e) => LocationData.fromJson(e as Map<String, dynamic>))
              .toList();
          if (_locations.isNotEmpty && _selectedLocationId == null) {
            _selectedLocationId = _locations.first.id;
          }
        } else {
          _locationsError = 'API error';
          debugPrint('│ API error: ${json['error_msg']}');
        }
      } else {
        _locationsError = 'HTTP ${response.statusCode}';
        debugPrint('│ HTTP error: ${response.statusCode}');
      }
    } catch (e, st) {
      _locationsError = e.toString();
      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│   MAIN LOCATION FETCH ERROR     │');
      debugPrint('│ Error : $e');
      debugPrint('│ Stack : $st');
      debugPrint('└─────────────────────────────────┘');
    } finally {
      _loadingLocations = false;
      notifyListeners();
    }
  }
  
}
