import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const green = Color(0xFF00B894);
  static const red = Color(0xFFE53E3E);
}

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key});
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  DateTime _date = DateTime.now();
  DateTime _chequeDate = DateTime.now();

  final _name = TextEditingController();
  final _totalAmount = TextEditingController();
  final _amount = TextEditingController();
  final _balance = TextEditingController();
  final _remarks = TextEditingController();

  String _payType = 'CASH';
  String _payAccount = 'Petty Cash';
  bool _amountError = false;

  final String _receiptNo = 'RECEIPT-66';

  void _calcBalance() {
    final total = double.tryParse(_totalAmount.text) ?? 0.0;
    final paid = double.tryParse(_amount.text) ?? 0.0;
    setState(() {
      _amountError = paid > total && total > 0;
      _balance.text = (total - paid).toStringAsFixed(2);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _totalAmount.dispose();
    _amount.dispose();
    _balance.dispose();
    _remarks.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.year}';

  Future<void> _pickDate(bool isCheque) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isCheque ? _chequeDate : _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryLight),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => isCheque ? _chequeDate = picked : _date = picked);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    // ── Typography scale ─────────────────────────────────────────────────────
    final fontSection = sw * 0.033; // ~13px  section titles
    final fontLabel = sw * 0.029; // ~11.5px field labels
    final fontField = sw * 0.034; // ~13.5px field text / hints
    final fontBtn = sw * 0.035; // ~14px   save button
    final fontBadge = sw * 0.033; // ~13px   receipt no / date badge
    final fontSummaryLbl = sw * 0.031; // ~12.5px summary labels
    final fontSummaryVal = sw * 0.033; // ~13px   summary values
    final fontFabLbl = sw * 0.033; // ~13px   FAB label
    final fontFabIcon = sw * 0.045; // ~18px   FAB icon
    final fontErrIcon = sw * 0.033; // ~13px   error icon
    final fontErr = sw * 0.029; // ~11.5px error text
    final fontCalIcon = sw * 0.035; // ~14px   calendar icon in date field
    final fontDDIcon = sw * 0.045; // ~18px   dropdown arrow

    // ── Spacing scale ────────────────────────────────────────────────────────
    final pad = sw * 0.035; // ~14px  outer padding
    final sectionPad = sw * 0.040; // ~16px  section inner padding
    final fieldGap = sh * 0.012; // ~10px  gap between fields
    final sectionGap = sh * 0.015; // ~12px  gap between sections
    final labelBotPad = sh * 0.006; // ~5px   below label
    final sectionTitBot = sh * 0.015; // ~12px  below section title
    final btnPadV = sh * 0.018; // ~14px  button vertical padding
    final badgePadH = sw * 0.030; // ~12px
    final badgePadV = sh * 0.010; // ~8px
    final sectionRadius = sw * 0.030; // ~12px
    final btnRadius = sw * 0.025; // ~10px
    final badgeRadius = sw * 0.020; // ~8px
    final calIconSize = sw * 0.035; // ~14px
    final calIconGap = sw * 0.020; // ~8px
    final fieldPadH = sw * 0.030; // ~12px  field content padding H
    final fieldPadV = sh * 0.015; // ~12px  field content padding V
    final ddRow = sw * 0.030; // ~12px  row gap in 2-col rows

    // ── Helpers ────────────────────────────────────────────────────────────────
    Widget sectionTitle(String title) => Padding(
      padding: EdgeInsets.only(bottom: sectionTitBot),
      child: Text(
        title,
        style: TextStyle(
          fontSize: fontSection,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: 0.3,
        ),
      ),
    );

    Widget lbl(String t, {Color? color}) => Padding(
      padding: EdgeInsets.only(bottom: labelBotPad),
      child: Text(
        t,
        style: TextStyle(
          fontSize: fontLabel,
          fontWeight: FontWeight.w500,
          color: color ?? AppColors.textMid,
        ),
      ),
    );

    InputDecoration dec(
      String hint, {
      bool readOnly = false,
      bool error = false,
    }) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textLight, fontSize: fontField),
      contentPadding: EdgeInsets.symmetric(
        horizontal: fieldPadH,
        vertical: fieldPadV,
      ),
      filled: true,
      fillColor: error
          ? AppColors.red.withOpacity(0.05)
          : readOnly
          ? const Color(0xFFEEF1F5)
          : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(badgeRadius),
        borderSide: BorderSide(color: error ? AppColors.red : AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(badgeRadius),
        borderSide: BorderSide(color: error ? AppColors.red : AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(badgeRadius),
        borderSide: BorderSide(
          color: error ? AppColors.red : AppColors.primaryLight,
          width: 1.5,
        ),
      ),
    );

    Widget tf(
      TextEditingController c,
      String hint, {
      TextInputType kb = TextInputType.text,
      int lines = 1,
      bool readOnly = false,
      bool error = false,
      VoidCallback? onChange,
    }) => TextField(
      controller: c,
      keyboardType: kb,
      maxLines: lines,
      readOnly: readOnly,
      onChanged: onChange != null ? (_) => onChange() : null,
      style: TextStyle(
        fontSize: fontField,
        color: readOnly ? AppColors.textMid : AppColors.textDark,
      ),
      decoration: dec(hint, readOnly: readOnly, error: error),
    );

    Widget dd(String val, List<String> opts, ValueChanged<String?> fn) =>
        DropdownButtonFormField<String>(
          initialValue: val,
          onChanged: fn,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: fontDDIcon,
            color: AppColors.textMid,
          ),
          style: TextStyle(fontSize: fontField, color: AppColors.textDark),
          decoration: dec(''),
          items: opts
              .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis, maxLines: 1, softWrap: false)))
              .toList(),
        );

    Widget dateFld(DateTime dt, bool isCheque) => GestureDetector(
      onTap: () => _pickDate(isCheque),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: fieldPadH,
          vertical: fieldPadV,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(badgeRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: calIconSize,
              color: AppColors.textMid,
            ),
            SizedBox(width: calIconGap),
            Text(
              _fmt(dt),
              style: TextStyle(fontSize: fontField, color: AppColors.textDark),
            ),
          ],
        ),
      ),
    );

    Widget section(Widget child) => Container(
      margin: EdgeInsets.only(bottom: sectionGap),
      padding: EdgeInsets.all(sectionPad),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(sectionRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );

    Widget row2(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        SizedBox(width: ddRow),
        Expanded(child: b),
      ],
    );

    Widget summaryRow(String label, String value, {Color? valueColor}) =>
        Padding(
          padding: EdgeInsets.symmetric(vertical: sh * 0.006),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: fontSummaryLbl,
                  color: AppColors.textMid,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: fontSummaryVal,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.textDark,
                ),
              ),
            ],
          ),
        );

    // ── Data ────────────────────────────────────────────────────────────────
    final total = double.tryParse(_totalAmount.text) ?? 0.0;
    final paid = double.tryParse(_amount.text) ?? 0.0;
    final balance = double.tryParse(_balance.text) ?? 0.0;
    final showSummary = total > 0 || paid > 0;

    return Scaffold(
      backgroundColor: AppColors.bg,

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: Icon(Icons.list_alt_rounded, size: fontFabIcon),
        label: Text(
          'View List',
          style: TextStyle(fontSize: fontFabLbl, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Receipt No | Date ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.only(bottom: sectionGap),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Receipt number badge
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: badgePadH,
                      vertical: badgePadV,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(badgeRadius),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          size: fontBadge + 1,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: sw * 0.015),
                        Text(
                          _receiptNo,
                          style: TextStyle(
                            fontSize: fontBadge,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Date badge
                  GestureDetector(
                    onTap: () => _pickDate(false),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: badgePadH,
                        vertical: badgePadV,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(badgeRadius),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: fontCalIcon,
                            color: AppColors.textMid,
                          ),
                          SizedBox(width: sw * 0.015),
                          Text(
                            _fmt(_date),
                            style: TextStyle(
                              fontSize: fontBadge,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Customer Details ───────────────────────────────────────────
            section(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle('Customer Details'),
                  lbl('Name'),
                  tf(_name, 'Customer Name'),
                  SizedBox(height: fieldGap),
                  lbl('Total Amount'),
                  tf(
                    _totalAmount,
                    '0.00',
                    kb: TextInputType.number,
                    onChange: _calcBalance,
                  ),
                  SizedBox(height: fieldGap),
                  lbl(
                    'Amount Paid',
                    color: _amountError ? AppColors.red : null,
                  ),
                  tf(
                    _amount,
                    '0.00',
                    kb: TextInputType.number,
                    error: _amountError,
                    onChange: _calcBalance,
                  ),
                  if (_amountError) ...[
                    SizedBox(height: sh * 0.008),
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: fontErrIcon,
                          color: AppColors.red,
                        ),
                        SizedBox(width: sw * 0.010),
                        Text(
                          'Amount paid cannot exceed total amount',
                          style: TextStyle(
                            fontSize: fontErr,
                            color: AppColors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // ── Summary Card ───────────────────────────────────────────────
            if (showSummary)
              section(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionTitle('Summary'),
                    summaryRow('Total Amount', '₹ ${total.toStringAsFixed(2)}'),
                    Divider(height: sh * 0.015, color: AppColors.border),
                    summaryRow(
                      'Amount Paid',
                      '₹ ${paid.toStringAsFixed(2)}',
                      valueColor: AppColors.green,
                    ),
                    Divider(height: sh * 0.015, color: AppColors.border),
                    summaryRow(
                      'Balance',
                      '₹ ${balance.abs().toStringAsFixed(2)}',
                      valueColor: AppColors.red,
                    ),
                  ],
                ),
              ),

            // ── Payment Details ────────────────────────────────────────────
            section(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle('Payment Details'),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Pay Type'),
                        dd(_payType, [
                          'CASH',
                          'CARD',
                          'UPI',
                          'CHEQUE',
                          'CREDIT',
                        ], (v) => setState(() => _payType = v!)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Pay Account'),
                        dd(_payAccount, [
                          'Petty Cash',
                          'Bank',
                          'Wallet',
                          'Other',
                        ], (v) => setState(() => _payAccount = v!)),
                      ],
                    ),
                  ),
                  SizedBox(height: fieldGap),
                  row2(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [lbl('Remarks'), tf(_remarks, 'Remarks')],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        lbl('Cheque Date'),
                        dateFld(_chequeDate, true),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Save Button ────────────────────────────────────────────────
            SizedBox(height: sh * 0.005),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _amountError ? null : () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.border,
                  disabledForegroundColor: AppColors.textMid,
                  padding: EdgeInsets.symmetric(vertical: btnPadV),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(btnRadius),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'SAVE',
                  style: TextStyle(
                    fontSize: fontBtn,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

            SizedBox(height: sh * 0.100),
          ],
        ),
      ),
    );
  }
}
