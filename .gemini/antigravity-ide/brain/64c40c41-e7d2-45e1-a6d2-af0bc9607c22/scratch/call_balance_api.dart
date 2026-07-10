import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();

  // Test 1: ID '2' (Bala Sankar ID)
  // Test 2: Name 'Bala Sankar'
  // Test 3: ID '155' (New ledger)
  final tests = [
    {'name': '2', 'desc': 'Bala Sankar ID 2'},
    {'name': 'Bala Sankar', 'desc': 'Bala Sankar Name'},
    {'name': '155', 'desc': 'New Ledger ID 155'},
  ];

  for (var t in tests) {
    final body = {
      'cid': '21472147',
      'type': '90',
      'uid': '2',
      'device_id': '123',
      'lt': '123',
      'ln': '123',
      'name': t['name']!,
    };

    try {
      final request = await client.postUrl(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'));
      request.headers.set('content-type', 'application/x-www-form-urlencoded');
      
      final bodyString = body.entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&');
      request.write(bodyString);
      
      final response = await request.close();
      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        print('${t['desc']}: $responseBody');
      }
    } catch (e) {
      print('Error testing ${t['desc']}: $e');
    }
  }
  client.close();
}
