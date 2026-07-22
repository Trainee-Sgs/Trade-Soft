import 'dart:convert';
import 'package:http/http.dart' as http;
import '../shared_preference.dart';

class HttpService {
  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    // Retrieve token from SharedPreferences
    final token = await SessionManager.getToken();

    // If the body is a Map, we can automatically append the token if not present
    if (body is Map) {
      final Map<dynamic, dynamic> mutableBody = Map.from(body);
      
      // Convert all keys and values to strings for application/x-www-form-urlencoded compatibility
      final Map<String, String> finalBody = {};
      mutableBody.forEach((key, value) {
        finalBody[key.toString()] = value?.toString() ?? '';
      });

      if (!finalBody.containsKey('token') && token.isNotEmpty) {
        finalBody['token'] = token;
      }
      
      return http.post(
        url,
        headers: headers ?? {'Content-Type': 'application/x-www-form-urlencoded'},
        body: finalBody,
        encoding: encoding,
      );
    }

    // Default fallback if body is not a Map
    return http.post(
      url,
      headers: headers,
      body: body,
      encoding: encoding,
    );
  }
}
