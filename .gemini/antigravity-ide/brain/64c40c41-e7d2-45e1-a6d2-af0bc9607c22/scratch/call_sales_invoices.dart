import 'dart:convert';
import 'dart:io';

void main() async {
  final body = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_53',
    'select': 'id, sno, name, cus_id, totalaftertax, amountdue, amountpaid',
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
      final json = jsonDecode(responseBody);
      if (json['error'] == false || json['error'] == 'false') {
        final List data = json['data'] as List;
        print('Total invoices: ${data.length}');
        final start = data.length > 5 ? data.length - 5 : 0;
        for (var i = start; i < data.length; i++) {
          print('Invoice ${i + 1}: ${data[i]}');
        }
      } else {
        print('API Error: ${json['message']}');
      }
    } else {
      print('HTTP Status: ${response.statusCode}');
    }
    client.close();
  } catch (e) {
    print('Exception: $e');
  }
}
