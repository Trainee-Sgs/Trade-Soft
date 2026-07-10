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
        print('  Error: ${json['error']}, Msg: ${json['message'] ?? json['error_msg']}, Data/Dropdown Length: ${json['data']?.length ?? json['dropdown']?.length}');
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

  // type: 59 (Accounts)
  await testQuery('Accounts (type 59)', {
    'type': '59',
    'cid': cid,
    'uid': '2',
    'device_id': '123',
    'ln': '123',
    'lt': '123',
  });

  // type: 71 (Pay Types)
  await testQuery('Pay Types (type 71)', {
    'type': '71',
    'cid': cid,
    'lt': '123',
    'ln': '123',
    'device_id': '123',
    'list_id': '22',
  });
}
