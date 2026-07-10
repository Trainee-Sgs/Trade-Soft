import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> testParams(String label, Map<String, String> extraParams) async {
  final body = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_53',
    'select': 'sm_main_form_53.id,sm_main_form_53.date',
    'join': 'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
    ...extraParams,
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
        print('  First 5 IDs: ${data.take(5).map((e) => e['id']).toList()}');
      }
    }
  } catch (e) {
    print('[$label] Exception: $e');
  }
  print('');
}

void main() async {
  print('--- PROBING PAGINATION PARAMETERS ---');
  await testParams('limit: 10', {'limit': '10'});
  await testParams('limit: 5', {'limit': '5'});
  await testParams('offset: 10', {'limit': '10', 'offset': '10'});
  await testParams('page: 1', {'page': '1'});
  await testParams('form_limit: 10', {'form_limit': '10'});
  await testParams('count: 10', {'count': '10'});
}
