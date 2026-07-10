import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> check(String version) async {
  final body = {
    'type': '99',
    'ln': '123',
    'lt': '23',
    'device_id': '23',
    'version': version,
    'uid': '2',
  };
  final response = await http.post(
    Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
    headers: {'Content-Type': 'application/x-www-form-urlencoded'},
    body: body,
  );
  print('Version ' + version + ' -> Status: ' + response.statusCode.toString() + ', Body: ' + response.body);
}

void main() async {
  await check('1');
  await check('2');
  await check('3');
}
