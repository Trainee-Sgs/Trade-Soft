import 'dart:convert';

import '../Services/http_service.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';
import 'package:trade_soft/Provider/sales_quotation_provider.dart' show SqStockLocationModel;
import 'package:trade_soft/Provider/sales_order_provider.dart' show ProductModel;

class OpeningStockProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  // ── State ──────────────────────────────────────────────────────────────────
  final bool _isLoading = false;
  String? _error;

  List<SqStockLocationModel> _stockLocations = [];
  bool _stockLocationsLoading = false;
  String? _stockLocationsError;

  List<ProductModel> _products = [];
  bool _productsLoading = false;
  String? _productsError;

  bool _isSaving = false;
  String? _saveError;

  // ── Getters ────────────────────────────────────────────────────────────────
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<SqStockLocationModel> get stockLocations => _stockLocations;
  bool get stockLocationsLoading => _stockLocationsLoading;
  String? get stockLocationsError => _stockLocationsError;

  List<ProductModel> get products => _products;
  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;

  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

  // ── Fetch Stock Locations (type 58) ─────────────────────────────────────────
  Future<void> fetchStockLocations() async {
    if (_stockLocationsLoading) return;
    _stockLocationsLoading = true;
    _stockLocationsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'cid': cid.toString(),
          'type': '58',
          'device_id': deviceId,
          'lt': lt.toString(),
          'ln': ln.toString(),
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          _stockLocations = (json['data'] as List? ?? [])
              .map((e) => SqStockLocationModel.fromJson(e))
              .toList();
        } else {
          _stockLocationsError = json['message']?.toString();
        }
      } else {
        _stockLocationsError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _stockLocationsError = 'Network error: $e';
    } finally {
      _stockLocationsLoading = false;
      notifyListeners();
    }
  }

  // ── Fetch Products (type 47) ───────────────────────────────────────────────
  Future<void> fetchProducts() async {
    if (_productsLoading) return;
    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'cid': cid.toString(),
          'type': '47',
          'device_id': deviceId,
          'lt': lt.toString(),
          'ln': ln.toString(),
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          _products = (json['data'] as List? ?? [])
              .map((e) => ProductModel.fromJson(e))
              .toList();
        } else {
          _productsError = json['message']?.toString();
        }
      } else {
        _productsError = 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      _productsError = 'Network error: $e';
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Search Products Online (type 57) ───────────────────────────────────────
  Future<void> searchProductsOnline({required String query}) async {
    if (query.trim().isEmpty) {
      _products = [];
      notifyListeners();
      return;
    }
    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'cid': cid.toString(),
          'type': '57',
          'search': query.trim(),
          'device_id': deviceId,
          'lt': lt.toString(),
          'ln': ln.toString(),
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          _products = (json['data'] as List? ?? [])
              .map((e) => ProductModel.fromJson(e))
              .toList();
        } else {
          _productsError = json['message']?.toString();
          _products = [];
        }
      } else {
        _productsError = 'Server error';
        _products = [];
      }
    } catch (e) {
      _productsError = 'Network error';
      _products = [];
    } finally {
      _productsLoading = false;
      notifyListeners();
    }
  }

  // ── Save Opening Stock ─────────────────────────────────────────────────────
  // Placeholder API call since exact type is unknown.
  Future<bool> saveOpeningStock({
    required String date,
    required String locationId,
    required String productId,
    required String price,
    required String quantity,
    required String reference,
  }) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final cid = await SessionManager.getCid();
      final uid = await SessionManager.getUid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();

      final body = {
        'cid': cid.toString(),
        'uid': uid.toString(),
        'type': 'TODO_OPENING_STOCK_TYPE', // Replace with exact API type
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
        'date': date,
        'location_id': locationId,
        'product_id': productId,
        'price': price,
        'qty': quantity,
        'reference': reference,
      };

      debugPrint('[OpeningStock] Save Request: $body');
      
      // Stubbing success for now because API type is unknown
      await Future.delayed(const Duration(seconds: 1));
      
      _isSaving = false;
      notifyListeners();
      return true;
      /*
      final response = await HttpService.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['error'] == false) {
          _isSaving = false;
          notifyListeners();
          return true;
        } else {
          _saveError = json['message']?.toString() ?? 'Save failed';
        }
      } else {
        _saveError = 'Server error: ${response.statusCode}';
      }
      */
    } catch (e) {
      _saveError = 'Network error: $e';
    }

    _isSaving = false;
    notifyListeners();
    return false;
  }
}
