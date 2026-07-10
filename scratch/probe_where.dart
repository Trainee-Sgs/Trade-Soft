import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> testWhere(String label, String whereClause) async {
  final body = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_53',
    'select': 'sm_main_form_53.id,sm_main_form_53.date',
    'join': 'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
    'where': whereClause,
  };

  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    final json = jsonDecode(response.body);
    print('[$label] Status: ${response.statusCode}');
    print('  Error: ${json['error']}');
    if (json['error'] == true) {
      print('  Message: ${json['message'] ?? json['error_msg']}');
    } else {
      final List data = json['data'] ?? [];
      print('  Count: ${data.length}');
      if (data.isNotEmpty) {
        print('  First row: ${data.first}');
      }
    }
  } catch (e) {
    print('[$label] Exception: $e');
  }
  print('');
}

void main() async {
  print('--- PROBING WHERE CLAUSES ---');
  await testWhere('No Where', '');
  await testWhere('id = 1', 'id = 1');
  await testWhere('sm_main_form_53.id = 1', 'sm_main_form_53.id = 1');
  await testWhere('id > 1', 'id > 1');
  await testWhere('id >= 1', 'id >= 1');
  await testWhere('date = 2026-06-25', 'date = "2026-06-25"');
  await testWhere('date >= 2026-06-01', 'date >= "2026-06-01"');
  await testWhere('sm_main_form_53.date >= 2026-06-01', 'sm_main_form_53.date >= "2026-06-01"');
}
