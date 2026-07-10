import 'dart:convert';
import 'dart:io';

void main() async {
  final body = {
    'cid': '21472147',
    'type': '77',
    'uid': '2',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_51',
    'select': '*',
    'where': 'id=155',
  };

  try {
    final client = HttpClient();
    final request = await client.postUrl(Uri.parse('https://tradesoft.co.in/api/mobile/index.php'));
    request.headers.set('content-type', 'application/x-www-form-urlencoded');
    
    final bodyString = body.entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&');
    request.write(bodyString);
    
    final response = await request.close();
    if (response.statusCode == 200) {
      final responseBody = await response.transform(utf8.decoder).join();
      print(responseBody);
    } else {
      print('HTTP Status: ${response.statusCode}');
    }
    client.close();
  } catch (e) {
    print('Exception: $e');
  }
}
