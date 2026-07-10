import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final salesBody = {
    'cid': '21472147',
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
    final first = json['data'][0];
    print('=== FIRST SALES INVOICE KEYS & VALUES ===');
    first.forEach((k, v) {
      if (k == 'items' || k == 'subdata' || v.toString().length > 100) {
        print('$k (${v.runtimeType}): ${v.toString().substring(0, 100)}...');
      } else {
        print('$k (${v.runtimeType}): $v');
      }
    });
  } catch (e) {
    print('Sales Inspect Error: $e');
  }

  print('\n----------------------------------------\n');

  final piBody = {
    'cid': '21472147',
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
    final first = json['data'][0];
    print('=== FIRST PURCHASE INVOICE KEYS & VALUES ===');
    first.forEach((k, v) {
      if (k == 'items' || k == 'subdata' || v.toString().length > 100) {
        print('$k (${v.runtimeType}): ${v.toString().substring(0, 100)}...');
      } else {
        print('$k (${v.runtimeType}): $v');
      }
    });
  } catch (e) {
    print('Purchase Inspect Error: $e');
  }
}
