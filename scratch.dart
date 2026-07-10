import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final url = Uri.parse('https://tradesoft.co.in/api/mobile/index.php');
  
  // We want to test different potential ID keys for updating record 50 (or another one)
  final keysToTest = ['mid', 'rec_id', 'record_id', 'edit_id', 'ft_id', 'id_fund_transfer', 'update_id'];
  
  for (final key in keysToTest) {
    final body = {
      'type': '100',
      key: '50', // Passing the ID under this key
      'cid': '21472147',
      'uid': '4',
      'date': '2026-06-25',
      'from_acc': '5',
      'to_acc': '6',
      'amount': '500',
      'refr': 'Test Update with key $key',
      'lt': '123',
      'ln': '123',
      'device_id': '123',
    };
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );
      print('Key "$key": response = ${response.body}');
    } catch (e) {
      print('Key "$key": error $e');
    }
  }
}
