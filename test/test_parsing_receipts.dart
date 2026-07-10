import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('--- TESTING RECEIPT PARSING ---');
  final body = {
    'type': '77',
    'cid': '21472147',
    'uid': '2',
    'device_id': '123',
    'ln': '123',
    'lt': '123',
    'form': 'sm_main_form_66',
    'select': '*',
  };
  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    final json = jsonDecode(response.body);
    if (json['error'] == false) {
      final list = json['data'] as List<dynamic>;
      print('Found ${list.length} receipts from API.');
      int parsedCount = 0;
      for (var item in list) {
        try {
          parseReceipt(item as Map<String, dynamic>);
          parsedCount++;
        } catch (e, st) {
          print('Failed parsing Receipt at index $parsedCount: $e\n$st');
          break;
        }
      }
      print('Successfully parsed $parsedCount / ${list.length} receipts.');
    } else {
      print('API Error: ${json['message']}');
    }
  } catch (e) {
    print('Receipt Fetch/Decode Error: $e');
  }
}

void parseReceipt(Map<String, dynamic> item) {
  final idVal = int.tryParse(item['id']?.toString() ?? '') ?? 0;
  final nameVal = item['name']?.toString() ?? '';
  final dateVal = item['date']?.toString() ?? '';
  final totalVal = double.tryParse(item['total']?.toString() ?? '') ?? 0.0;
  final payTypeVal = item['pay_type']?.toString() ?? '';
  final payAccVal = item['pay_acc']?.toString() ?? '';
  final remarkVal = item['remark']?.toString() ?? '';
  final snoVal = item['sno']?.toString() ?? '';
  final dDateVal = item['d_date']?.toString() ?? '';
}
