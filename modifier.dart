import 'dart:io';

void main() {
  final file = File('lib/Sales/sales_return_invoice.dart');
  var content = file.readAsStringSync();

  // 1. Add LocationData class at the top
  if (!content.contains('class SalesReturnLocationData')) {
    content = content.replaceFirst('class SalesReturnInvoicePage', '''
class SalesReturnLocationData {
  final String id;
  final String name;
  SalesReturnLocationData({required this.id, required this.name});
  factory SalesReturnLocationData.fromJson(Map<String, dynamic> json) {
    return SalesReturnLocationData(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class SalesReturnInvoicePage''');
  }

  // 2. Add State Variables
  if (!content.contains('List<SalesReturnLocationData> _locations')) {
    content = content.replaceFirst('  String _query = \'\';', '''
  String _query = '';
  List<SalesReturnLocationData> _locations = [];
  bool _loadingLocations = false;
  String? _selectedLocationId;
  String _itemsDeliveryOn = 'Immediate Delivery On';
  final _round = TextEditingController(text: '0');
''');
  }

  // 3. Add to init/dispose
  if (!content.contains('_fetchLocations();')) {
    content = content.replaceFirst('      _fetchReturnList();\n    });', '''
      _fetchReturnList();
      _fetchLocations();
    });''');
  }

  if (!content.contains('_round.dispose();')) {
    content = content.replaceFirst('    for (final i in _items) i.dispose();', '''
    _round.dispose();
    for (final i in _items) i.dispose();''');
  }

  if (!content.contains('_round.text = \'0\';')) {
    content = content.replaceFirst('        for (final i in _items) i.dispose();', '''
        _round.text = '0';
        _itemsDeliveryOn = 'Immediate Delivery On';
        for (final i in _items) i.dispose();''');
  }

  // 4. Add _fetchLocations and _mainLocationDropdown methods
  if (!content.contains('_fetchLocations() async')) {
    content = content.replaceFirst('  Future<void> _fetchReturnList() async {', '''
  Future<void> _fetchLocations() async {
    if (_loadingLocations) return;
    setState(() => _loadingLocations = true);
    try {
      final cid = await SessionManager.getCid();
      final deviceId = await SessionManager.getDeviceId();
      final lt = await SessionManager.getLt();
      final ln = await SessionManager.getLn();
      final body = {
        'cid': cid.toString(),
        'type': '58',
        'device_id': deviceId,
        'lt': lt.toString(),
        'ln': ln.toString(),
      };
      final response = await http.post(
        Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        if (json['error'] == false || json['error'] == 'false') {
          final List<dynamic> data = json['data'] as List<dynamic>;
          final locs = data.map((e) => SalesReturnLocationData.fromJson(e as Map<String, dynamic>)).toList();
          setState(() {
            _locations = locs;
            if (_locations.isNotEmpty) {
              _selectedLocationId = _locations.first.id;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching locations: \$e');
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  Widget _mainLocationDropdown() {
    if (_loadingLocations) {
      return Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryLight)),
        ),
      );
    }
    if (_locations.isEmpty) {
      return _dd('Main Location', ['Main Location'], (v) {});
    }
    return DropdownButtonFormField<String>(
      value: _selectedLocationId ?? _locations.first.id,
      isExpanded: true,
      onChanged: (v) => setState(() => _selectedLocationId = v),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
      style: const TextStyle(fontSize: 13, color: AppColors.textDark),
      decoration: _dec(''),
      items: _locations
          .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
          .toList(),
    );
  }

  Future<void> _fetchReturnList() async {''');
  }

  // 5. Update _grandTotal
  content = content.replaceFirst(
      'double get _grandTotal => _items.fold(0.0, (s, i) => s + i.total);',
      'double get _grandTotal => _items.fold(0.0, (s, i) => s + i.total) + (double.tryParse(_round.text) ?? 0.0);');

  // 6. Update payload in _saveReturn
  content = content.replaceFirst('''      taxModeName: localTaxMode,
      round: 0.0,
      amountPaid: 0.0,
      msType: '1',
      items: payloadItems,''', '''      taxModeName: localTaxMode,
      round: double.tryParse(_round.text) ?? 0.0,
      amountPaid: 0.0,
      msType: '1',
      location: _selectedLocationId ?? '',
      itemDeliveryOn: _itemsDeliveryOn,
      items: payloadItems,''');

  // 7. Inject UI into Return Info accordion
  content = content.replaceFirst('''              const SizedBox(height: 10),
              _lbl('Reference No'),
              _tf(_refCtrl, 'e.g. INV-001'),''', '''              const SizedBox(height: 10),
              _lbl('Reference No'),
              _tf(_refCtrl, 'e.g. INV-001'),
              const SizedBox(height: 10),
              _lbl('Main Location'),
              _mainLocationDropdown(),
              const SizedBox(height: 10),
              _lbl('Items Delivery'),
              DropdownButtonFormField<String>(
                value: _itemsDeliveryOn,
                isExpanded: true,
                onChanged: (v) => setState(() => _itemsDeliveryOn = v!),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
                style: const TextStyle(fontSize: 13, color: AppColors.textDark),
                decoration: _dec(''),
                items: ['Immediate Delivery On', 'Immediate Delivery Off']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
                    .toList(),
              ),''');

  // 8. Inject Round UI into Return Items
  content = content.replaceFirst('''              if (_items.any((i) => i.product != null)) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),''', '''              if (_items.any((i) => i.product != null)) ...[
                const SizedBox(height: 10),
                _row2(
                  const SizedBox(),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _lbl('Round'),
                    _tf(_round, '0', kb: TextInputType.number, onChange: () => setState(() {})),
                  ]),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),''');

  file.writeAsStringSync(content);
  print('Modification complete.');
}
