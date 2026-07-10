import 'package:flutter/material.dart';

class AppColors {
  static const purple = Color(0xFF6C3EE8);
  static const bg = Color(0xFFF0F4F8);
  static const white = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const textLight = Color(0xFFAABBCC);
  static const border = Color(0xFFE2E8F0);
  static const iconBg = Color(0xFFEEF2FF);
  static const iconColor = Color(0xFF5C6BC0);
  static const green = Color(0xFF22C55E);
  static const red = Color(0xFFEF4444);
}

class ChequeIssueRecord {
  final int receiptNo;
  final String date;
  final String name;
  final String remarks;
  final String depositDate;
  final double paidAmount;
  final String status;

  const ChequeIssueRecord({
    required this.receiptNo,
    required this.date,
    required this.name,
    required this.remarks,
    required this.depositDate,
    required this.paidAmount,
    required this.status,
  });
}

class ChequeIssuePage extends StatelessWidget {
  const ChequeIssuePage({super.key});

  static const List<ChequeIssueRecord> _records = [
    ChequeIssueRecord(
      receiptNo: 90,
      date: '23-07-2022',
      name: 'Bala Sankarr',
      remarks: '',
      depositDate: '23-07-2022',
      paidAmount: 6900,
      status: 'Received',
    ),
    ChequeIssueRecord(
      receiptNo: 89,
      date: '10-07-2022',
      name: 'Priya Rajan',
      remarks: 'Advance payment',
      depositDate: '15-07-2022',
      paidAmount: 15000,
      status: 'Pending',
    ),
    ChequeIssueRecord(
      receiptNo: 88,
      date: '01-06-2022',
      name: 'Karthik Selvam',
      remarks: 'Invoice settlement',
      depositDate: '05-06-2022',
      paidAmount: 8500,
      status: 'Cancelled',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView.separated(
        padding: EdgeInsets.symmetric(
          horizontal: sw * 0.040,
          vertical: sh * 0.018,
        ),
        itemCount: _records.length,
        separatorBuilder: (_, _) => SizedBox(height: sh * 0.016),
        itemBuilder: (_, i) => _ChequeCard(record: _records[i]),
      ),
    );
  }
}

class _ChequeCard extends StatelessWidget {
  final ChequeIssueRecord record;
  const _ChequeCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(sw * 0.034),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(sw * 0.032),
            child: Row(
              children: [
                Container(
                  width: sw * 0.110,
                  height: sw * 0.110,
                  decoration: BoxDecoration(
                    color: AppColors.iconBg,
                    borderRadius: BorderRadius.circular(sw * 0.026),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.iconColor,
                    size: sw * 0.058,
                  ),
                ),
                SizedBox(width: sw * 0.030),
                Expanded(
                  child: Text(
                    'Receipt No. ${record.receiptNo}',
                    style: TextStyle(
                      fontSize: sw * 0.042,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                _StatusBadge(status: record.status, sw: sw),
              ],
            ),
          ),

          Divider(height: 1, thickness: 1, color: AppColors.border),

          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.032,
              vertical: sh * 0.016,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Name',
                        value: record.name,
                        sw: sw,
                        sh: sh,
                        softWrap: true,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.calendar_month_rounded,
                        label: 'Date',
                        value: record.date,
                        sw: sw,
                        sh: sh,
                        alignRight: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: sh * 0.012),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.account_balance_rounded,
                        label: 'Deposit Date',
                        value: record.depositDate,
                        sw: sw,
                        sh: sh,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _FieldTile(
                        icon: Icons.savings_rounded,
                        label: 'Paid Amount',
                        value: '₹${record.paidAmount.toStringAsFixed(0)}',
                        valueColor: const Color(0xFF17A2B8),
                        sw: sw,
                        sh: sh,
                        alignRight: true,
                      ),
                    ),
                  ],
                ),

                if (record.remarks.isNotEmpty) ...[
                  SizedBox(height: sh * 0.014),
                  Divider(height: 1, color: AppColors.border),
                  SizedBox(height: sh * 0.012),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notes_rounded,
                        size: sw * 0.038,
                        color: AppColors.iconColor,
                      ),
                      SizedBox(width: sw * 0.020),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Remarks',
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                color: AppColors.textMid,
                              ),
                            ),
                            SizedBox(height: sh * 0.003),
                            Text(
                              record.remarks,
                              style: TextStyle(
                                fontSize: sw * 0.032,
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                SizedBox(height: sh * 0.004),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final double sw, sh;
  final bool alignRight;
  final bool softWrap;

  const _FieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sw,
    required this.sh,
    this.valueColor,
    this.alignRight = false,
    this.softWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: sw * 0.082,
          height: sw * 0.082,
          decoration: BoxDecoration(
            color: AppColors.iconBg,
            borderRadius: BorderRadius.circular(sw * 0.020),
          ),
          child: Icon(icon, color: AppColors.iconColor, size: sw * 0.042),
        ),
        SizedBox(width: sw * 0.022),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: sw * 0.026,
                  color: AppColors.textMid,
                ),
              ),
              SizedBox(height: sh * 0.003),
              Text(
                value,
                softWrap: softWrap,
                overflow: softWrap
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: sw * 0.034,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return alignRight
        ? Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [Flexible(child: content)],
          )
        : content;
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final double sw;
  const _StatusBadge({required this.status, required this.sw});

  Color get _bg {
    switch (status) {
      case 'Received':
        return const Color(0xFFD1FAE5);
      case 'Cancelled':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFFEF3C7);
    }
  }

  Color get _text {
    switch (status) {
      case 'Received':
        return const Color(0xFF065F46);
      case 'Cancelled':
        return const Color(0xFF991B1B);
      default:
        return const Color(0xFF92400E);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: sw * 0.030,
        vertical: sw * 0.014,
      ),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(sw * 0.040),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: sw * 0.028,
          fontWeight: FontWeight.w700,
          color: _text,
        ),
      ),
    );
  }
}
