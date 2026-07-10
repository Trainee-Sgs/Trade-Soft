import 'package:flutter/material.dart';

// ─── Model ───────────────────────────────────────────────────────────────────

class PurchaseOrder {
  final String no;
  final String supplier;
  final String phone;
  final String date;
  final String due;
  final String type;
  final String tax;
  final double sub;
  final double taxAmt;
  final double freight;
  final double disc;
  final double total;
  final String status;
  final int items;

  const PurchaseOrder({
    required this.no,
    required this.supplier,
    required this.phone,
    required this.date,
    required this.due,
    required this.type,
    required this.tax,
    required this.sub,
    required this.taxAmt,
    required this.freight,
    required this.disc,
    required this.total,
    required this.status,
    required this.items,
  });
}

const List<PurchaseOrder> kOrders = [
  PurchaseOrder(
    no: 'PO-0001',
    supplier: 'Asian Paints Ltd',
    phone: '+91 98765 43210',
    date: '06-12-2024',
    due: '20-12-2024',
    type: 'Wholesale B-B',
    tax: 'CGST/SGST',
    sub: 73492,
    taxAmt: 13228.56,
    freight: 0,
    disc: 10,
    total: 86720.56,
    status: 'Received',
    items: 5,
  ),
  PurchaseOrder(
    no: 'PO-0002',
    supplier: 'Deva Traders',
    phone: '+91 87654 32109',
    date: '17-07-2024',
    due: '17-08-2024',
    type: 'Retail',
    tax: 'IGST',
    sub: 5085,
    taxAmt: 915,
    freight: 0,
    disc: 0,
    total: 6000,
    status: 'Pending',
    items: 2,
  ),
  PurchaseOrder(
    no: 'PO-0003',
    supplier: 'Supreme Chemicals',
    phone: '+91 76543 21098',
    date: '01-01-2025',
    due: '15-01-2025',
    type: 'Wholesale B-B',
    tax: 'CGST/SGST',
    sub: 25000,
    taxAmt: 4500,
    freight: 500,
    disc: 5,
    total: 30000,
    status: 'Partial',
    items: 8,
  ),
  PurchaseOrder(
    no: 'PO-0004',
    supplier: 'Raj Distributors',
    phone: '+91 65432 10987',
    date: '10-02-2025',
    due: '25-02-2025',
    type: 'Retail',
    tax: 'CGST/SGST',
    sub: 12000,
    taxAmt: 2160,
    freight: 200,
    disc: 0,
    total: 14360,
    status: 'Cancelled',
    items: 3,
  ),
  PurchaseOrder(
    no: 'PO-0005',
    supplier: 'Lakshmi Agencies',
    phone: '+91 54321 09876',
    date: '15-03-2025',
    due: '30-03-2025',
    type: 'Wholesale B-C',
    tax: 'IGST',
    sub: 48000,
    taxAmt: 8640,
    freight: 1000,
    disc: 2,
    total: 57640,
    status: 'Received',
    items: 12,
  ),
];

// ─── Colors ──────────────────────────────────────────────────────────────────

const kNavy = Color(0xFF0D2B4E);
const kBlue = Color(0xFF2B6CB0);
const kBg = Colors.white;
const kCard = Color(0xFFF4F6F9);
const kBorder = Color(0xFFE2E8F0);
const kTextDark = Color(0xFF1A2E45);
const kTextGray = Color(0xFF6B7C93);
const kTextLight = Color(0xFFAABBCC);

// ─── Helpers ─────────────────────────────────────────────────────────────────

String fmtFull(double v) {
  final parts = v.toStringAsFixed(2).split('.');
  String int_ = parts[0];
  String result = '';
  int c = 0;
  for (int i = int_.length - 1; i >= 0; i--) {
    if (c == 3 || (c > 3 && (c - 3) % 2 == 0)) result = ',$result';
    result = '${int_[i]}$result';
    c++;
  }
  return '₹ $result.${parts[1]}';
}

Color statusBg(String s) => switch (s) {
  'Received' => const Color(0xFF28A745).withOpacity(0.12),
  'Pending' => const Color(0xFFFD7E14).withOpacity(0.12),
  'Partial' => const Color(0xFFFFC107).withOpacity(0.12),
  'Cancelled' => const Color(0xFFDC3545).withOpacity(0.12),
  _ => Colors.grey.withOpacity(0.12),
};
Color statusFg(String s) => switch (s) {
  'Received' => const Color(0xFF1e7e34),
  'Pending' => const Color(0xFFc96a00),
  'Partial' => const Color(0xFFa07800),
  'Cancelled' => const Color(0xFFb02a37),
  _ => Colors.grey,
};
IconData statusIcon(String s) => switch (s) {
  'Received' => Icons.check_circle_outline,
  'Pending' => Icons.access_time,
  'Partial' => Icons.timelapse,
  'Cancelled' => Icons.cancel_outlined,
  _ => Icons.circle,
};

// ─── Main Screen ─────────────────────────────────────────────────────────────

class PurchaseOrderListScreen extends StatefulWidget {
  const PurchaseOrderListScreen({super.key});

  @override
  State<PurchaseOrderListScreen> createState() =>
      _PurchaseOrderListScreenState();
}

class _PurchaseOrderListScreenState extends State<PurchaseOrderListScreen> {
  final _searchCtrl = TextEditingController();

  List<PurchaseOrder> get _filtered {
    final q = _searchCtrl.text.toLowerCase();
    return kOrders.where((o) {
      return q.isEmpty ||
          o.no.toLowerCase().contains(q) ||
          o.supplier.toLowerCase().contains(q) ||
          o.status.toLowerCase().contains(q);
    }).toList();
  }

  void _showDetail(PurchaseOrder o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PODetailSheet(order: o),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    // ── Typography ──────────────────────────────────────────────────────
    final fontSearch = sw * 0.038; // ~15px
    final fontSearchHint = sw * 0.033; // ~13px
    final fontEmpty = sw * 0.033; // ~13px

    // ── Spacing ─────────────────────────────────────────────────────────
    final searchBarH = sh * 0.060; // ~48px
    final searchPadH = sw * 0.035; // ~14px
    final searchPadT = sh * 0.015; // ~12px
    final searchPadB = sh * 0.010; // ~8px
    final searchRadius = sw * 0.020; // ~8px
    final searchIconSize = sw * 0.050; // ~20px
    final searchIconGap = sw * 0.040; // ~16px
    final listPadH = sw * 0.035; // ~14px
    final listPadB = sh * 0.100; // ~80px
    final cardGap = sh * 0.013; // ~10px

    final list = _filtered;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Search ─────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                searchPadH,
                searchPadT,
                searchPadH,
                searchPadB,
              ),
              child: Container(
                height: searchBarH,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(searchRadius),
                  border: Border.all(color: kBorder, width: 0.5),
                ),
                padding: EdgeInsets.symmetric(horizontal: sw * 0.025),
                child: Row(
                  children: [
                    Icon(Icons.search, size: searchIconSize, color: kTextGray),
                    SizedBox(width: searchIconGap),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          fontSize: fontSearch,
                          color: kTextDark,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          hintText: 'Search by PO No, Supplier...',
                          hintStyle: TextStyle(
                            color: kTextLight,
                            fontSize: fontSearchHint,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── List ────────────────────────────────────────────────────
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'No orders found',
                        style: TextStyle(
                          color: kTextLight,
                          fontSize: fontEmpty,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        listPadH,
                        0,
                        listPadH,
                        listPadB,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => SizedBox(height: cardGap),
                      itemBuilder: (_, i) => POCard(
                        order: list[i],
                        onTap: () => _showDetail(list[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PO Card ─────────────────────────────────────────────────────────────────

class POCard extends StatelessWidget {
  final PurchaseOrder order;
  final VoidCallback onTap;

  const POCard({super.key, required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final fontPoNo = sw * 0.035; // ~14px
    final fontDate = sw * 0.030; // ~12px
    final fontSupplier = sw * 0.035; // ~14px
    final fontPhone = sw * 0.030; // ~12px
    final fontTotal = sw * 0.038; // ~15px
    final fontItems = sw * 0.030; // ~12px
    final chevronSize = sw * 0.040; // ~16px
    final cardPadH = sw * 0.035; // ~14px
    final cardPadV = sh * 0.015; // ~12px
    final cardRadius = sw * 0.030; // ~12px
    final dividerGap = sh * 0.023; // ~18px
    final row1BotGap = sh * 0.008; // ~6px
    final row2BotGap = sh * 0.005; // ~4px

    final o = order;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(cardRadius),
          border: Border.all(color: kBorder, width: 0.5),
        ),
        padding: EdgeInsets.fromLTRB(cardPadH, cardPadV, cardPadH, cardPadV),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: PO No + Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  o.no,
                  style: TextStyle(
                    fontSize: fontPoNo,
                    fontWeight: FontWeight.w600,
                    color: kBlue,
                  ),
                ),
                Text(
                  o.date,
                  style: TextStyle(fontSize: fontDate, color: kTextGray),
                ),
              ],
            ),
            SizedBox(height: row1BotGap),

            // Row 2: Supplier + Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    o.supplier,
                    style: TextStyle(
                      fontSize: fontSupplier,
                      fontWeight: FontWeight.w500,
                      color: kTextDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: sw * 0.020),
                _StatusPill(status: o.status),
              ],
            ),
            SizedBox(height: row2BotGap),

            // Row 3: Phone
            Text(
              o.phone,
              style: TextStyle(fontSize: fontPhone, color: kTextGray),
            ),

            Divider(height: dividerGap, thickness: 0.5, color: kBorder),

            // Row 4: Amount + Items + Chevron
            Row(
              children: [
                Text(
                  fmtFull(o.total),
                  style: TextStyle(
                    fontSize: fontTotal,
                    fontWeight: FontWeight.w600,
                    color: kTextDark,
                  ),
                ),
                const Spacer(),
                Text(
                  '${o.items} items',
                  style: TextStyle(fontSize: fontItems, color: kTextGray),
                ),
                SizedBox(width: sw * 0.010),
                Icon(Icons.chevron_right, size: chevronSize, color: kTextLight),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Status Pill ─────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final fontStatus = sw * 0.028; // ~11px
    final iconSize = sw * 0.028; // ~11px
    final padH = sw * 0.023; // ~9px
    final padV = MediaQuery.of(context).size.height * 0.005; // ~4px
    final radius = sw * 0.050; // ~20px

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: statusBg(status),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon(status), size: iconSize, color: statusFg(status)),
          SizedBox(width: sw * 0.010),
          Text(
            status,
            style: TextStyle(
              fontSize: fontStatus,
              fontWeight: FontWeight.w500,
              color: statusFg(status),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Detail Bottom Sheet ─────────────────────────────────────────────────────

class PODetailSheet extends StatelessWidget {
  final PurchaseOrder order;
  const PODetailSheet({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    // ── Typography ──────────────────────────────────────────────────────
    final fontPoNo = sw * 0.045; // ~18px
    final fontSupplier = sw * 0.033; // ~13px
    final fontSectionLbl = sw * 0.025; // ~10px
    final fontRowLbl = sw * 0.031; // ~12.5px
    final fontRowVal = sw * 0.031; // ~12.5px
    final fontAmtLbl = sw * 0.033; // ~13px
    final fontAmtVal = sw * 0.031; // ~12.5px
    final fontGrandLbl = sw * 0.033; // ~13px
    final fontGrandVal = sw * 0.050; // ~20px
    final fontBtnLbl = sw * 0.033; // ~13px
    final fontBtnIcon = sw * 0.040; // ~16px
    final fontCloseBtn = sw * 0.035; // ~14px

    // ── Spacing ─────────────────────────────────────────────────────────
    final handleW = sw * 0.085; // ~34px
    final handleTopMar = sh * 0.013; // ~10px
    final headerPadH = sw * 0.040; // ~16px
    final headerPadT = sh * 0.018; // ~14px
    final headerPadB = sh * 0.015; // ~12px
    final closeBtnSize = sw * 0.075; // ~30px
    final closeBtnGap = sw * 0.025; // ~10px
    final sectionPadH = sw * 0.035; // ~14px
    final sectionPadT = sh * 0.015; // ~12px
    final sectionLblGap = sh * 0.010; // ~8px
    final sectionRadius = sw * 0.030; // ~12px
    final rowPadH = sw * 0.035; // ~14px
    final rowPadV = sh * 0.013; // ~10px
    final rowLblWidth = sw * 0.275; // ~110px
    final amtPadH = sw * 0.035; // ~14px
    final amtPadV = sh * 0.013; // ~10px
    final grandPadH = sw * 0.035; // ~14px
    final grandPadV = sh * 0.015; // ~12px
    final grandRadius = sw * 0.030; // ~12px
    final btnPadH = sw * 0.035; // ~14px
    final btnPadT = sh * 0.018; // ~14px
    final btnPadV = sh * 0.016; // ~13px
    final btnGap = sw * 0.025; // ~10px
    final btnRadius = sw * 0.025; // ~10px
    final amtSectionMar = EdgeInsets.fromLTRB(
      sectionPadH,
      sh * 0.010,
      sectionPadH,
      0,
    );

    final o = order;

    // Helper: section wrapper
    Widget shSection(String title, List<Widget> rows) => Padding(
      padding: EdgeInsets.fromLTRB(sectionPadH, sectionPadT, sectionPadH, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: fontSectionLbl,
              fontWeight: FontWeight.w500,
              color: kTextDark,
              letterSpacing: 0.8,
            ),
          ),
          SizedBox(height: sectionLblGap),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(sectionRadius),
              border: Border.all(color: kBorder, width: 0.5),
            ),
            padding: EdgeInsets.symmetric(horizontal: rowPadH),
            child: Column(children: rows),
          ),
        ],
      ),
    );

    // Helper: row
    Widget shRow(String label, String value, {Color? valueColor}) => Container(
      padding: EdgeInsets.symmetric(vertical: rowPadV),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0F4F8), width: 0.5)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: rowLblWidth,
            child: Text(
              label,
              style: TextStyle(fontSize: fontRowLbl, color: kTextGray),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: fontRowVal,
                fontWeight: FontWeight.w500,
                color: valueColor ?? kTextDark,
              ),
            ),
          ),
        ],
      ),
    );

    // Helper: amount row
    Widget amtRow(String label, String value) => Container(
      padding: EdgeInsets.symmetric(horizontal: amtPadH, vertical: amtPadV),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0F4F8), width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: fontAmtLbl, color: kTextGray),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontAmtVal,
              fontWeight: FontWeight.w500,
              color: kTextDark,
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(sw * 0.050)),
      ),
      constraints: BoxConstraints(maxHeight: sh * 0.92),
      child: Column(
        children: [
          // Handle
          Container(
            width: handleW,
            height: sh * 0.004,
            margin: EdgeInsets.only(top: handleTopMar),
            decoration: BoxDecoration(
              color: const Color(0xFFD0D8E4),
              borderRadius: BorderRadius.circular(sh * 0.002),
            ),
          ),

          // Header
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
              headerPadH,
              headerPadT,
              headerPadH,
              headerPadB,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.no,
                        style: TextStyle(
                          fontSize: fontPoNo,
                          fontWeight: FontWeight.w500,
                          color: kNavy,
                          letterSpacing: 0.3,
                        ),
                      ),
                      SizedBox(height: sh * 0.003),
                      Text(
                        o.supplier,
                        style: TextStyle(
                          fontSize: fontSupplier,
                          color: kTextGray,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: o.status),
                SizedBox(width: closeBtnGap),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: closeBtnSize,
                    height: closeBtnSize,
                    decoration: BoxDecoration(
                      color: kBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: kBorder, width: 0.5),
                    ),
                    child: Icon(
                      Icons.close,
                      size: fontCloseBtn,
                      color: kTextGray,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5, color: kBorder),

          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: sh * 0.038),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  shSection('ORDER INFO', [
                    shRow('PO Number', o.no, valueColor: kBlue),
                    shRow('PO Type', o.type),
                    shRow('Order Date', o.date),
                    shRow(
                      'Due Date',
                      o.due,
                      valueColor: const Color(0xFFc96a00),
                    ),
                    shRow('Tax Type', o.tax),
                    shRow('No. of Items', '${o.items} items'),
                  ]),
                  shSection('SUPPLIER', [
                    shRow('Name', o.supplier),
                    shRow('Phone', o.phone, valueColor: kBlue),
                  ]),

                  // Amount breakdown
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      sectionPadH,
                      sectionPadT,
                      sectionPadH,
                      0,
                    ),
                    child: Text(
                      'AMOUNT BREAKDOWN',
                      style: TextStyle(
                        fontSize: fontSectionLbl,
                        fontWeight: FontWeight.w500,
                        color: kTextDark,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Container(
                    margin: amtSectionMar,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(sectionRadius),
                      border: Border.all(color: kBorder, width: 0.5),
                    ),
                    child: Column(
                      children: [
                        amtRow('Sub Total', fmtFull(o.sub)),
                        amtRow('Tax Amount (${o.tax})', fmtFull(o.taxAmt)),
                        amtRow('Freight Charges', fmtFull(o.freight)),
                        amtRow('Discount', '${o.disc.toStringAsFixed(0)}%'),
                        Container(
                          decoration: BoxDecoration(
                            color: kNavy,
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(grandRadius),
                              bottomRight: Radius.circular(grandRadius),
                            ),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: grandPadH,
                            vertical: grandPadV,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Grand Total',
                                style: TextStyle(
                                  fontSize: fontGrandLbl,
                                  color: Colors.white.withOpacity(0.75),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                fmtFull(o.total),
                                style: TextStyle(
                                  fontSize: fontGrandVal,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Action buttons
                  Padding(
                    padding: EdgeInsets.fromLTRB(btnPadH, btnPadT, btnPadH, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {},
                            icon: Icon(Icons.print_outlined, size: fontBtnIcon),
                            label: Text(
                              'Print',
                              style: TextStyle(
                                fontSize: fontBtnLbl,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kBlue,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: btnPadV),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(btnRadius),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: btnGap),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {},
                            icon: Icon(Icons.share_outlined, size: fontBtnIcon),
                            label: Text(
                              'Share',
                              style: TextStyle(
                                fontSize: fontBtnLbl,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF28A745),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: btnPadV),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(btnRadius),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
