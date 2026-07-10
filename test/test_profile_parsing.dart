import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('--- TESTING PROFILE API ---');
  final body = {
    'type': '89',
    'device_id': '44',
    'lt': '31',
    'ln': '80',
    'mobile': '9443091028',
  };

  try {
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );

    print('HTTP Status: ${response.statusCode}');
    print('Raw response body: ${response.body}');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      if (json['error'] == false) {
        final list = json['data'] as List?;
        if (list != null && list.isNotEmpty) {
          final first = list[0] as Map<String, dynamic>;
          print('Successfully parsed Kannan profile data:');
          print('  ID: ${first['id']}');
          print('  CID: ${first['cid']}');
          print('  Name: ${first['name']}');
          print('  Mobile: ${first['mobile']}');
          print('  Company details count: ${first['company_details']?.length}');
        } else {
          print('Data list is empty.');
        }
      } else {
        print('API Error: ${json['message']}');
      }
    } else {
      print('Failed with status: ${response.statusCode}');
    }
  } catch (e) {
    print('Profile Fetch/Decode Error: $e');
  }
}
