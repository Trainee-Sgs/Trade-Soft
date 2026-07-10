import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('--- SIMULATING RECEIPT FLOW ---');
  final cid = '21472147';
  final uid = '2';
  final deviceId = '123';
  final lt = '0.0';
  final ln = '0.0';

  Map<String, String> ledgerMap = {};
  Map<String, String> accountMap = {};
  Map<String, String> payTypeValueToLabel = {};

  try {
    // 1. Fetch Ledgers
    print('Fetching Ledgers...');
    final ledgerRes = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'type': '77',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'form': 'sm_main_form_51',
        'select': 'id,name',
      },
    );

    if (ledgerRes.statusCode == 200) {
      final Map<String, dynamic> resJson = jsonDecode(ledgerRes.body);
      if (resJson['error'] == false || resJson['error'] == 'false') {
        final List data = resJson['data'] ?? [];
        for (var item in data) {
          final idVal = item['id']?.toString() ?? '';
          final nameVal = item['name']?.toString().trim() ?? '';
          if (idVal.isNotEmpty && nameVal.isNotEmpty) {
            ledgerMap[idVal] = nameVal;
          }
        }
        print('  Successfully loaded ${ledgerMap.length} ledgers.');
      } else {
        print('  Error loading ledgers: ${resJson['message']}');
      }
    } else {
      print('  HTTP ${ledgerRes.statusCode} loading ledgers');
    }

    // 2. Fetch Accounts
    print('Fetching Accounts...');
    final payMethodRes = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'type': '59',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
      },
    );

    if (payMethodRes.statusCode == 200) {
      final Map<String, dynamic> resJson = jsonDecode(payMethodRes.body);
      if (resJson['error'] == false || resJson['error'] == 'false') {
        final List data = resJson['data'] ?? [];
        for (var item in data) {
          final idVal = item['id']?.toString() ?? '';
          final nameVal = item['name']?.toString() ?? '';
          if (idVal.isNotEmpty && nameVal.isNotEmpty) {
            accountMap[idVal] = nameVal;
          }
        }
        print('  Successfully loaded ${accountMap.length} accounts.');
      } else {
        print('  Error loading accounts: ${resJson['message']}');
      }
    } else {
      print('  HTTP ${payMethodRes.statusCode} loading accounts');
    }

    // 3. Fetch Pay Types
    print('Fetching Pay Types...');
    final payTypeRes = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'type': '71',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'list_id': '22',
      },
    );

    if (payTypeRes.statusCode == 200) {
      final Map<String, dynamic> resJson = jsonDecode(payTypeRes.body);
      if (resJson['error'] == false || resJson['error'] == 'false') {
        final List dropdown = resJson['dropdown'] ?? [];
        for (var item in dropdown) {
          final value = item['value']?.toString() ?? '';
          final label = item['label']?.toString() ?? '';
          final id = item['id']?.toString() ?? '';
          if (value.isNotEmpty && label.isNotEmpty) {
            payTypeValueToLabel[value] = label;
            if (id.isNotEmpty) {
              payTypeValueToLabel[id] = label;
            }
          }
        }
        print('  Successfully loaded ${payTypeValueToLabel.length} pay types.');
      } else {
        print('  Error loading pay types: ${resJson['message']}');
      }
    } else {
      print('  HTTP ${payTypeRes.statusCode} loading pay types');
    }

    // 4. Fetch Receipts
    print('Fetching Receipts...');
    final response = await http.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'type': '77',
        'cid': cid,
        'uid': uid,
        'device_id': deviceId,
        'ln': ln,
        'lt': lt,
        'form': 'sm_main_form_66',
        'select': '*',
      },
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> resJson = jsonDecode(response.body);
      if (resJson['error'] == false || resJson['error'] == 'false') {
        final data = resJson['data'];
        if (data is List) {
          int count = 0;
          for (var item in data) {
            final idVal = int.tryParse(item['id']?.toString() ?? '') ?? 0;
            final nameVal = item['name']?.toString() ?? '';
            final dateVal = item['date']?.toString() ?? '';
            final totalVal = double.tryParse(item['total']?.toString() ?? '') ?? 0.0;
            final payTypeVal = item['pay_type']?.toString() ?? '';
            final payAccVal = item['pay_acc']?.toString() ?? '';
            final remarkVal = item['remark']?.toString() ?? '';
            final snoVal = item['sno']?.toString() ?? '';
            final dDateVal = item['d_date']?.toString() ?? '';

            final customerName = ledgerMap[nameVal] ?? nameVal;
            final payTypeLabel = payTypeValueToLabel[payTypeVal] ?? payTypeVal;
            final payAccLabel = accountMap[payAccVal] ?? payAccVal;

            count++;
          }
          print('Successfully loaded and parsed $count receipts.');
        } else {
          print('Data is not a list: $data');
        }
      } else {
        print('Error response: ${resJson['message']}');
      }
    } else {
      print('HTTP ${response.statusCode}');
    }

  } catch (e, st) {
    print('Error: $e\n$st');
  }
}
