import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final cids = ['21472147', '21472148', '21472149'];
  for (var cid in cids) {
    print('=== TESTING COMPANY: $cid ===');
    final salesBody = {
      'cid': cid,
      'type': '70',
      'device_id': '123',
      'lt': '123',
      'ln': '123',
      'form': 'sm_main_form_53',
      'select': 'sm_main_form_53.,sm_main_form_53_1.',
      'join': 'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
    };
    try {
      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: salesBody,
      );
      final json = jsonDecode(response.body);
      print('Sales Invoice Status: ${response.statusCode}, Error: ${json['error']}, Message: ${json['message'] ?? json['error_msg']}, Count: ${json['count'] ?? json['data']?.length}');
    } catch (e) {
      print('Sales Invoice Error: $e');
    }

    final piBody = {
      'cid': cid,
      'type': '70',
      'device_id': '123',
      'lt': '123',
      'ln': '123',
      'form': 'sm_main_form_61',
      'select': 'sm_main_form_61.,sm_main_form_61_1.',
      'join': 'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_61_1.mid',
    };
    try {
      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: piBody,
      );
      final json = jsonDecode(response.body);
      print('Purchase Invoice Status: ${response.statusCode}, Error: ${json['error']}, Message: ${json['message'] ?? json['error_msg']}, Count: ${json['count'] ?? json['data']?.length}');
    } catch (e) {
      print('Purchase Invoice Error: $e');
    }
    print('');
  }
}
