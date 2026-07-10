import 'package:http/http.dart' as http;

void main() async {
  for (int i = 50; i <= 69; i++) {
    final body = {
      'type': i.toString(),
      'cid': '21472147',
      'device_id': '123',
      'lt': '123',
      'ln': '123',
      'uid': '2',
    };

    try {
      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );
      
      String result = response.body.replaceAll('\n', '').replaceAll('\r', '');
      if (result.length > 100) result = '${result.substring(0, 100)}...';
      print('Type $i: ${response.statusCode} - $result');
    } catch (e) {
      print('Type $i: Error $e');
    }
  }
}
