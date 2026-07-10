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
    'where': 'cus_id=159',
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
        for (var inv in data) {
          print('--- Invoice ID: ${inv['id']} ---');
          print('sno: ${inv['sno']}');
          print('status: ${inv['status']}');
          print('pay_type: ${inv['pay_type']}');
          print('pay_acc: ${inv['pay_acc']}');
          print('amountpaid: ${inv['amountpaid']}');
          print('amountdue: ${inv['amountdue']}');
          print('totalaftertax: ${inv['totalaftertax']}');
        }
      }
    }
    client.close();
  } catch (e) {
    print('Exception: $e');
  }
}
