import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:trade_soft/shared_preference.dart';

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Colors.white;
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const cyan = Color(0xFF17A2B8);
  static const green = Color(0xFF28A745);
  static const blue = Color(0xFF007BFF);
  static const yellow = Color(0xFFFFC107);
  static const red = Color(0xFFDC3545);
}

class ProductRecord {
  final int id;
  final String code;
  final String name;
  final String category;
  final String uom;
  final String taxRate;
  final String hsnCode;
  final String brandCompany;
  final String specialCode;
  final String type;
  final String size;
  final String tamilName;
  final String description;
  final String subCategory;
  final String stockSaleType;
  final String rack;
  final String minLimit;
  final String pointValue;
  final String nonTax;
  final String chasisNo;
  final String engineNo;
  final String date;

  const ProductRecord({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.uom,
    required this.taxRate,
    required this.hsnCode,
    required this.brandCompany,
    this.specialCode = '',
    this.type = '',
    this.size = '',
    this.tamilName = '',
    this.description = '',
    this.subCategory = '',
    this.stockSaleType = '',
    this.rack = '',
    this.minLimit = '',
    this.pointValue = '',
    this.nonTax = '',
    this.chasisNo = '',
    this.engineNo = '',
    this.date = '',
  });
}

// ══════════════════════════════════════════════════════════════════════════════
//  COLLAPSIBLE SECTION
// ══════════════════════════════════════════════════════════════════════════════
class _CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final bool isExpanded;
  final VoidCallback onToggle;
  final double radius;
  final double secPad;
  final double secMb;
  final double fontCardTitle;
  final double gapSm;

  const _CollapsibleSection({
    required this.title,
    required this.child,
    required this.isExpanded,
    required this.onToggle,
    required this.radius,
    required this.secPad,
    required this.secMb,
    required this.fontCardTitle,
    required this.gapSm,
  });

  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _heightFactor;
  late Animation<double> _iconTurn;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: widget.isExpanded ? 1.0 : 0.0,
    );
    _heightFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _iconTurn = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_CollapsibleSection old) {
    super.didUpdateWidget(old);
    if (widget.isExpanded != old.isExpanded) {
      widget.isExpanded ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      margin: EdgeInsets.only(bottom: widget.secMb),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: widget.onToggle,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.secPad,
                vertical: sh * 0.015,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.04),
                borderRadius: widget.isExpanded
                    ? BorderRadius.vertical(top: Radius.circular(widget.radius))
                    : BorderRadius.circular(widget.radius),
                border: widget.isExpanded
                    ? const Border(bottom: BorderSide(color: AppColors.border))
                    : null,
              ),
              child: Row(
                children: [
                  SizedBox(width: widget.gapSm),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: widget.fontCardTitle,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  RotationTransition(
                    turns: _iconTurn,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: sw * 0.050,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedBuilder(
              animation: _heightFactor,
              builder: (_, child) => Align(
                alignment: Alignment.topCenter,
                heightFactor: _heightFactor.value,
                child: child,
              ),
              child: Padding(
                padding: EdgeInsets.all(widget.secPad),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  DYNAMIC DROPDOWN MODELS
// ══════════════════════════════════════════════════════════════════════════════
class ProductCategoryData {
  final String id;
  final String name;
  const ProductCategoryData({required this.id, required this.name});
}

class ProductTypeData {
  final String value;
  final String label;
  const ProductTypeData({required this.value, required this.label});
}

class ProductTaxRateData {
  final String value;
  final String label;
  const ProductTaxRateData({required this.value, required this.label});
}

class ProductStockSaleTypeData {
  final String value;
  final String label;
  const ProductStockSaleTypeData({required this.value, required this.label});
}

class ProductSizeData {
  final String id;
  final String name;
  final String unit;
  const ProductSizeData({
    required this.id,
    required this.name,
    required this.unit,
  });
}

class ProductUomData {
  final String id;
  final String name;
  const ProductUomData({required this.id, required this.name});
}

class ProductDescriptionSuggestion {
  final String id;
  final String descr;
  final String size;
  final String categoryName;
  final String tax;

  const ProductDescriptionSuggestion({
    required this.id,
    required this.descr,
    required this.size,
    required this.categoryName,
    required this.tax,
  });
}

class ProductSubCategoryData {
  final String id;
  final String name;
  final String cat;
  const ProductSubCategoryData({required this.id, required this.name, this.cat = ''});
}

class ProductBrandData {
  final String id;
  final String name;
  const ProductBrandData({required this.id, required this.name});
}

// ══════════════════════════════════════════════════════════════════════════════
//  PRODUCT PAGE
// ══════════════════════════════════════════════════════════════════════════════
class ProductPage extends StatefulWidget {
  const ProductPage({super.key});
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  static const String _apiUrl = 'https://tradesoft.co.in/api/mobile/index.php';

  int _tab = 0;
  DateTime _listFromDate = DateTime.now().subtract(const Duration(days: 5));
  DateTime _listToDate = DateTime.now();

  bool _isDateInRange(String? dateStr, DateTime fromDate, DateTime toDate) {
    if (dateStr == null || dateStr.isEmpty || dateStr == 'null') return true;
    try {
      final cleanDateStr = dateStr.trim().split(' ')[0];
      DateTime parsed;
      if (cleanDateStr.contains('-')) {
        final parts = cleanDateStr.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          } else {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          }
        } else {
          parsed = DateTime.parse(cleanDateStr);
        }
      } else if (cleanDateStr.contains('/')) {
        final parts = cleanDateStr.split('/');
        if (parts.length == 3) {
          if (parts[2].length == 4) {
            parsed = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          } else {
            parsed = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          }
        } else {
          parsed = DateTime.parse(cleanDateStr);
        }
      } else {
        parsed = DateTime.parse(cleanDateStr);
      }
      final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
      final end = DateTime(toDate.year, toDate.month, toDate.day);
      final target = DateTime(parsed.year, parsed.month, parsed.day);
      return !target.isBefore(start) && !target.isAfter(end);
    } catch (_) {
      return true;
    }
  }
  int _openSection = 0;
  bool _isLoadingList = false;
  bool _isSaving = false;



  // ── Stock Sale Type ────────────────────────────────────────────────────────
  String _stockTypeFromId(String? id) {
    final matched = _stockSaleTypeOptions.firstWhere(
      (opt) => opt.value == id,
      orElse: () => const ProductStockSaleTypeData(value: '', label: ''),
    );
    if (matched.label.isNotEmpty) return matched.label;
    const map = {'1': 'Stock Wise', '2': 'Batch/Lot Wise'};
    return map[id] ?? 'Stock Wise';
  }

  // ── Non Tax ────────────────────────────────────────────────────────────────
  // API: non_tax = 0 (No) / 1 (Yes)
  static String _nonTaxToId(String name) => name == 'Yes' ? '1' : '0';
  static String _nonTaxFromId(String? id) => id == '1' ? 'Yes' : 'No';

  // ── Form field controllers ─────────────────────────────────────────────────
  final _codeCtrl = TextEditingController();
  final _specialCodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _tamilNameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _hsnCtrl = TextEditingController();
  final _brandCtrl =
      TextEditingController(); // group1_name (not in API but kept for display)
  final _subGroupCtrl =
      TextEditingController(); // sub_group (numeric or name sent as-is)
  final _minLimitCtrl = TextEditingController();
  final _pointValueCtrl = TextEditingController();
  final _rackCtrl = TextEditingController();
  final _chasisNoCtrl = TextEditingController();
  final _engineNoCtrl = TextEditingController();

  TextEditingController? _autocompleteCtrl;

  String? _size;
  String? _type;
  String? _category = '1';
  String _taxRate = '1';
  String? _uom;
  String _stockSaleType = '1';
  String _nonTax = 'No';

  int _productNumber = 54;
  final _searchCtrl = TextEditingController();
  String _query = '';

  final List<ProductRecord> _products = [];

  List<ProductCategoryData> _categoryOptions = [];
  List<ProductTypeData> _dynamicTypeOptions = [];
  List<ProductTaxRateData> _taxRateOptions = [];
  List<ProductSizeData> _dynamicSizeOptions = [];
  List<ProductStockSaleTypeData> _stockSaleTypeOptions = [];
  List<ProductUomData> _dynamicUomOptions = [];
  List<ProductSubCategoryData> _dynamicSubCategoryOptions = [];
  String? _subCategory;
  List<ProductBrandData> _dynamicBrandOptions = [];
  String? _brandId;

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    Future.wait([
      _fetchCategoryOptions(),
      _fetchTypeOptions(),
      _fetchTaxRateOptions(),
      _fetchSizeOptions(),
      _fetchStockSaleTypeOptions(),
      _fetchUomOptions(),
      _fetchSubCategoryOptions(),
      _fetchBrandOptions(),
    ]).then((_) => _fetchProducts());
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _specialCodeCtrl.dispose();
    _nameCtrl.dispose();
    _tamilNameCtrl.dispose();
    _descCtrl.dispose();
    _hsnCtrl.dispose();
    _brandCtrl.dispose();
    _subGroupCtrl.dispose();
    _minLimitCtrl.dispose();
    _pointValueCtrl.dispose();
    _rackCtrl.dispose();
    _chasisNoCtrl.dispose();
    _engineNoCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Fetch Products (type: 77) ──────────────────────────────────────────────
  Future<void> _fetchProducts() async {
    setState(() => _isLoadingList = true);
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '77',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_54',
        'select': '*',
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     FETCH PRODUCTS API REQUEST  │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     FETCH PRODUCTS API RESPONSE │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final List<ProductRecord> fetched = [];

          for (final item in data) {
            final map = item as Map<String, dynamic>;
            final id = int.tryParse(map['id']?.toString() ?? '') ?? 0;

            // 1. Dynamic Category Mapper
            String catFmt = 'Two Wheeler';
            final catVal = map['cat']?.toString();
            final matchedCat = _categoryOptions.firstWhere(
              (opt) => opt.id == catVal,
              orElse: () => const ProductCategoryData(id: '', name: ''),
            );
            if (matchedCat.name.isNotEmpty) {
              catFmt = matchedCat.name;
            } else {
              if (catVal != null && catVal.trim().isNotEmpty && catVal != '0') {
                catFmt = catVal;
              }
            }

            // 2. Dynamic Tax Rate Mapper
            String taxRateFmt = '0%';
            final taxVal = map['tax']?.toString();
            final matchedTax = _taxRateOptions.firstWhere(
              (opt) => opt.value == taxVal,
              orElse: () => const ProductTaxRateData(value: '', label: ''),
            );
            if (matchedTax.label.isNotEmpty) {
              taxRateFmt = matchedTax.label;
            } else {
              taxRateFmt = '${taxVal ?? '0'}%';
            }

            // 3. Dynamic Type Mapper
            String typeFmt = '';
            final typeVal = map['type']?.toString();
            final matchedType = _dynamicTypeOptions.firstWhere(
              (opt) => opt.value == typeVal,
              orElse: () => const ProductTypeData(value: '', label: ''),
            );
            if (matchedType.label.isNotEmpty) {
              typeFmt = matchedType.label;
            } else {
              if (typeVal != null && typeVal.trim().isNotEmpty && typeVal != '0') {
                typeFmt = typeVal;
              }
            }

            // Dynamic Size Mapper
            String sizeFmt = '';
            final sizeVal = map['size']?.toString();
            final matchedSize = _dynamicSizeOptions.firstWhere(
              (opt) => opt.id == sizeVal,
              orElse: () => const ProductSizeData(id: '', name: '', unit: ''),
            );
            if (matchedSize.name.isNotEmpty) {
              sizeFmt = matchedSize.name;
            } else {
              if (sizeVal != null && sizeVal.trim().isNotEmpty && sizeVal != '0') {
                sizeFmt = sizeVal;
              }
            }

            // Dynamic UOM Mapper
            String uomFmt = '';
            final uomVal = map['uom']?.toString();
            final matchedUom = _dynamicUomOptions.firstWhere(
              (opt) => opt.id == uomVal,
              orElse: () => const ProductUomData(id: '', name: ''),
            );
            if (matchedUom.name.isNotEmpty) {
              uomFmt = matchedUom.name;
            } else {
              if (uomVal != null && uomVal.trim().isNotEmpty && uomVal != '0') {
                uomFmt = uomVal;
              }
            }

            // Dynamic Sub Category Mapper
            String subCatFmt = '';
            final subCatVal = map['sub_group']?.toString();
            final matchedSubCat = _dynamicSubCategoryOptions.firstWhere(
              (opt) => opt.id == subCatVal,
              orElse: () => const ProductSubCategoryData(id: '', name: ''),
            );
            if (matchedSubCat.name.isNotEmpty) {
              subCatFmt = matchedSubCat.name;
            } else {
              subCatFmt = subCatVal ?? '';
            }

            final dateRaw = map['dtime']?.toString() ?? map['date']?.toString() ?? map['entry_date']?.toString();
            String dateFmt = '';
            if (dateRaw != null && dateRaw.isNotEmpty) {
              try {
                final cleanDateRaw = dateRaw.trim().split(' ')[0];
                final parts = cleanDateRaw.split('-');
                dateFmt = parts.length == 3
                    ? '${parts[2]}-${parts[1]}-${parts[0]}'
                    : cleanDateRaw;
              } catch (_) {
                dateFmt = dateRaw;
              }
            }

            fetched.add(
              ProductRecord(
                id: id,
                code: map['code']?.toString() ?? '',
                name: (map['name'] ?? map['pname'])?.toString() ?? '',
                category: catFmt,
                uom: uomFmt,
                taxRate: taxRateFmt,
                hsnCode: map['hsn']?.toString() ?? '',
                brandCompany: map['group1_name']?.toString() ?? '',
                specialCode: map['code1']?.toString() ?? '',
                type: typeFmt,
                size: sizeFmt,
                tamilName: map['tname']?.toString() ?? '',
                description: map['descr']?.toString() ?? '',
                subCategory: subCatFmt,
                stockSaleType: _stockTypeFromId(map['stock_type']?.toString()),
                rack: map['rack']?.toString() ?? '',
                minLimit: map['min_limit']?.toString() ?? '',
                pointValue: map['pv']?.toString() ?? '',
                nonTax: _nonTaxFromId(map['non_tax']?.toString()),
                chasisNo: map['chasis_no']?.toString() ?? '',
                engineNo: map['engine_no']?.toString() ?? '',
                date: dateFmt,
              ),
            );
          }

          setState(() {
            _products.clear();
            _products.addAll(fetched);
            if (_products.isNotEmpty) {
              _productNumber =
                  _products.map((p) => p.id).reduce((a, b) => a > b ? a : b) +
                  1;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH PRODUCTS ERROR: $e');
    } finally {
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  Future<void> _fetchCategoryOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '77',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_26',
        'select': 'id,name',
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT CATS API REQUEST  │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT CATS API RESPONSE │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final fetched = data
              .map((item) {
                return ProductCategoryData(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                );
              })
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _categoryOptions = fetched;
            if (_categoryOptions.isNotEmpty &&
                !_categoryOptions.any((opt) => opt.id == _category)) {
              _category = _categoryOptions.first.id;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH PRODUCT CATEGORIES ERROR: $e');
    }
  }

  Future<void> _fetchTypeOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '71',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'list_id': '25',
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT TYPES API REQUEST │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT TYPES API RESPONSE│');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> dropdownList =
              resJson['dropdown'] as List<dynamic>;
          final fetched = dropdownList
              .map((item) {
                return ProductTypeData(
                  value: item['value']?.toString() ?? '',
                  label: item['label']?.toString() ?? '',
                );
              })
              .where((opt) => opt.value.isNotEmpty && opt.label.isNotEmpty)
              .toList();

          setState(() {
            _dynamicTypeOptions = fetched;
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH PRODUCT TYPES ERROR: $e');
    }
  }

  Future<void> _fetchTaxRateOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '71',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'list_id': '36',
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH TAX RATES API REQUEST     │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH TAX RATES API RESPONSE    │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> dropdownList =
              resJson['dropdown'] as List<dynamic>;
          final fetched = dropdownList
              .map((item) {
                return ProductTaxRateData(
                  value: item['value']?.toString() ?? '',
                  label: item['label']?.toString() ?? '',
                );
              })
              .where((opt) => opt.value.isNotEmpty && opt.label.isNotEmpty)
              .toList();

          setState(() {
            _taxRateOptions = fetched;
            if (_taxRateOptions.isNotEmpty &&
                !_taxRateOptions.any((opt) => opt.value == _taxRate)) {
              _taxRate = _taxRateOptions.first.value;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH TAX RATES ERROR: $e');
    }
  }

  Future<void> _fetchSizeOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '80',
        'cid':
            '1', // The user specifically requested cid: 1 to fetch the full master list of sizes
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT SIZES API REQUEST │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│ FETCH PRODUCT SIZES API RESPONSE│');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final fetched = data
              .map((item) {
                return ProductSizeData(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                  unit: item['unit']?.toString() ?? '',
                );
              })
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _dynamicSizeOptions = fetched;
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH PRODUCT SIZES ERROR: $e');
    }
  }

  Future<void> _fetchStockSaleTypeOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '123';
      final lt = session['lt']?.toString() ?? '123';
      final ln = session['ln']?.toString() ?? '123';

      final body = {
        'type': '71',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'list_id': '23',
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> dropdownList =
              resJson['dropdown'] as List<dynamic>;
          final fetched = dropdownList
              .map((item) {
                return ProductStockSaleTypeData(
                  value: item['value']?.toString() ?? '',
                  label: item['label']?.toString() ?? '',
                );
              })
              .where((opt) => opt.value.isNotEmpty && opt.label.isNotEmpty)
              .toList();

          setState(() {
            _stockSaleTypeOptions = fetched;
            if (_stockSaleTypeOptions.isNotEmpty &&
                !_stockSaleTypeOptions.any(
                  (opt) => opt.value == _stockSaleType,
                )) {
              _stockSaleType = _stockSaleTypeOptions.first.value;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH STOCK SALE TYPE OPTIONS ERROR: $e');
    }
  }

  Future<void> _fetchUomOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '95',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] as List<dynamic>;
          final fetched = data
              .map((item) {
                return ProductUomData(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                );
              })
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _dynamicUomOptions = fetched;
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH UOM ERROR: $e');
    }
  }

  Future<List<ProductDescriptionSuggestion>> _fetchDescSuggestions(
    String query,
  ) async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';
      final uid = session['uid']?.toString() ?? '2';

      final body = {
        'type': '96',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'uid': uid,
        'search': query,
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] ?? [];
          return data.map((item) {
            return ProductDescriptionSuggestion(
              id: item['id']?.toString() ?? '',
              descr: item['descr']?.toString() ?? '',
              size: item['size']?.toString() ?? '',
              categoryName: item['category_name']?.toString() ?? '',
              tax: item['tax']?.toString() ?? '',
            );
          }).toList();
        }
      }
    } catch (e) {
      debugPrint('FETCH DESC SUGGESTIONS ERROR: $e');
    }
    return [];
  }

  Future<void> _fetchSubCategoryOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '98',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] ?? [];
          final fetched = data
              .map((item) {
                return ProductSubCategoryData(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                  cat: item['cat']?.toString() ?? '',
                );
              })
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _dynamicSubCategoryOptions = fetched;
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH SUB CATEGORY ERROR: $e');
    }
  }

  Future<void> _fetchBrandOptions() async {
    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';

      final body = {
        'type': '97',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
      };

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          final List<dynamic> data = resJson['data'] ?? [];
          final fetched = data
              .map((item) {
                return ProductBrandData(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                );
              })
              .where((opt) => opt.id.isNotEmpty && opt.name.isNotEmpty)
              .toList();

          setState(() {
            _dynamicBrandOptions = fetched;
          });
        }
      }
    } catch (e) {
      debugPrint('FETCH BRAND ERROR: $e');
    }
  }

  // ── Save Product (type: 76) ────────────────────────────────────────────────
  Future<void> _saveProduct() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a product name')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final session = await SessionManager.getAll();
      final cid = session['cid']?.toString() ?? '';
      final deviceId = session['device_id']?.toString() ?? '12345';
      final lt = session['lt']?.toString() ?? '10.1650';
      final ln = session['ln']?.toString() ?? '77.7600';
      final uid = session['uid']?.toString() ?? '';

      final body = {
        'type': '76',
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'form': 'sm_main_form_54',
        'uid': uid,

        // ── Key Information ──────────────────────────────────────────
        'name': _nameCtrl.text.trim(),
        'cat': _category ?? '',
        'tax': _taxRate,
        'uom': _uom ?? '',
        'hsn': _hsnCtrl.text.trim(),

        // ── Product Details ──────────────────────────────────────────
        'code': _codeCtrl.text.trim(),
        'code1': _specialCodeCtrl.text.trim(),
        'size': _size ?? '',
        'tname': _tamilNameCtrl.text.trim(),
        'descr': _descCtrl.text.trim(),
        // ── Brand & Inventory ────────────────────────────────────────
        'group1': _dynamicBrandOptions.any((e) => e.id == _brandId) ? _brandId! : '',
        'group1_name': _dynamicBrandOptions.any((e) => e.id == _brandId) 
              ? _dynamicBrandOptions.firstWhere((e) => e.id == _brandId).name 
              : _brandId ?? '',
        'sub_group': _subCategory ?? '',
        'stock_type': _stockSaleType,
        'rack': _rackCtrl.text.trim(),
        'min_limit': _minLimitCtrl.text.trim(),
        'pv': _pointValueCtrl.text.trim(),
        'non_tax': _nonTaxToId(_nonTax),
        // ── Vehicle Info ─────────────────────────────────────────────
        'chasis_no': _chasisNoCtrl.text.trim(),
        'engine_no': _engineNoCtrl.text.trim(),
      };

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     INSERT PRODUCT API REQUEST  │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ URL  : $_apiUrl');
      debugPrint('│ Body : $body');
      debugPrint('└─────────────────────────────────┘');

      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('┌─────────────────────────────────â”');
      debugPrint('│     INSERT PRODUCT API RESPONSE │');
      debugPrint('├─────────────────────────────────┤');
      debugPrint('│ Status : ${response.statusCode}');
      debugPrint('│ Body   : ${response.body}');
      debugPrint('└─────────────────────────────────┘');

      if (!mounted) return;

      if (response.statusCode == 200) {
        final Map<String, dynamic> resJson = jsonDecode(response.body);
        if (resJson['error'] == false) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resJson['message'] ?? 'Product inserted successfully',
              ),
              backgroundColor: AppColors.green,
            ),
          );
          _clearFields();
          await _fetchProducts();
          setState(() => _tab = 0);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resJson['message'] ?? 'Failed to insert product'),
              backgroundColor: AppColors.red,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server Error: ${response.statusCode}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('SAVE PRODUCT ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _clearFields() {
    _codeCtrl.clear();
    _specialCodeCtrl.clear();
    _nameCtrl.clear();
    _tamilNameCtrl.clear();
    _descCtrl.clear();
    _hsnCtrl.clear();
    _brandCtrl.clear();
    _subCategory = null;
    _minLimitCtrl.clear();
    _pointValueCtrl.clear();
    _rackCtrl.clear();
    _chasisNoCtrl.clear();
    _engineNoCtrl.clear();
    setState(() {
      _size = null;
      _type = null;
      _category = _categoryOptions.isNotEmpty ? _categoryOptions.first.id : '1';
      _taxRate = _taxRateOptions.isNotEmpty ? _taxRateOptions.first.value : '1';
      _uom = null;
      _stockSaleType = _stockSaleTypeOptions.isNotEmpty
          ? _stockSaleTypeOptions.first.value
          : '1';
      _nonTax = 'No';
    });
  }

  void _updateDescription() {
    String name = _nameCtrl.text;
    String sizeStr = '';
    if (_size != null) {
      final matchedSize = _dynamicSizeOptions.firstWhere(
        (s) => s.id == _size,
        orElse: () => const ProductSizeData(id: '', name: '', unit: ''),
      );
      if (matchedSize.name.isNotEmpty) {
        sizeStr = matchedSize.name;
      } else {
        sizeStr = _size ?? '';
      }
    }
    
    String newDesc = name;
    if (sizeStr.isNotEmpty) {
      newDesc = name.isNotEmpty ? '$name - $sizeStr' : sizeStr;
    }
    _descCtrl.text = newDesc;
    if (_autocompleteCtrl != null && _autocompleteCtrl!.text != newDesc) {
      _autocompleteCtrl!.text = newDesc;
    }
  }

  void _toggleSection(int index) =>
      setState(() => _openSection = (_openSection == index) ? -1 : index);

  List<ProductRecord> get _filtered {
    final dateFiltered = _products.where((p) => _isDateInRange(p.date, _listFromDate, _listToDate)).toList();
    if (_query.trim().isEmpty) return dateFiltered;
    final q = _query.toLowerCase();
    return dateFiltered
        .where(
          (p) =>
              p.name.toLowerCase().contains(q) ||
              p.code.toLowerCase().contains(q) ||
              p.brandCompany.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q),
        )
        .toList();
  }

  void _openDetail(ProductRecord rec) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProductDetailSheet(record: rec),
  );

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final fontField = sw * 0.033;
    final fontFieldHint = sw * 0.033;
    final fontTabLbl = sw * 0.030;
    final fontTabIcon = sw * 0.038;
    final fontCardTitle = sw * 0.033;
    final fontDDArrow = sw * 0.040;
    final fontCompact = sw * 0.030;
    final fontCompactH = sw * 0.030;
    final fontPoLbl = sw * 0.031;
    final fontPoVal = sw * 0.033;
    final fontPoIcon = sw * 0.035;

    final padH = sw * 0.035;
    final gap = sw * 0.025;
    final gapSm = sw * 0.015;
    final gapRow = sh * 0.012;
    final radius = sw * 0.020;
    final radiusSm = sw * 0.012;
    final fieldPadH = sw * 0.030;
    final fieldPadV = sh * 0.013;
    final secPad = sw * 0.035;
    final secMb = sh * 0.012;

    InputDecoration dec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(
          color: AppColors.primaryLight,
          width: sw * 0.004,
        ),
      ),
    );

    InputDecoration decKey(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusSm),
        borderSide: BorderSide(color: AppColors.primary, width: sw * 0.005),
      ),
    );

    Widget tf(
      TextEditingController c,
      String hint, {
      TextInputType kb = TextInputType.text,
      int lines = 1,
      bool isKey = false,
      ValueChanged<String>? onChanged,
    }) => TextField(
      controller: c,
      keyboardType: kb,
      maxLines: lines,
      onChanged: onChanged,
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: isKey ? decKey(hint) : dec(hint),
    );

    Widget ddOpt(
      String? val,
      List<String> opts,
      String hint,
      ValueChanged<String?> fn, {
      bool isKey = false,
    }) => DropdownButtonFormField<String>(
      initialValue: val,
      onChanged: fn,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: fontDDArrow,
        color: AppColors.textMid,
      ),
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: isKey ? decKey(hint) : dec(hint),
      hint: Text(
        hint,
        style: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
      ),
      items: opts
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Text(
                e,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                softWrap: false,
              ),
            ),
          )
          .toList(),
    );

    Widget ddReq(
      String val,
      List<String> opts,
      ValueChanged<String?> fn, {
      bool isKey = false,
    }) => DropdownButtonFormField<String>(
      initialValue: val,
      onChanged: fn,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: fontDDArrow,
        color: AppColors.textMid,
      ),
      style: TextStyle(fontSize: fontField, color: AppColors.textDark),
      decoration: isKey ? decKey('') : dec(''),
      items: opts
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Text(
                e,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                softWrap: false,
              ),
            ),
          )
          .toList(),
    );

    Widget ddCategory(
      String? val,
      List<ProductCategoryData> opts,
      ValueChanged<String?> fn,
    ) {
      final List<ProductCategoryData> effectiveOpts = opts.isNotEmpty
          ? opts
          : const [
              ProductCategoryData(id: '1', name: 'Two Wheeler'),
              ProductCategoryData(id: '2', name: 'Three Wheeler'),
              ProductCategoryData(id: '3', name: 'Spare Parts'),
              ProductCategoryData(id: '4', name: 'Accessories'),
              ProductCategoryData(id: '5', name: 'Lubricants'),
              ProductCategoryData(id: '6', name: 'Tyres'),
              ProductCategoryData(id: '7', name: 'Batteries'),
            ];

      final String? selectedValue = effectiveOpts.any((opt) => opt.id == val)
          ? val
          : (effectiveOpts.isNotEmpty ? effectiveOpts.first.id : null);

      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        onChanged: fn,
        isExpanded: true,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: fontDDArrow,
          color: AppColors.textMid,
        ),
        style: TextStyle(fontSize: fontField, color: AppColors.textDark),
        decoration: decKey('Select Category'),
        items: effectiveOpts
            .map(
              (e) => DropdownMenuItem(
                value: e.id,
                child: Text(
                  e.name,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            )
            .toList(),
      );
    }

    Widget ddTaxRate(
      String val,
      List<ProductTaxRateData> opts,
      ValueChanged<String?> fn,
    ) {
      final List<ProductTaxRateData> effectiveOpts = opts.isNotEmpty
          ? opts
          : const [
              ProductTaxRateData(value: '1', label: '0%'),
              ProductTaxRateData(value: '5', label: '5%'),
              ProductTaxRateData(value: '12', label: '12%'),
              ProductTaxRateData(value: '18', label: '18%'),
              ProductTaxRateData(value: '28', label: '28%'),
              ProductTaxRateData(value: '4', label: '3%'),
            ];

      final String? selectedValue = effectiveOpts.any((opt) => opt.value == val)
          ? val
          : (effectiveOpts.isNotEmpty ? effectiveOpts.first.value : null);

      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        onChanged: fn,
        isExpanded: true,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: fontDDArrow,
          color: AppColors.textMid,
        ),
        style: TextStyle(fontSize: fontField, color: AppColors.textDark),
        decoration: decKey(''),
        items: effectiveOpts
            .map(
              (e) => DropdownMenuItem(
                value: e.value,
                child: Text(
                  e.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            )
            .toList(),
      );
    }

    Widget ddType(
      String? val,
      List<ProductTypeData> opts,
      ValueChanged<String?> fn,
    ) {
      final List<ProductTypeData> effectiveOpts = opts.isNotEmpty
          ? opts
          : const [
              ProductTypeData(value: '1', label: 'GOODS'),
              ProductTypeData(value: '2', label: 'SERVICE'),
              ProductTypeData(value: '3', label: 'OTHERS'),
            ];

      final String? selectedValue = effectiveOpts.any((opt) => opt.value == val)
          ? val
          : null;

      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        onChanged: fn,
        isExpanded: true,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: fontDDArrow,
          color: AppColors.textMid,
        ),
        style: TextStyle(fontSize: fontField, color: AppColors.textDark),
        decoration: dec('Select Type'),
        hint: Text(
          'Select Type',
          style: TextStyle(color: AppColors.textLight, fontSize: fontFieldHint),
        ),
        items: effectiveOpts
            .map(
              (e) => DropdownMenuItem(
                value: e.value,
                child: Text(
                  e.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            )
            .toList(),
      );
    }

    Widget ddSize(
      String? val,
      List<ProductSizeData> opts,
      ValueChanged<String?> fn,
    ) {
      final initialText = val != null
          ? opts
                .firstWhere(
                  (e) => e.id == val,
                  orElse: () => const ProductSizeData(id: '', name: '', unit: ''),
                )
                .name
          : '';

      return Autocomplete<ProductSizeData>(
        initialValue: TextEditingValue(text: initialText),
        displayStringForOption: (ProductSizeData option) => option.unit.isNotEmpty ? '${option.name} (${option.unit})' : option.name,
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) {
            return const Iterable<ProductSizeData>.empty();
          }
          return opts.where((ProductSizeData option) {
            return option.name.toLowerCase().contains(
                  textEditingValue.text.toLowerCase(),
                );
          });
        },
        onSelected: (ProductSizeData selection) {
          fn(selection.id);
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            decoration: dec('Search Size'),
            onChanged: (text) {
              final val = text.trim();
              if (val.isEmpty) {
                fn(null);
              } else {
                final exactMatch = opts.where((e) => e.name.toLowerCase() == val.toLowerCase()).toList();
                if (exactMatch.isNotEmpty) {
                  fn(exactMatch.first.id);
                } else {
                  fn(val);
                }
              }
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          if (options.isEmpty) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(top: sh * 0.008),
              child: Material(
                elevation: 6.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radiusSm),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                color: Colors.white,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: sh * 0.25,
                    maxWidth: sw * 0.85,
                  ),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final ProductSizeData option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12.0,
                            horizontal: 16.0,
                          ),
                          child: Text(
                            option.unit.isNotEmpty ? '${option.name} (${option.unit})' : option.name,
                            style: TextStyle(
                              fontSize: fontField,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    Widget ddUom(
      String? val,
      List<ProductUomData> opts,
      ValueChanged<String?> fn,
    ) {
      final initialText = val != null
          ? opts
                .firstWhere(
                  (e) => e.id == val,
                  orElse: () => const ProductUomData(id: '', name: ''),
                )
                .name
          : '';

      return Autocomplete<ProductUomData>(
        initialValue: TextEditingValue(text: initialText),
        displayStringForOption: (ProductUomData option) => option.name,
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) {
            return const Iterable<ProductUomData>.empty();
          }
          return opts.where((ProductUomData option) {
            return option.name.toLowerCase().contains(
                  textEditingValue.text.toLowerCase(),
                );
          });
        },
        onSelected: (ProductUomData selection) {
          fn(selection.id);
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            decoration: decKey('Search UOM'),
            onChanged: (text) {
              final val = text.trim();
              if (val.isEmpty) {
                fn(null);
              } else {
                final exactMatch = opts.where((e) => e.name.toLowerCase() == val.toLowerCase()).toList();
                if (exactMatch.isNotEmpty) {
                  fn(exactMatch.first.id);
                } else {
                  fn(val);
                }
              }
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          if (options.isEmpty) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(top: sh * 0.008),
              child: Material(
                elevation: 6.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radiusSm),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                color: Colors.white,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: sh * 0.25,
                    maxWidth: sw * 0.85,
                  ),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final ProductUomData option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12.0,
                            horizontal: 16.0,
                          ),
                          child: Text(
                            option.name,
                            style: TextStyle(
                              fontSize: fontField,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    Widget ddSubCategory(
      String? val,
      List<ProductSubCategoryData> opts,
      ValueChanged<String?> fn,
    ) {
      final initialText = val != null
          ? opts
                .firstWhere(
                  (e) => e.id == val,
                  orElse: () => const ProductSubCategoryData(id: '', name: ''),
                )
                .name
          : '';

      return Autocomplete<ProductSubCategoryData>(
        initialValue: TextEditingValue(text: initialText),
        displayStringForOption: (ProductSubCategoryData option) => option.name,
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) {
            return const Iterable<ProductSubCategoryData>.empty();
          }
          return opts.where((ProductSubCategoryData option) {
            return option.name.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (ProductSubCategoryData selection) {
          fn(selection.id);
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            decoration: dec('Search Sub Category'),
            onChanged: (text) {
              final val = text.trim();
              if (val.isEmpty) {
                fn(null);
              } else {
                final exactMatch = opts.where((e) => e.name.toLowerCase() == val.toLowerCase()).toList();
                if (exactMatch.isNotEmpty) {
                  fn(exactMatch.first.id);
                } else {
                  fn(val);
                }
              }
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          if (options.isEmpty) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(top: sh * 0.008),
              child: Material(
                elevation: 6.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radiusSm),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                color: Colors.white,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: sh * 0.25,
                    maxWidth: sw - (padH * 2), // Full width minus padding
                  ),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.border,
                                width: 0.5,
                              ),
                            ),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: fieldPadH,
                            vertical: fieldPadV,
                          ),
                          child: Text(
                            option.name,
                            style: TextStyle(
                              fontSize: fontField,
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    Widget ddBrand(
      String? val,
      List<ProductBrandData> opts,
      ValueChanged<String?> fn,
    ) {
      final initialText = val != null
          ? opts
                .firstWhere(
                  (e) => e.id == val,
                  orElse: () => const ProductBrandData(id: '', name: ''),
                )
                .name
          : '';

      return Autocomplete<ProductBrandData>(
        initialValue: TextEditingValue(text: initialText),
        displayStringForOption: (ProductBrandData option) => option.name,
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text.isEmpty) {
            return const Iterable<ProductBrandData>.empty();
          }
          return opts.where((ProductBrandData option) {
            return option.name.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (ProductBrandData selection) {
          fn(selection.id);
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            decoration: dec('Search Brand/Company'),
            onChanged: (text) {
              final val = text.trim();
              if (val.isEmpty) {
                fn(null);
              } else {
                final exactMatch = opts.where((e) => e.name.toLowerCase() == val.toLowerCase()).toList();
                if (exactMatch.isNotEmpty) {
                  fn(exactMatch.first.id);
                } else {
                  fn(val);
                }
              }
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          if (options.isEmpty) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(top: sh * 0.008),
              child: Material(
                elevation: 6.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radiusSm),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                color: Colors.white,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: sh * 0.25,
                    maxWidth: sw - (padH * 2), // Full width minus padding
                  ),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.border,
                                width: 0.5,
                              ),
                            ),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: fieldPadH,
                            vertical: fieldPadV,
                          ),
                          child: Text(
                            option.name,
                            style: TextStyle(
                              fontSize: fontField,
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    Widget lbl(String t) => Padding(
      padding: EdgeInsets.only(bottom: sh * 0.006),
      child: Text(
        t,
        style: TextStyle(
          fontSize: sw * 0.028,
          fontWeight: FontWeight.w500,
          color: AppColors.textMid,
        ),
      ),
    );

    Widget lblKey(String t) => Padding(
      padding: EdgeInsets.only(bottom: sh * 0.006),
      child: Text(
        t,
        style: TextStyle(
          fontSize: sw * 0.029,
          fontWeight: FontWeight.w600,
          color: AppColors.textMid,
        ),
      ),
    );

    Widget row2(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        SizedBox(width: gap),
        Expanded(child: b),
      ],
    );

    Widget fg() => SizedBox(height: gapRow);

    Widget section({
      required String title,
      required Widget child,
      required int index,
    }) => _CollapsibleSection(
      title: title,
      isExpanded: _openSection == index,
      onToggle: () => _toggleSection(index),
      radius: radius,
      secPad: secPad,
      secMb: secMb,
      fontCardTitle: fontCardTitle,
      gapSm: gapSm,
      child: child,
    );

    // ── Toggle Tab Bar ───────────────────────────────────────────────────────
    Widget toggleTabBar() => Padding(
      padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, sh * 0.006),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 0 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(radius),
                    bottomLeft: Radius.circular(radius),
                  ),
                  border: Border.all(
                    color: _tab == 0
                        ? AppColors.primaryLight
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.list_alt_rounded,
                      size: fontTabIcon,
                      color: _tab == 0 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      'VIEW LIST',
                      style: TextStyle(
                        fontSize: fontTabLbl,
                        fontWeight: FontWeight.w700,
                        color: _tab == 0 ? Colors.white : AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _tab = 1;
                _openSection = 0;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: sh * 0.013),
                decoration: BoxDecoration(
                  color: _tab == 1 ? AppColors.primaryLight : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(radius),
                    bottomRight: Radius.circular(radius),
                  ),
                  border: Border.all(
                    color: _tab == 1
                        ? AppColors.primaryLight
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: fontTabIcon,
                      color: _tab == 1 ? Colors.white : AppColors.textMid,
                    ),
                    SizedBox(width: gapSm),
                    Text(
                      'ADD NEW',
                      style: TextStyle(
                        fontSize: fontTabLbl,
                        fontWeight: FontWeight.w700,
                        color: _tab == 1 ? Colors.white : AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // ── Product Number Badge ─────────────────────────────────────────────────
    Widget productBadge() => Padding(
      padding: EdgeInsets.only(bottom: sh * 0.010),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: sw * 0.030,
          vertical: sh * 0.008,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: fontPoIcon,
              color: AppColors.primaryLight,
            ),
            SizedBox(width: gapSm),
            Text(
              'Product No: ',
              style: TextStyle(
                fontSize: fontPoLbl,
                color: AppColors.textMid,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              'PRODUCT-$_productNumber',
              style: TextStyle(
                fontSize: fontPoVal,
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );

    // ── ADD NEW Body ─────────────────────────────────────────────────────────
    Widget addNewBody() => SingleChildScrollView(
      key: const ValueKey('addNew'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, padH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            productBadge(),

            // KEY INFORMATION
            section(
              index: 0,
              title: 'Key Information',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  lblKey('Product Name *'),
                  tf(_nameCtrl, 'Product Name', isKey: true, onChanged: (val) {
                    _updateDescription();
                  }),
                  fg(),
                  lblKey('Category'),
                  ddCategory(
                    _category,
                    _categoryOptions,
                    (v) => setState(() => _category = v),
                  ),
                  fg(),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lblKey('Tax Rate'),
                        ddTaxRate(
                          _taxRate,
                          _taxRateOptions,
                          (v) => setState(() => _taxRate = v!),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lblKey('Size'),
                        ddSize(
                          _size,
                          _dynamicSizeOptions,
                          (v) {
                            setState(() {
                              _size = v;
                              _updateDescription();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  fg(),
                  lblKey('Description'),
                  Autocomplete<ProductDescriptionSuggestion>(
                    initialValue: TextEditingValue(text: _descCtrl.text),
                    optionsBuilder: (TextEditingValue textEditingValue) async {
                      if (textEditingValue.text.trim().isEmpty) {
                        return const Iterable<
                          ProductDescriptionSuggestion
                        >.empty();
                      }
                      return await _fetchDescSuggestions(textEditingValue.text);
                    },
                    displayStringForOption:
                        (ProductDescriptionSuggestion option) => option.descr,
                    onSelected: (ProductDescriptionSuggestion selection) {
                      _descCtrl.text = selection.descr;
                      setState(() {
                        // Auto-fill matched size
                        final matchedSize = _dynamicSizeOptions.firstWhere(
                          (s) =>
                              s.name.toLowerCase() ==
                                  selection.size.toLowerCase() ||
                              s.id == selection.size,
                          orElse: () =>
                              const ProductSizeData(id: '', name: '', unit: ''),
                        );
                        if (matchedSize.id.isNotEmpty) _size = matchedSize.id;

                        // Auto-fill matched tax
                        final matchedTax = _taxRateOptions.firstWhere(
                          (t) =>
                              t.value == selection.tax ||
                              t.label.replaceAll('%', '') == selection.tax,
                          orElse: () =>
                              const ProductTaxRateData(value: '', label: ''),
                        );
                        if (matchedTax.value.isNotEmpty) {
                          _taxRate = matchedTax.value;
                        }
                      });
                    },
                    fieldViewBuilder:
                        (context, controller, focusNode, onEditingComplete) {
                          _autocompleteCtrl = controller;
                          controller.addListener(() {
                            if (_descCtrl.text != controller.text) {
                              _descCtrl.text = controller.text;
                            }
                          });
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            maxLines: 3,
                            style: TextStyle(
                              fontSize: fontField,
                              color: AppColors.textDark,
                            ),
                            decoration: decKey('Description'),
                          );
                        },
                    optionsViewBuilder: (context, onSelected, options) {
                      if (options.isEmpty) return const SizedBox.shrink();
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: sh * 0.008),
                          child: Material(
                            elevation: 6.0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(radiusSm),
                              side: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                            ),
                            color: Colors.white,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: sh * 0.25,
                                maxWidth: sw - (padH * 2),
                              ),
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (context, index) {
                                  final option = options.elementAt(index);
                                  return InkWell(
                                    onTap: () => onSelected(option),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: AppColors.border,
                                            width: 0.5,
                                          ),
                                        ),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: fieldPadH,
                                        vertical: fieldPadV,
                                      ),
                                      child: Text(
                                        option.descr,
                                        style: TextStyle(
                                          fontSize: fontField,
                                          color: AppColors.textDark,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // PRODUCT DETAILS
            section(
              index: 1,
              title: 'Product Details',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [lbl('Code'), tf(_codeCtrl, 'Code')],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('UOM'),
                        ddUom(
                          _uom,
                          _dynamicUomOptions,
                          (v) => setState(() => _uom = v),
                        ),
                      ],
                    ),
                  ),
                  fg(),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Type'),
                        ddType(
                          _type,
                          _dynamicTypeOptions,
                          (v) => setState(() => _type = v),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                      ],
                    ),
                  ),
                  fg(),
                  lbl('Tamil Name'),
                  tf(_tamilNameCtrl, 'Tamil Name'),
                  fg(),
                  lbl('HSN/SAC Code'),
                  tf(
                    _hsnCtrl,
                    'HSN/SAC Code',
                    kb: TextInputType.number,
                  ),
                ],
              ),
            ),

            // BRAND & INVENTORY
            section(
              index: 2,
              title: 'Brand Details',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  lbl('Brand/Company'),
                  ddBrand(
                    _brandId,
                    _dynamicBrandOptions,
                    (v) => setState(() => _brandId = v),
                  ),
                  fg(),
                  lbl('Sub Category'),
                  ddSubCategory(
                    _subCategory,
                    _dynamicSubCategoryOptions.where((e) => e.cat == _category || e.cat.isEmpty || e.cat == 'null').toList(),
                    (v) => setState(() => _subCategory = v),
                  ),
                  fg(),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Stock Sale Type'),
                        DropdownButtonFormField<String>(
                          initialValue: _stockSaleType,
                          onChanged: (v) => setState(() => _stockSaleType = v!),
                          isExpanded: true,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: fontDDArrow,
                            color: AppColors.textMid,
                          ),
                          style: TextStyle(
                            fontSize: fontField,
                            color: AppColors.textDark,
                          ),
                          decoration: dec(''),
                          items: _stockSaleTypeOptions.isNotEmpty
                              ? _stockSaleTypeOptions
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e.value,
                                        child: Text(
                                          e.label,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          softWrap: false,
                                        ),
                                      ),
                                    )
                                    .toList()
                              : const [
                                  DropdownMenuItem(
                                    value: '1',
                                    child: Text(
                                      'Stock Wise',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: '2',
                                    child: Text(
                                      'Batch/Lot Wise',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [lbl('Rack'), tf(_rackCtrl, 'Rack')],
                    ),
                  ),
                  fg(),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Minimum Limit'),
                        tf(
                          _minLimitCtrl,
                          'Min Limit',
                          kb: TextInputType.number,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Point Value'),
                        tf(
                          _pointValueCtrl,
                          'Point Value',
                          kb: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  fg(),
                  lbl('Non Tax'),
                  ddReq(_nonTax, [
                    'No',
                    'Yes',
                  ], (v) => setState(() => _nonTax = v!)),
                ],
              ),
            ),

            // VEHICLE INFO
            // section(
            //   index: 3,
            //   title: 'Vehicle Info',
            //   child: Column(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [
            //       // row2(
            //       //   Column(
            //       //     crossAxisAlignment: CrossAxisAlignment.start,
            //       //     children: [
            //       //       lbl('Chasis No'),
            //       //       tf(_chasisNoCtrl, 'Chasis No'),
            //       //     ],
            //       //   ),
            //       //   Column(
            //       //     crossAxisAlignment: CrossAxisAlignment.start,
            //       //     children: [
            //       //       lbl('Engine No'),
            //       //       tf(_engineNoCtrl, 'Engine No'),
            //       //     ],
            //       //   ),
            //       // ),
            //     ],
            //   ),
            // ),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primaryLight.withOpacity(
                    0.5,
                  ),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.save_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Save',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            SizedBox(height: sh * 0.050),
          ],
        ),
      ),
    );

    // ── VIEW LIST Body ───────────────────────────────────────────────────────
    Widget viewListBody() {
      final list = _filtered;
      return Column(
        key: const ValueKey('viewList'),
        children: [
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(padH, sh * 0.008, padH, sh * 0.008),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: sh * 0.045,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(sw * 0.022),
                      border: Border.all(color: AppColors.border),
                    ),
                      alignment: Alignment.center,
                      child: TextField(
                        textAlignVertical: TextAlignVertical.center,
                        controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      style: TextStyle(
                        fontSize: fontField,
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search name, code, brand...',
                        hintStyle: TextStyle(
                          color: AppColors.textLight,
                          fontSize: fontCompactH,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: sw * 0.042,
                          color: AppColors.textLight,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? GestureDetector(
                                onTap: () => setState(() {
                                  _searchCtrl.clear();
                                  _query = '';
                                }),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: sw * 0.038,
                                  color: AppColors.textLight,
                                ),
                              )
                            : null,
                        border: InputBorder.none,
                        isDense: true,
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: gapSm),
                GestureDetector(
                  onTap: _fetchProducts,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.002, sw * 0.035, sh * 0.012),
            child: Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _listFromDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listFromDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primaryLight),
                        const SizedBox(width: 6),
                        Text(
                          "From: ${_listFromDate.day.toString().padLeft(2,'0')}/${_listFromDate.month.toString().padLeft(2,'0')}/${_listFromDate.year}",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryLight),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _listToDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                                primary: AppColors.primaryLight)),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() => _listToDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primaryLight),
                        const SizedBox(width: 6),
                        Text(
                          "To: ${_listToDate.day.toString().padLeft(2,'0')}/${_listToDate.month.toString().padLeft(2,'0')}/${_listToDate.year}",
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryLight),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.008),
            child: Row(
              children: [
                Text(
                  '${list.length} product${list.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: fontCompact,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Expanded(
            child: _isLoadingList
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryLight,
                    ),
                  )
                : list.isEmpty
                ? Center(
                    child: Text(
                      'No products found',
                      style: TextStyle(
                        fontSize: fontField,
                        color: AppColors.textLight,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      padH,
                      sh * 0.012,
                      padH,
                      sh * 0.030,
                    ),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
                    itemBuilder: (_, i) => _ProductCard(
                      record: list[i],
                      onTap: () => _openDetail(list[i]),
                    ),
                  ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            toggleTabBar(),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _tab == 0 ? viewListBody() : addNewBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PRODUCT CARD
// ══════════════════════════════════════════════════════════════════════════════
class _ProductCard extends StatelessWidget {
  final ProductRecord record;
  final VoidCallback onTap;

  const _ProductCard({required this.record, required this.onTap});

  Color get _catColor {
    switch (record.category) {
      case 'Spare Parts':
        return AppColors.blue;
      case 'Accessories':
        return AppColors.cyan;
      case 'Lubricants':
        return AppColors.yellow;
      case 'Tyres':
        return AppColors.red;
      case 'Batteries':
        return const Color(0xFF6F42C1);
      case 'Three Wheeler':
        return AppColors.cyan;
      default:
        return AppColors.green;
    }
  }

  IconData get _catIcon {
    switch (record.category) {
      case 'Spare Parts':
        return Icons.build_outlined;
      case 'Accessories':
        return Icons.category_outlined;
      case 'Lubricants':
        return Icons.opacity_outlined;
      case 'Tyres':
        return Icons.circle_outlined;
      case 'Batteries':
        return Icons.battery_charging_full_outlined;
      case 'Three Wheeler':
        return Icons.airport_shuttle_outlined;
      default:
        return Icons.two_wheeler_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    final fontName = sw * 0.034;
    final fontId = sw * 0.028;
    final fontCat = sw * 0.024;
    final padH = sw * 0.040;
    final padV = sh * 0.014;
    final radius = sw * 0.030;
    final radiusSm = sw * 0.012;
    final gapSm = sw * 0.012;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: sw * 0.012, color: _catColor),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: padH,
                      vertical: padV,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                record.name,
                                style: TextStyle(
                                  fontSize: fontName,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: sh * 0.005),
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: gapSm,
                                      vertical: sw * 0.007,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(
                                        0.07,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        radiusSm,
                                      ),
                                      border: Border.all(
                                        color: AppColors.primary.withOpacity(
                                          0.18,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      record.code.isNotEmpty
                                          ? record.code
                                          : '#${record.id}',
                                      style: TextStyle(
                                        fontSize: fontId,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryLight,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  if (record.brandCompany.isNotEmpty) ...[
                                    SizedBox(width: gapSm),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: gapSm,
                                        vertical: sw * 0.007,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.cyan.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(
                                          radiusSm,
                                        ),
                                      ),
                                      child: Text(
                                        record.brandCompany,
                                        style: TextStyle(
                                          fontSize: sw * 0.027,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.cyan,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: gapSm * 0.8,
                                vertical: sw * 0.005,
                              ),
                              decoration: BoxDecoration(
                                color: _catColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(radiusSm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _catIcon,
                                    size: sw * 0.028,
                                    color: _catColor,
                                  ),
                                  SizedBox(width: sw * 0.007),
                                  Text(
                                    record.category,
                                    style: TextStyle(
                                      fontSize: fontCat,
                                      fontWeight: FontWeight.w700,
                                      color: _catColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: sh * 0.006),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Details',
                                  style: TextStyle(
                                    fontSize: sw * 0.025,
                                    color: AppColors.primaryLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: sw * 0.010),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: sw * 0.038,
                                  color: AppColors.primaryLight,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  PRODUCT DETAIL SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _ProductDetailSheet extends StatelessWidget {
  final ProductRecord record;
  const _ProductDetailSheet({required this.record});

  Color get _catColor {
    switch (record.category) {
      case 'Spare Parts':
        return AppColors.blue;
      case 'Accessories':
        return AppColors.cyan;
      case 'Lubricants':
        return AppColors.yellow;
      case 'Tyres':
        return AppColors.red;
      case 'Batteries':
        return const Color(0xFF6F42C1);
      case 'Three Wheeler':
        return AppColors.cyan;
      default:
        return AppColors.green;
    }
  }

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textMid,
        letterSpacing: 0.8,
      ),
    ),
  );

  Widget _infoRow(String label, String value, {bool accent = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMid),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: value.isEmpty
                  ? AppColors.textLight
                  : (accent ? AppColors.primaryLight : AppColors.textDark),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: AppColors.border),
          rows[i],
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Header
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            record.code.isNotEmpty
                                ? record.code
                                : '#${record.id}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                record.brandCompany,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.20),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                record.taxRate,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                record.uom,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: AppColors.border),

            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                children: [
                  _sectionLabel('KEY INFORMATION'),
                  _infoBox([
                    _infoRow('Name', record.name),
                    _infoRow('Category', record.category, accent: true),
                    _infoRow('Tax Rate', record.taxRate, accent: true),
                    _infoRow('UOM', record.uom),
                    _infoRow('HSN/SAC Code', record.hsnCode, accent: true),
                  ]),
                  _sectionLabel('PRODUCT DETAILS'),
                  _infoBox([
                    _infoRow('Code', record.code, accent: true),
                    _infoRow('Special Code', record.specialCode),
                    _infoRow('Type', record.type),
                    _infoRow('Size', record.size),
                    _infoRow('Tamil Name', record.tamilName),
                    _infoRow('Description', record.description),
                  ]),
                  _sectionLabel('BRAND & INVENTORY'),
                  _infoBox([
                    _infoRow('Sub Group', record.subCategory),
                    _infoRow('Stock Sale Type', record.stockSaleType),
                    _infoRow('Rack', record.rack),
                    _infoRow('Minimum Limit', record.minLimit),
                    _infoRow('Point Value', record.pointValue),
                    _infoRow('Non Tax', record.nonTax),
                  ]),
                  _sectionLabel('VEHICLE INFO'),
                  _infoBox([
                    _infoRow('Chasis No', record.chasisNo),
                    _infoRow('Engine No', record.engineNo),
                  ]),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                2,
                16,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              // child: Row(
              //   children: [
              //     Expanded(
              //       child: OutlinedButton.icon(
              //         onPressed: () => Navigator.pop(context),
              //         icon: const Icon(Icons.download_outlined, size: 18),
              //         label: const Text('Download'),
              //         style: OutlinedButton.styleFrom(
              //           foregroundColor: AppColors.primaryLight,
              //           side: const BorderSide(
              //             color: AppColors.primaryLight,
              //             width: 1.5,
              //           ),
              //           padding: const EdgeInsets.symmetric(vertical: 13),
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(10),
              //           ),
              //           textStyle: const TextStyle(
              //             fontSize: 14,
              //             fontWeight: FontWeight.w600,
              //           ),
              //         ),
              //       ),
              //     ),
              //     const SizedBox(width: 12),
              //     Expanded(
              //       child: ElevatedButton.icon(
              //         onPressed: () => Navigator.pop(context),
              //         icon: const Icon(Icons.share_outlined, size: 18),
              //         label: const Text('Share'),
              //         style: ElevatedButton.styleFrom(
              //           backgroundColor: AppColors.primaryLight,
              //           foregroundColor: Colors.white,
              //           padding: const EdgeInsets.symmetric(vertical: 13),
              //           elevation: 0,
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(10),
              //           ),
              //           textStyle: const TextStyle(
              //             fontSize: 14,
              //             fontWeight: FontWeight.w600,
              //           ),
              //         ),
              //       ),
              //     ),
              //   ],
              // ),
            ),
          ],
        ),
      ),
    );
  }
}

