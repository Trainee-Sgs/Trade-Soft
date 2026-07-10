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
  final cid = '21472148';

  // 1. Sales Order
  await testQuery('Sales Order (Form 57)', {
    'cid': cid,
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_57',
    'select': 'sm_main_form_57.,sm_main_form_57_1.',
    'join': 'INNER JOIN sm_main_form_57_1 ON sm_main_form_57.id = sm_main_form_57_1.mid',
  });

  // 2. Purchase Order
  await testQuery('Purchase Order (Form 62)', {
    'cid': cid,
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_62',
    'select': 'sm_main_form_62.,sm_main_form_62_1.',
    'join': 'INNER JOIN sm_main_form_62_1 ON sm_main_form_62.id=sm_main_form_62_1.mid',
  });

  // 3. Sales Invoice
  await testQuery('Sales Invoice (Form 53)', {
    'cid': cid,
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_53',
    'select': 'sm_main_form_53.,sm_main_form_53_1.',
    'join': 'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
  });

  // 4. Purchase Invoice (Typo)
  await testQuery('Purchase Invoice Typo (Form 61)', {
    'cid': cid,
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_61',
    'select': 'sm_main_form_61.,sm_main_form_61_1.',
    'join': 'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_5_1.mid',
  });

  // 5. Purchase Invoice (Fixed)
  await testQuery('Purchase Invoice Fixed (Form 61)', {
    'cid': cid,
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_61',
    'select': 'sm_main_form_61.,sm_main_form_61_1.',
    'join': 'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_61_1.mid',
  });
}
