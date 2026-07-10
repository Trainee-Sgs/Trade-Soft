import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('--- TESTING SALES INVOICE PARSING ---');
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
    final json = jsonDecode(response.body);
    if (json['error'] == false) {
      final list = json['data'] as List<dynamic>;
      print('Found ${list.length} sales invoices from API.');
      int parsedCount = 0;
      for (var item in list) {
        try {
          parseSalesInvoice(item as Map<String, dynamic>);
          parsedCount++;
        } catch (e, st) {
          print('Failed parsing Sales Invoice at index $parsedCount: $e\n$st');
          break;
        }
      }
      print('Successfully parsed $parsedCount / ${list.length} sales invoices.');
    } else {
      print('API Error: ${json['message']}');
    }
  } catch (e) {
    print('Sales Fetch/Decode Error: $e');
  }

  print('\n----------------------------------------\n');

  print('--- TESTING PURCHASE INVOICE PARSING ---');
  final piBody = {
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
      body: piBody,
    );
    final json = jsonDecode(response.body);
    if (json['error'] == false) {
      final list = json['data'] as List<dynamic>;
      print('Found ${list.length} purchase invoices from API.');
      int parsedCount = 0;
      for (var item in list) {
        try {
          parsePurchaseInvoice(item as Map<String, dynamic>);
          parsedCount++;
        } catch (e, st) {
          print('Failed parsing Purchase Invoice at index $parsedCount: $e\n$st');
          break;
        }
      }
      print('Successfully parsed $parsedCount / ${list.length} purchase invoices.');
    } else {
      print('API Error: ${json['message']}');
    }
  } catch (e) {
    print('Purchase Fetch/Decode Error: $e');
  }
}

void parseSalesInvoice(Map<String, dynamic> json) {
  String payModeStr = 'CASH';
  final tMode = json['t_mode']?.toString() ?? '1';
  if (tMode == '2') {
    payModeStr = 'CARD';
  } else if (tMode == '3') {
    payModeStr = 'UPI';
  } else if (tMode == '4') {
    payModeStr = 'CREDIT';
  }

  final rawItems = json['items'];
  List<Map<String, String>> parsedItems = [];
  if (rawItems is List) {
    for (var item in rawItems) {
      if (item is Map) {
        parsedItems.add({
          'pname': item['pname']?.toString() ?? item['name']?.toString() ?? 'Item',
          'name': item['pname']?.toString() ?? item['name']?.toString() ?? 'Item',
          'pid': item['pid']?.toString() ?? '',
          'qty': item['qty']?.toString() ?? '1',
          'price': item['price']?.toString() ?? item['pprice']?.toString() ?? '0',
          'tax_per': item['tax_per']?.toString() ?? '0',
          'tax': item['tax']?.toString() ?? item['taxamt']?.toString() ?? item['tax_amt']?.toString() ?? '0',
          'taxable': item['taxable']?.toString() ?? '0',
          'totalaftertax': item['totalaftertax']?.toString() ?? item['total']?.toString() ?? '0',
          'total': item['totalaftertax']?.toString() ?? item['total']?.toString() ?? '0',
          'cgst': item['cgst']?.toString() ?? '0',
          'sgst': item['sgst']?.toString() ?? '0',
          'igst': item['igst']?.toString() ?? '0',
          'dis': item['dis']?.toString() ?? '0',
          'disc': item['disc']?.toString() ?? '0',
          'sub_id': item['sub_id']?.toString() ?? '',
          'batch': item['batch']?.toString() ?? '',
        });
      }
    }
  }

  // Creating a dummy object variables to check all fields parsing
  final id = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
  final date = json['date']?.toString() ?? '';
  final dueDate = json['due_date']?.toString() ?? '';
  final reference = json['refr']?.toString() ?? '';
  final vNo = json['v_no']?.toString() ?? '';
  final payMode = payModeStr;
  final discount = double.tryParse(json['Discount']?.toString() ?? '0') ?? 0;
  final taxTotal = double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0;
  final amountPaid = double.tryParse(json['amountpaid']?.toString() ?? '0') ?? 0;
  final amountDue = double.tryParse(json['amountdue']?.toString() ?? '0') ?? 0;
  final totalAfterTax = double.tryParse(json['totalaftertax']?.toString() ?? '0') ?? 0;
  final round = double.tryParse(json['round']?.toString() ?? '0') ?? 0;
  final adjustAmt = double.tryParse(json['adjust_amt']?.toString() ?? '0') ?? 0;
  final cusId = json['cus_id']?.toString() ?? '';
  final cusName = json['name']?.toString() ?? '';
  final cusPhone = json['mobile']?.toString() ?? '';
  final cusAddress = json['address']?.toString() ?? '';
  final taxType = json['mtax_type_name']?.toString() ?? json['mtax_type']?.toString() ?? '';
  final taxMode = json['mtax_name']?.toString() ?? json['mtax']?.toString() ?? '1';
  final printUrl = json['print_url']?.toString() ?? '';
}

void parsePurchaseInvoice(Map<String, dynamic> json) {
  List<dynamic> parsedItems = [];
  final rawSub = json['items'] ?? json['subdata'];
  if (rawSub is List) {
    for (var e in rawSub) {
      final map = e as Map<String, dynamic>;
      final id = int.tryParse(map['id']?.toString() ?? '0') ?? 0;
      final productName = map['pname']?.toString() ?? '';
      final batch = map['batch']?.toString() ?? '';
      final price = double.tryParse(map['price']?.toString() ?? '0') ?? 0;
      final salesPrice = double.tryParse(map['fprice']?.toString() ?? '0') ?? 0;
      final qty = double.tryParse(map['qty']?.toString() ?? '0') ?? 0;
      final taxPer = double.tryParse(map['tax_per']?.toString() ?? '0') ?? 0;
      final taxAmt = double.tryParse(map['tax']?.toString() ?? '0') ?? 0;
      final taxableAmt = double.tryParse(map['taxable']?.toString() ?? '0') ?? 0;
      final cgst = double.tryParse(map['cgst']?.toString() ?? '0') ?? 0;
      final sgst = double.tryParse(map['sgst']?.toString() ?? '0') ?? 0;
      final igst = double.tryParse(map['igst']?.toString() ?? '0') ?? 0;
      final discAmt = double.tryParse(map['disc']?.toString() ?? '0') ?? 0;
      final total = double.tryParse(map['totalaftertax']?.toString() ?? map['total']?.toString() ?? '0') ?? 0;
    }
  }

  final id = int.tryParse(json['id']?.toString() ?? '0') ?? 0;
  final invoiceNo = json['sno']?.toString() ?? json['invoice_no']?.toString() ?? '';
  final supplier = json['name']?.toString() ?? '';
  final phone = json['mobile']?.toString() ?? '';
  final address = json['address']?.toString() ?? '';
  final date = json['date']?.toString() ?? '';
  final dueDate = json['due_date']?.toString() ?? '';
  final poRef = json['refr']?.toString() ?? '';
  final sType = int.tryParse(json['s_type']?.toString() ?? '') ?? 0;
  final mtaxType = int.tryParse(json['mtax_type']?.toString() ?? '') ?? 0;
  final mtax = int.tryParse(json['mtax']?.toString() ?? '') ?? 0;
  final tcs = json['mtcs_type']?.toString() ?? json['tcs']?.toString() ?? '';
  final subTotal = double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0;
  final taxTotal = double.tryParse(json['taxtotal']?.toString() ?? '0') ?? 0;
  final freight = double.tryParse(json['freight']?.toString() ?? '0') ?? 0;
  final others = double.tryParse(json['other']?.toString() ?? '0') ?? 0;
  final roundOff = double.tryParse(json['round']?.toString() ?? '0') ?? 0;
  final discount = double.tryParse(json['Discount']?.toString() ?? json['discount']?.toString() ?? '0') ?? 0;
  final total = double.tryParse(json['totalaftertax']?.toString() ?? json['total']?.toString() ?? '0') ?? 0;
  final paymentMethod = json['pay_type']?.toString() ?? '';
  final amountPaid = double.tryParse(json['amountpaid']?.toString() ?? json['paid_amount']?.toString() ?? '0') ?? 0;
  final deliveryStatus = json['status']?.toString() ?? '';
  final stockLoc = json['stock_loc']?.toString() ?? '';
  final discType = int.tryParse(json['sdtype']?.toString() ?? '1') ?? 1;
  final printUrl = json['print_url']?.toString() ?? '';
}
