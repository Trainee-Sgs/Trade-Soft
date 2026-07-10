import 'package:flutter/material.dart';

// ── Colors ────────────────────────────────────────────────────────────────────
class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Color(0xFFF7F8FA);
  static const white        = Color(0xFFFFFFFF);
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFB0BEC5);
  static const border       = Color(0xFFECEFF1);
  static const qtyBg        = Color(0xFFEEF2FF);
  static const qtyFg        = Color(0xFF3730A3);
  static const rowAlt       = Color(0xFFF7F8FA);
  static const cyan         = Color(0xFF17A2B8);
  static const green        = Color(0xFF28A745);
  static const blue         = Color(0xFF007BFF);
  static const yellow       = Color(0xFFFFC107);
  static const red          = Color(0xFFDC3545);
}

// ── Models ────────────────────────────────────────────────────────────────────
class OrderProduct {
  final String description;
  int    qty;
  double price;
  OrderProduct({
    required this.description,
    required this.qty,
    required this.price,
  });
  double get total => qty * price;
}

enum OrderStatus    { pending, delivered, cancelled }
enum PaymentStatus  { paid, unpaid, partial }
enum DeliveryStatus { notShipped, shipped, delivered }

class SalesOrder {
  final int            customerId;
  final String         orderNo;
  final DateTime       date;
  final String         customerName;
  final String         customerPhone;
  final String         customerAddress;
  double         totalAmount;
  final OrderStatus    orderStatus;
  final PaymentStatus  paymentStatus;
  final DeliveryStatus deliveryStatus;
  final List<OrderProduct> items;
  final String         reference;
  final String         notes;

  SalesOrder({
    required this.customerId,
    required this.orderNo,
    required this.date,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.totalAmount,
    required this.orderStatus,
    required this.paymentStatus,
    required this.deliveryStatus,
    required this.items,
    this.reference = '',
    this.notes     = '',
  });

  int get itemsCount => items.length;
}

// ── Add-New Item Model ────────────────────────────────────────────────────────
class _OrderItem {
  final descCtrl  = TextEditingController();
  final priceCtrl = TextEditingController();
  final discCtrl  = TextEditingController(text: '0');
  final qtyCtrl   = TextEditingController(text: '1');
  String tax = '0';

  double get total {
    final p = double.tryParse(priceCtrl.text) ?? 0;
    final q = double.tryParse(qtyCtrl.text)   ?? 1;
    final d = double.tryParse(discCtrl.text)  ?? 0;
    final t = double.tryParse(tax)            ?? 0;
    return (p - p * d / 100) * q * (1 + t / 100);
  }

  void dispose() {
    descCtrl.dispose(); priceCtrl.dispose();
    discCtrl.dispose(); qtyCtrl.dispose();
  }
}

// ── Sample Data ───────────────────────────────────────────────────────────────
final List<SalesOrder> sampleOrders = [
  SalesOrder(
    customerId: 1,
    orderNo: 'SO-001',
    date: DateTime(2026, 4, 20),
    customerName: 'Ravi Kumar',
    customerPhone: '98421 10234',
    customerAddress: '42, Gandhi Nagar, Coimbatore',
    totalAmount: 12500,
    orderStatus: OrderStatus.pending,
    paymentStatus: PaymentStatus.partial,
    deliveryStatus: DeliveryStatus.shipped,
    reference: 'PO-045',
    notes: 'Urgent delivery needed',
    items: [
      OrderProduct(description: 'Steel Rod 10mm',    qty: 50, price: 120),
      OrderProduct(description: 'Cement Bag OPC 53', qty: 10, price: 380),
      OrderProduct(description: 'M-Sand (bags)',     qty: 20, price: 85),
      OrderProduct(description: 'Binding Wire',      qty: 5,  price: 150),
    ],
  ),
  SalesOrder(
    customerId: 2,
    orderNo: 'SO-002',
    date: DateTime(2026, 4, 19),
    customerName: 'Meena Stores',
    customerPhone: '94432 88712',
    customerAddress: '15, RS Puram, Coimbatore',
    totalAmount: 8200,
    orderStatus: OrderStatus.delivered,
    paymentStatus: PaymentStatus.paid,
    deliveryStatus: DeliveryStatus.delivered,
    reference: 'PO-046',
    notes: '',
    items: [
      OrderProduct(description: 'TMT Bar 8mm x 12m', qty: 30, price: 210),
      OrderProduct(description: 'PVC Pipe 4inch',    qty: 10, price: 320),
    ],
  ),
  SalesOrder(
    customerId: 3,
    orderNo: 'SO-003',
    date: DateTime(2026, 4, 18),
    customerName: 'Karthik & Co',
    customerPhone: '97891 23445',
    customerAddress: '88, Peelamedu, Coimbatore',
    totalAmount: 5600,
    orderStatus: OrderStatus.cancelled,
    paymentStatus: PaymentStatus.unpaid,
    deliveryStatus: DeliveryStatus.notShipped,
    reference: 'PO-040',
    notes: 'Customer cancelled due to price issue',
    items: [
      OrderProduct(description: 'River Sand (lorry)', qty: 1, price: 3200),
      OrderProduct(description: 'Jelly 20mm',         qty: 1, price: 1800),
      OrderProduct(description: 'White Cement 1kg',   qty: 6, price: 100),
    ],
  ),
  SalesOrder(
    customerId: 4,
    orderNo: 'SO-004',
    date: DateTime(2026, 4, 17),
    customerName: 'Sri Ram Traders',
    customerPhone: '99001 56712',
    customerAddress: '7, Saibaba Colony, Coimbatore',
    totalAmount: 21000,
    orderStatus: OrderStatus.delivered,
    paymentStatus: PaymentStatus.paid,
    deliveryStatus: DeliveryStatus.delivered,
    reference: 'PO-038',
    notes: '',
    items: [
      OrderProduct(description: 'AAC Block 600x200x150', qty: 200, price: 55),
      OrderProduct(description: 'Tile Adhesive 20kg',    qty: 20,  price: 280),
      OrderProduct(description: 'Waterproof Compound',   qty: 10,  price: 420),
      OrderProduct(description: 'GI Wire 18g',           qty: 15,  price: 200),
      OrderProduct(description: 'Nails 4inch (kg)',      qty: 5,   price: 100),
    ],
  ),
];

// ── Helpers ───────────────────────────────────────────────────────────────────
String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';

String fmtAmt(double amt) {
  final parts   = amt.toStringAsFixed(2).split('.');
  final intPart = parts[0];
  String result = '';
  int count = 0;
  for (int i = intPart.length - 1; i >= 0; i--) {
    if (count == 3 || (count > 3 && (count - 3) % 2 == 0)) result = ',$result';
    result = intPart[i] + result;
    count++;
  }
  return '$result.${parts[1]}';
}

// ── Badge Style Helpers ───────────────────────────────────────────────────────
({String label, Color bg, Color fg}) orderStatusStyle(OrderStatus s) => switch (s) {
  OrderStatus.pending   => (label: 'Pending',   bg: const Color(0xFFFFF8E1), fg: const Color(0xFF8D5E00)),
  OrderStatus.delivered => (label: 'Delivered', bg: const Color(0xFFE8F5E9), fg: const Color(0xFF2E7D32)),
  OrderStatus.cancelled => (label: 'Cancelled', bg: const Color(0xFFFFEBEE), fg: const Color(0xFFC62828)),
};

({String label, Color bg, Color fg}) payStatusStyle(PaymentStatus s) => switch (s) {
  PaymentStatus.paid    => (label: 'Paid',    bg: const Color(0xFFE8F5E9), fg: const Color(0xFF2E7D32)),
  PaymentStatus.unpaid  => (label: 'Unpaid',  bg: const Color(0xFFFFEBEE), fg: const Color(0xFFC62828)),
  PaymentStatus.partial => (label: 'Partial', bg: const Color(0xFFFFF8E1), fg: const Color(0xFF8D5E00)),
};

({String label, Color bg, Color fg}) deliveryStatusStyle(DeliveryStatus s) => switch (s) {
  DeliveryStatus.notShipped => (label: 'Not Shipped', bg: const Color(0xFFF5F5F5), fg: const Color(0xFF616161)),
  DeliveryStatus.shipped    => (label: 'Shipped',     bg: const Color(0xFFE3F2FD), fg: const Color(0xFF1565C0)),
  DeliveryStatus.delivered  => (label: 'Delivered',   bg: const Color(0xFFE8F5E9), fg: const Color(0xFF2E7D32)),
};

Widget _badge(String label, Color bg, Color fg) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
  child: Text(label,
      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg)),
);

// ══════════════════════════════════════════════════════════════════════════════
//  ORDER LIST PAGE
// ══════════════════════════════════════════════════════════════════════════════
class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key});
  @override State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {

  int _tab = 0;

  // ── Accordion expanded state
  // 0=Tax Settings, 1=Customer Details, 2=Order Info, 3=Additional, 4=Order Items
  final List<bool> _expanded = [true, false, false, false, false];

  final _searchCtrl = TextEditingController();
  String _query = '';

  int _soNumber = 5;
  String get _soLabel => 'SO-${_soNumber.toString().padLeft(3, '0')}';

  String   _taxType     = 'CGST/SGST';
  String   _taxMode     = 'Include Tax';
  String   _vehicleType = 'Own';
  DateTime _orderDate   = DateTime.now();
  DateTime _dueDate     = DateTime.now();
  bool _showDispatch = false;
  bool _showShipTo   = false;
  bool _showVehicle  = false;

  final _customerName    = TextEditingController();
  final _customerPhone   = TextEditingController();
  final _customerAddress = TextEditingController();
  final _reference       = TextEditingController();
  final _vehicleNo       = TextEditingController();
  final _dispatchLoc     = TextEditingController();
  final _shipToLoc       = TextEditingController();

  final List<_OrderItem> _newItems = [_OrderItem()];

  @override
  void dispose() {
    _searchCtrl.dispose();
    _customerName.dispose(); _customerPhone.dispose();
    _customerAddress.dispose(); _reference.dispose();
    _vehicleNo.dispose(); _dispatchLoc.dispose(); _shipToLoc.dispose();
    for (final i in _newItems) {
      i.dispose();
    }
    super.dispose();
  }

  List<SalesOrder> get _filtered {
    if (_query.isEmpty) return sampleOrders;
    final q = _query.toLowerCase();
    return sampleOrders.where((o) =>
    o.orderNo.toLowerCase().contains(q) ||
        o.customerName.toLowerCase().contains(q) ||
        o.customerPhone.contains(q) ||
        o.reference.toLowerCase().contains(q)).toList();
  }

  void _openDetail(SalesOrder order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderDetailSheet(
        order: order,
        onUpdate: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDate(bool isDue) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDue ? _dueDate : _orderDate,
      firstDate: DateTime(2020), lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primaryLight)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isDue ? _dueDate = picked : _orderDate = picked);
    }
  }

  double get _grandTotal => _newItems.fold(0.0, (s, i) => s + i.total);

  // ── Common UI helpers ─────────────────────────────────────────────────────
  Widget _lbl(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(t, style: const TextStyle(
        fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid)),
  );

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true, fillColor: AppColors.white,
    border:        OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.5)),
  );

  Widget _tf(TextEditingController c, String hint,
      {TextInputType kb = TextInputType.text, int lines = 1,
        VoidCallback? onChange}) =>
      TextField(
        controller: c, keyboardType: kb, maxLines: lines,
        onChanged: onChange != null ? (_) => onChange() : null,
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(hint),
      );

  Widget _dd(String val, List<String> opts, ValueChanged<String?> fn) =>
      DropdownButtonFormField<String>(
        initialValue: val, onChanged: fn,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
        style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
        decoration: _dec(''),
        items: opts.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))).toList(),
      );

  Widget _dateFld(DateTime dt, bool isDue) => GestureDetector(
    onTap: () => _pickDate(isDue),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white, borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textMid),
        const SizedBox(width: 8),
        Text(_fmt(dt), style: const TextStyle(fontSize: 13.5, color: AppColors.textDark)),
      ]),
    ),
  );

  Widget _row2(Widget a, Widget b) => Row(children: [
    Expanded(child: a), const SizedBox(width: 12), Expanded(child: b),
  ]);

  Widget _hdivider() => const Divider(height: 24, color: AppColors.border);

  // ── Accordion widget (same pattern as SalesDeliveryPage) ──────────────────
  Widget _accordion(String title, int index, Widget body) {
    final isOpen = _expanded[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded[index] = !_expanded[index]),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Text(title, style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700,
                    color: AppColors.primary, letterSpacing: 0.3)),
                const Spacer(),
                AnimatedRotation(
                  turns: isOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.keyboard_arrow_down_rounded,
                      size: 20, color: AppColors.textMid),
                ),
              ]),
            ),
          ),
          if (isOpen) const Divider(height: 1, thickness: 1, color: AppColors.border),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: body,
            ),
            crossFadeState: isOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  // ── Toggle Tab Bar ────────────────────────────────────────────────────────
  Widget _toggleTabBar() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    final r  = sw * 0.020;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.035, vertical: sh * 0.013),
      child: Row(children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tab = 0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(vertical: sh * 0.013),
              decoration: BoxDecoration(
                color: _tab == 0 ? AppColors.primaryLight : AppColors.white,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(r), bottomLeft: Radius.circular(r)),
                border: Border.all(
                    color: _tab == 0 ? AppColors.primaryLight : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_rounded, size: sw * 0.038,
                    color: _tab == 0 ? Colors.white : AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Text('ADD NEW', style: TextStyle(
                    fontSize: sw * 0.030, fontWeight: FontWeight.w700,
                    color: _tab == 0 ? Colors.white : AppColors.textMid)),
              ]),
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tab = 1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(vertical: sh * 0.013),
              decoration: BoxDecoration(
                color: _tab == 1 ? AppColors.primaryLight : AppColors.white,
                borderRadius: BorderRadius.only(
                    topRight: Radius.circular(r), bottomRight: Radius.circular(r)),
                border: Border.all(
                    color: _tab == 1 ? AppColors.primaryLight : AppColors.border),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.list_alt_rounded, size: sw * 0.038,
                    color: _tab == 1 ? Colors.white : AppColors.textMid),
                SizedBox(width: sw * 0.015),
                Text('VIEW LIST', style: TextStyle(
                    fontSize: sw * 0.030, fontWeight: FontWeight.w700,
                    color: _tab == 1 ? Colors.white : AppColors.textMid)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  // ── SO Number badge ───────────────────────────────────────────────────────
  Widget _soNumberRow() {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(
          left: sw * 0.035, right: sw * 0.035, bottom: sh * 0.013),
      child: Row(children: [
        Container(
          padding: EdgeInsets.symmetric(
              horizontal: sw * 0.030, vertical: sh * 0.008),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.06),
            borderRadius: BorderRadius.circular(sw * 0.020),
            border: Border.all(color: AppColors.primary.withOpacity(0.15)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.tag_rounded, size: sw * 0.035, color: AppColors.primaryLight),
            SizedBox(width: sw * 0.015),
            Text('Sales Order No: ', style: TextStyle(
                fontSize: sw * 0.031, color: AppColors.textMid,
                fontWeight: FontWeight.w500)),
            Text(_soLabel, style: TextStyle(
                fontSize: sw * 0.033, color: AppColors.primary,
                fontWeight: FontWeight.w800, letterSpacing: 0.4)),
          ]),
        ),
      ]),
    );
  }

  // ── Item card (add-new form) ──────────────────────────────────────────────
  Widget _itemCard(int i) {
    final item = _newItems[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Item ${i + 1}', style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700,
              color: AppColors.primaryLight)),
          const Spacer(),
          if (_newItems.length > 1)
            GestureDetector(
              onTap: () => setState(() { item.dispose(); _newItems.removeAt(i); }),
              child: const Icon(Icons.close_rounded, size: 18, color: Colors.redAccent),
            ),
        ]),
        const SizedBox(height: 10),
        _lbl('Description'),
        _tf(item.descCtrl, 'Item / service name'),
        const SizedBox(height: 10),
        _row2(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Price (₹)'),
            _tf(item.priceCtrl, '0.00', kb: TextInputType.number, onChange: () => setState(() {})),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Qty'),
            _tf(item.qtyCtrl, '1', kb: TextInputType.number, onChange: () => setState(() {})),
          ]),
        ),
        const SizedBox(height: 10),
        _row2(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Discount (%)'),
            _tf(item.discCtrl, '0', kb: TextInputType.number, onChange: () => setState(() {})),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _lbl('Tax (%)'),
            DropdownButtonFormField<String>(
              initialValue: item.tax,
              onChanged: (v) => setState(() => item.tax = v!),
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textMid),
              style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
              decoration: _dec(''),
              items: ['0', '5', '12', '18', '28']
                  .map((e) => DropdownMenuItem(value: e, child: Text('$e%', overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false))).toList(),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          const Text('Total  ', style: TextStyle(fontSize: 12, color: AppColors.textMid)),
          Text('₹ ${item.total.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
        ]),
      ]),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  ADD NEW BODY  —  now uses accordion sections
  // ══════════════════════════════════════════════════════════════════════════
  Widget _addNewBody() => SingleChildScrollView(
    key: const ValueKey('addNew'),
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      // ── 0: Tax Settings ───────────────────────────────────────────────────
      _accordion('Tax Settings', 0,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Tax Type'),
              _dd(_taxType, ['CGST/SGST', 'IGST', 'No Tax'],
                      (v) => setState(() => _taxType = v!)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Tax Mode'),
              _dd(_taxMode, ['Include Tax', 'Exclude Tax'],
                      (v) => setState(() => _taxMode = v!)),
            ]),
          ),
        ]),
      ),

      // ── 1: Customer Details ───────────────────────────────────────────────
      _accordion('Customer Details', 1,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Name *'),
          _tf(_customerName, 'Customer name'),
          const SizedBox(height: 10),
          _lbl('Phone *'),
          _tf(_customerPhone, 'Phone number', kb: TextInputType.phone),
          const SizedBox(height: 10),
          _lbl('Address'),
          _tf(_customerAddress, 'Address', lines: 2),
        ]),
      ),

      // ── 2: Order Info ─────────────────────────────────────────────────────
      _accordion('Order Info', 2,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row2(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Order Date'), _dateFld(_orderDate, false),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lbl('Due Date'), _dateFld(_dueDate, true),
            ]),
          ),
          const SizedBox(height: 10),
          _lbl('Reference No'),
          _tf(_reference, 'e.g. PO-001'),
        ]),
      ),

      // ── 3: Additional ─────────────────────────────────────────────────────
      _accordion('Additional', 3,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('Dispatch Location',
                style: TextStyle(fontSize: 13, color: AppColors.textDark)),
            const Spacer(),
            Switch.adaptive(
                value: _showDispatch, activeColor: AppColors.primaryLight,
                onChanged: (v) => setState(() => _showDispatch = v)),
          ]),
          if (_showDispatch) ...[
            const SizedBox(height: 8),
            _tf(_dispatchLoc, 'Dispatch location'),
          ],
          _hdivider(),
          Row(children: [
            const Text('Ship To Location',
                style: TextStyle(fontSize: 13, color: AppColors.textDark)),
            const Spacer(),
            Switch.adaptive(
                value: _showShipTo, activeColor: AppColors.primaryLight,
                onChanged: (v) => setState(() => _showShipTo = v)),
          ]),
          if (_showShipTo) ...[
            const SizedBox(height: 8),
            _tf(_shipToLoc, 'Ship to location'),
          ],
          _hdivider(),
          Row(children: [
            const Text('Vehicle Details',
                style: TextStyle(fontSize: 13, color: AppColors.textDark)),
            const Spacer(),
            Switch.adaptive(
                value: _showVehicle, activeColor: AppColors.primaryLight,
                onChanged: (v) => setState(() => _showVehicle = v)),
          ]),
          if (_showVehicle) ...[
            const SizedBox(height: 10),
            _row2(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Vehicle No'), _tf(_vehicleNo, 'e.g. TN01AB1234'),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _lbl('Vehicle Type'),
                _dd(_vehicleType, ['Own', 'Hired', 'Other'],
                        (v) => setState(() => _vehicleType = v!)),
              ]),
            ),
          ],
        ]),
      ),

      // ── 4: Order Items ────────────────────────────────────────────────────
      _accordion('Order Items', 4,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ...List.generate(_newItems.length, _itemCard),
          GestureDetector(
            onTap: () => setState(() => _newItems.add(_OrderItem())),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primaryLight),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_rounded, size: 17, color: AppColors.primaryLight),
                SizedBox(width: 6),
                Text('Add Item', style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight)),
              ]),
            ),
          ),
          _hdivider(),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            const Text('Grand Total   ',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.textMid)),
            Text('₹ ${_grandTotal.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
          ]),
        ]),
      ),

      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => setState(() { _soNumber++; _tab = 1; }),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryLight, foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 0,
          ),
          child: const Text('Save Order',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(height: 30),
    ]),
  );

  // ══════════════════════════════════════════════════════════════════════════
  //  VIEW LIST BODY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _viewListBody() {
    final list = _filtered;
    final sw   = MediaQuery.of(context).size.width;
    final sh   = MediaQuery.of(context).size.height;

    Widget iconBtn(IconData icon, Color color, VoidCallback fn) => Padding(
      padding: EdgeInsets.only(left: sw * 0.010),
      child: InkWell(
        borderRadius: BorderRadius.circular(sw * 0.010), onTap: fn,
        child: Container(
          width: sw * 0.080, height: sw * 0.080,
          decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(sw * 0.010)),
          child: Icon(icon, size: sw * 0.040, color: color),
        ),
      ),
    );

    return Column(
      key: const ValueKey('viewList'),
      children: [
        // ── Search toolbar ─────────────────────────────────────────────
        Container(
          color: AppColors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.012, sw * 0.035, sh * 0.012),
          child: Row(children: [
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
                  style: TextStyle(fontSize: sw * 0.033, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: 'Search by name, order no, phone...',
                    hintStyle: TextStyle(fontSize: sw * 0.030, color: AppColors.textLight),
                    prefixIcon: Icon(Icons.search_rounded, size: sw * 0.042, color: AppColors.textLight),
                    suffixIcon: _query.isNotEmpty
                        ? GestureDetector(
                      onTap: () => setState(() { _searchCtrl.clear(); _query = ''; }),
                      child: Icon(Icons.close_rounded, size: sw * 0.038, color: AppColors.textLight),
                    ) : null,
                    border: InputBorder.none,
                    isDense: true,
                          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 0),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  ),
                ),
              ),
            ),
            SizedBox(width: sw * 0.020),
            iconBtn(Icons.refresh_rounded,  AppColors.textMid,
                    () => setState(() { _searchCtrl.clear(); _query = ''; })),
            iconBtn(Icons.download_rounded, AppColors.textMid, () {}),
          ]),
        ),

        // count strip
        Container(
          color: AppColors.white,
          padding: EdgeInsets.fromLTRB(sw * 0.040, 0, sw * 0.040, sh * 0.010),
          child: Row(children: [
            Text('${list.length} order${list.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: sw * 0.030, color: AppColors.textLight)),
          ]),
        ),

        const Divider(height: 1, thickness: 1, color: AppColors.border),

        // ── Card list ──────────────────────────────────────────────────
        Expanded(
          child: list.isEmpty
              ? Center(child: Text('No orders found',
              style: TextStyle(fontSize: sw * 0.034, color: AppColors.textLight)))
              : ListView.separated(
            padding: EdgeInsets.fromLTRB(sw * 0.035, sh * 0.015, sw * 0.035, sh * 0.030),
            itemCount: list.length,
            separatorBuilder: (_, _) => SizedBox(height: sh * 0.012),
            itemBuilder: (_, i) => _OrderCard(
              order: list[i],
              onTap: () => _openDetail(list[i]),
            ),
          ),
        ),
      ],
    );
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(children: [
          _toggleTabBar(),
          if (_tab == 0) _soNumberRow(),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _tab == 0 ? _addNewBody() : _viewListBody(),
            ),
          ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  ORDER CARD  –  Customer ID · Name · Order No · Payment Status
// ══════════════════════════════════════════════════════════════════════════════
class _OrderCard extends StatelessWidget {
  final SalesOrder   order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final ps = payStatusStyle(order.paymentStatus);

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: [

            // ── Header ──────────────────────────────────────────────────
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.040, vertical: sw * 0.030),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(children: [

                // Customer ID pill
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.022, vertical: sw * 0.008),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '#${order.customerId}',
                    style: TextStyle(
                        fontSize: sw * 0.028,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),

                SizedBox(width: sw * 0.022),

                // Customer name
                Expanded(
                  child: Text(
                    order.customerName,
                    style: TextStyle(
                        fontSize: sw * 0.034,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Payment status badge
                _badge(ps.label,
                    Colors.white.withOpacity(0.22), Colors.white),
              ]),
            ),

            // ── Body: order no + arrow ───────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.040, vertical: sw * 0.030),
              child: Row(children: [
                Icon(Icons.receipt_long_rounded,
                    size: sw * 0.036, color: AppColors.textLight),
                SizedBox(width: sw * 0.014),
                Text(
                  order.orderNo,
                  style: TextStyle(
                      fontSize: sw * 0.030,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMid,
                      letterSpacing: 0.3),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded,
                    size: sw * 0.042, color: AppColors.primaryLight),
              ]),
            ),

          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  FULL DETAIL BOTTOM SHEET
// ══════════════════════════════════════════════════════════════════════════════
class _OrderDetailSheet extends StatefulWidget {
  final SalesOrder order;
  final VoidCallback onUpdate;
  const _OrderDetailSheet({required this.order, required this.onUpdate});

  @override
  State<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends State<_OrderDetailSheet> {
  void _recalculateTotals() {
    widget.order.totalAmount = widget.order.items.fold(0.0, (sum, item) => sum + item.total);
  }

  void _showDeleteDialog(int itemIndex) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Item',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: const Text(
          'Are you sure you want to delete this item? Totals will be updated.',
          style: TextStyle(color: AppColors.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                widget.order.items.removeAt(itemIndex);
                _recalculateTotals();
              });
              widget.onUpdate();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(int itemIndex, OrderProduct item) {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(2));
    final qtyCtrl = TextEditingController(text: item.qty.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Edit Item',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product Name',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  item.description.isNotEmpty ? item.description : 'Product #${itemIndex + 1}',
                  style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Price (₹)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Qty',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textMid),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMid)),
          ),
          ElevatedButton(
            onPressed: () {
              double price = double.tryParse(priceCtrl.text) ?? 0;
              int qty = int.tryParse(qtyCtrl.text) ?? 1;

              setState(() {
                item.price = price;
                item.qty = qty;
                _recalculateTotals();
              });

              widget.onUpdate();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _gridCell(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textMid)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark)),
      ],
    ),
  );

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
    child: Text(t,
        style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textMid,
            letterSpacing: 0.8)),
  );

  Widget _infoRow(String label, String value, {bool accent = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textMid)),
          ),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: accent
                        ? AppColors.primaryLight
                        : AppColors.textDark)),
          ),
        ]),
      );

  Widget _infoRowWidget(String label, Widget widget) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(children: [
      SizedBox(
          width: 130,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textMid))),
      const Spacer(),
      widget,
    ]),
  );

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);

  Widget _infoBox(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(children: [
      for (int i = 0; i < rows.length; i++) ...[
        if (i > 0) _divider(),
        rows[i],
      ],
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final os = orderStatusStyle(widget.order.orderStatus);
    final ps = payStatusStyle(widget.order.paymentStatus);
    final ds = deliveryStatusStyle(widget.order.deliveryStatus);

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.45,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [

          // drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 36, height: 3,
            decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2)),
          ),

          // ── Sheet header ──────────────────────────────────────────────
          Container(
            color: AppColors.primaryLight,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Customer ID pill
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('#${widget.order.customerId}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),

                  const SizedBox(width: 10),

                  // Name + order no
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.order.customerName,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(widget.order.orderNo,
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.75))),
                        ]),
                  ),

                  // Amount + order status
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('₹ ${fmtAmt(widget.order.totalAmount)}',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    const SizedBox(height: 6),
                    _badge(os.label,
                        Colors.white.withOpacity(0.20), Colors.white),
                  ]),
                ]),
          ),

          const Divider(height: 1, color: AppColors.border),

          // ── Scrollable body ───────────────────────────────────────────
          Expanded(
            child: ListView(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
              children: [

                // Customer Details
                _sectionLabel('CUSTOMER DETAILS'),
                _infoBox([
                  _infoRow('Customer ID',   '#${widget.order.customerId}', accent: true),
                  _infoRow('Customer Name', widget.order.customerName),
                  _infoRow('Phone Number',  widget.order.customerPhone, accent: true),
                  _infoRow('Address',       widget.order.customerAddress),
                ]),

                // Order Info
                _sectionLabel('ORDER INFO'),
                _infoBox([
                  _infoRow('Order No', widget.order.orderNo, accent: true),
                  _infoRow('Date',     fmtDate(widget.order.date)),
                  if (widget.order.reference.isNotEmpty)
                    _infoRow('Reference', widget.order.reference),
                  _infoRowWidget('Order Status',
                      _badge(os.label, os.bg, os.fg)),
                ]),

                // Payment & Delivery
                _sectionLabel('PAYMENT & DELIVERY'),
                _infoBox([
                  _infoRowWidget('Payment Status',
                      _badge(ps.label, ps.bg, ps.fg)),
                  _infoRowWidget('Delivery Status',
                      _badge(ds.label, ds.bg, ds.fg)),
                ]),

                // Items
                _sectionLabel('ITEMS  (${widget.order.itemsCount})'),
                for (int i = 0; i < widget.order.items.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── header ──
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.06),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                            border: const Border(bottom: BorderSide(color: AppColors.border)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.order.items[i].description.isNotEmpty
                                      ? widget.order.items[i].description
                                      : 'Product #${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.primaryLight),
                                onPressed: () => _showEditDialog(i, widget.order.items[i]),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.red),
                                onPressed: () => _showDeleteDialog(i),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '₹ ${fmtAmt(widget.order.items[i].total)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // ── 2-column grid ──
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(child: _gridCell('Price', '₹ ${widget.order.items[i].price.toStringAsFixed(2)}')),
                              const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                              Expanded(child: _gridCell('Qty', widget.order.items[i].qty.toString())),
                            ],
                          ),
                        ),
                        const Divider(height: 1, thickness: 1, color: AppColors.border),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(child: _gridCell('Discount', '—')),
                              const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                              Expanded(child: _gridCell('Tax', '—')),
                            ],
                          ),
                        ),
                        const Divider(height: 1, thickness: 1, color: AppColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tax Amount', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                  SizedBox(height: 2),
                                  Text('—', style: TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMid)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Item Total', style: TextStyle(fontSize: 10.5, color: AppColors.textMid)),
                                  const SizedBox(height: 2),
                                  Text('₹ ${fmtAmt(widget.order.items[i].total)}', style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Grand Total
                _sectionLabel('TOTAL'),
                _infoBox([
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Grand Total',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid)),
                          Text('₹ ${fmtAmt(widget.order.totalAmount)}',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary)),
                        ]),
                  ),
                ]),

                // Notes
                if (widget.order.notes.isNotEmpty) ...[
                  _sectionLabel('NOTES'),
                  _infoBox([
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(widget.order.notes,
                          style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textDark)),
                    ),
                  ]),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}