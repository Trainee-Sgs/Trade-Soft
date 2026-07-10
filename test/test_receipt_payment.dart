import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> testQuery(String name, Map<String, String> body) async {
  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    print('$name Status: ${response.statusCode}');
    if (response.body.isNotEmpty) {
      try {
        final json = jsonDecode(response.body);
        print('  Error: ${json['error']}, Msg: ${json['message'] ?? json['error_msg']}, Count: ${json['count'] ?? json['data']?.length}');
        if (json['data'] is List && (json['data'] as List).isNotEmpty) {
          print('  First Record Keys: ${(json['data'] as List).first.keys.toList()}');
        }
      } catch (_) {
        print('  Body: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}');
      }
    } else {
      print('  Body: (empty)');
    }
  } catch (e) {
    print('$name Exception: $e');
  }
}

void main() async {
  final cid = '21472147';

  // 1. Receipts lookup ledgers
  await testQuery('Receipt Lookup Ledgers', {
    'type': '77',
    'cid': cid,
    'uid': '2',
    'device_id': '123',
    'ln': '123',
    'lt': '123',
    'form': 'sm_main_form_51',
    'select': 'id,name',
  });

  // 2. Receipts list
  await testQuery('Receipts List (Form 66)', {
    'type': '77',
    'cid': cid,
    'uid': '2',
    'device_id': '123',
    'ln': '123',
    'lt': '123',
    'form': 'sm_main_form_66',
    'select': '*',
  });

  // 3. Payments list
  await testQuery('Payments List (Form 67)', {
    'type': '77',
    'cid': cid,
    'uid': '2',
    'device_id': '123',
    'ln': '123',
    'lt': '123',
    'form': 'sm_main_form_67',
    'select': '*',
  });
}
