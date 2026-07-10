import 'package:http/http.dart' as http;

void main() async {
  print('--- TESTING SALES INVOICE FETCH ---');
  final salesBody = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_53',
    'select': 'sm_main_form_53.,sm_main_form_53_1.',
    'join': 'INNER JOIN sm_main_form_53_1 ON sm_main_form_53.id=sm_main_form_53_1.mid',
  };
  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: salesBody,
    );
    print('Sales Invoices Status: ${response.statusCode}');
    String bodyText = response.body;
    if (bodyText.length > 500) {
      print('Sales Invoices Body (truncated): ${bodyText.substring(0, 500)}...');
    } else {
      print('Sales Invoices Body: $bodyText');
    }
  } catch (e) {
    print('Sales Invoices Error: $e');
  }

  print('\n--- TESTING PURCHASE INVOICE FETCH (WITH TYPO) ---');
  final piBodyTypo = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_61',
    'select': 'sm_main_form_61.,sm_main_form_61_1.',
    'join': 'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_5_1.mid',
  };
  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: piBodyTypo,
    );
    print('Purchase Invoices Typo Status: ${response.statusCode}');
    String bodyText = response.body;
    if (bodyText.length > 500) {
      print('Purchase Invoices Typo Body (truncated): ${bodyText.substring(0, 500)}...');
    } else {
      print('Purchase Invoices Typo Body: $bodyText');
    }
  } catch (e) {
    print('Purchase Invoices Typo Error: $e');
  }

  print('\n--- TESTING PURCHASE INVOICE FETCH (FIXED JOIN) ---');
  final piBodyFixed = {
    'cid': '21472147',
    'type': '70',
    'device_id': '123',
    'lt': '123',
    'ln': '123',
    'form': 'sm_main_form_61',
    'select': 'sm_main_form_61.,sm_main_form_61_1.',
    'join': 'INNER JOIN sm_main_form_61_1 ON sm_main_form_61.id=sm_main_form_61_1.mid',
  };
  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: piBodyFixed,
    );
    print('Purchase Invoices Fixed Status: ${response.statusCode}');
    String bodyText = response.body;
    if (bodyText.length > 500) {
      print('Purchase Invoices Fixed Body (truncated): ${bodyText.substring(0, 500)}...');
    } else {
      print('Purchase Invoices Fixed Body: $bodyText');
    }
  } catch (e) {
    print('Purchase Invoices Fixed Error: $e');
  }
}
