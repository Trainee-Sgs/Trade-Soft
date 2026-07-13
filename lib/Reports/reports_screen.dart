import 'package:flutter/material.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  REPORTS SCREEN
// ══════════════════════════════════════════════════════════════════════════════

class _AppColors {
  static const primary = Color(0xFF0D2B4E);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg = Color(0xFFF4F6F9);
  static const textDark = Color(0xFF1A2E45);
  static const textMid = Color(0xFF6B7C93);
  static const border = Color(0xFFE2E8F0);
  static const itemBg = Color(0xFFF8FAFC);
  static const blueText = Color(0xFF3F51B5);
}

class ReportsScreen extends StatefulWidget {
  final void Function(String) onNavigate;

  const ReportsScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int? _expandedIndex;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    // The list of menus requested by the user
    final menuItems = [
      _ReportCategory(
        title: 'CUSTOMER REPORTS',
        subReports: [
          _SubReportItem(title: 'Customer Balance', isImplemented: true),
          _SubReportItem(title: 'Customer Balance Datewise', isImplemented: true),
          _SubReportItem(title: 'Customer Balance Detail', isImplemented: true),
          _SubReportItem(title: 'Customer Agewise', isImplemented: true),
          _SubReportItem(title: 'Customer Statement', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'SUPPLIER REPORTS',
        subReports: [
          _SubReportItem(title: 'Supplier Balance', isImplemented: true),
          _SubReportItem(title: 'Supplier Statement', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'LEDGER REPORTS',
        subReports: [
          _SubReportItem(title: 'Ledger Statement', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'SALES REPORTS',
        subReports: [
          _SubReportItem(title: 'Bill-wise Sales Report', isImplemented: true),
          _SubReportItem(title: 'Datewise Sales Report', isImplemented: true),
          _SubReportItem(title: 'Product Wise Sales', isImplemented: true),
          _SubReportItem(title: 'Customer Product Wise Sales Report', isImplemented: true),
          _SubReportItem(title: 'Customer Summary', isImplemented: true),
          _SubReportItem(title: 'Margin Report', isImplemented: true),
          _SubReportItem(title: 'Customer Category Wise Sales', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'PURCHASE REPORTS',
        subReports: [
          _SubReportItem(title: 'Bill-wise Purchase Reports', isImplemented: true),
          _SubReportItem(title: 'Datewise Purchase Report', isImplemented: true),
          _SubReportItem(title: 'Supplier Summary', isImplemented: true),
          _SubReportItem(title: 'Product Wise Purchase Reports', isImplemented: true),
          _SubReportItem(title: 'Bill wise Grn Reports', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'TRANSACTION REPORTS',
        subReports: [
          _SubReportItem(title: 'Daily Transactions', isImplemented: false),
          _SubReportItem(title: 'Customer wise Receipt Reports', isImplemented: true),
          _SubReportItem(title: 'Bill-wise Receipt Report', isImplemented: true),
          _SubReportItem(title: 'Datewise Receipt Reports', isImplemented: true),
          _SubReportItem(title: 'Datewise Payment Reports', isImplemented: true),
          _SubReportItem(title: 'Supplier wise Payment Reports', isImplemented: true),
          _SubReportItem(title: 'Billwise Payment Reports', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'GST REPORTS',
        subReports: [
          _SubReportItem(title: 'GST Sales Reports Itemwise', isImplemented: true),
          _SubReportItem(title: 'GST Sales Reports Taxwise', isImplemented: true),
          _SubReportItem(title: 'GST Sales Billwise Reports', isImplemented: true),
          _SubReportItem(title: 'GST Sales Report Datewise', isImplemented: true),
          _SubReportItem(title: 'GST Sales Report Categorywise', isImplemented: true),
          _SubReportItem(title: 'GST Sales Report HSN wise', isImplemented: true),
          _SubReportItem(title: 'GST Purchase Report Billwise', isImplemented: true),
          _SubReportItem(title: 'GST Purchase Report Taxwise', isImplemented: true),
          _SubReportItem(title: 'GST Purchase Report Datewise', isImplemented: true),
          _SubReportItem(title: 'GST Purchase Report Itemwise', isImplemented: true),
          _SubReportItem(title: 'GST Sales TCS Report', isImplemented: true),
          _SubReportItem(title: 'GSTR-1 Report', isImplemented: true),
          _SubReportItem(title: 'GSTR-2 Report', isImplemented: true),
          _SubReportItem(title: 'GSTR-3B Report', isImplemented: true),
          _SubReportItem(title: 'GSTR-3B Detail', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'STOCK REPORTS',
        subReports: [
          _SubReportItem(title: 'Stock Status', isImplemented: true),
          _SubReportItem(title: 'All Stock Status', isImplemented: true),
          _SubReportItem(title: 'Stock Book Itemwise', isImplemented: true),
          _SubReportItem(title: 'Stock Book Batchwise', isImplemented: true),
          _SubReportItem(title: 'Stock Book Batchwise(Kg)', isImplemented: true),
          _SubReportItem(title: 'Stock Batchwise Summary', isImplemented: true),
          _SubReportItem(title: 'Stock Summary', isImplemented: true),
          _SubReportItem(title: 'Stock Sales Valuation', isImplemented: true),
          _SubReportItem(title: 'Stock Purchase Valuation', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'GL REPORTS',
        subReports: [
          _SubReportItem(title: 'Trial Balance', isImplemented: true),
          _SubReportItem(title: 'Balance Sheet', isImplemented: true),
        ],
      ),
      _ReportCategory(
        title: 'SALES RETURN REPORT',
        subReports: [
          _SubReportItem(title: 'Billwise Sales Return Report', isImplemented: true),
          _SubReportItem(title: 'Taxwise Sales Return Report', isImplemented: true),
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [

            // ── Categories List ──
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                physics: const BouncingScrollPhysics(),
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final item = menuItems[index];
                  final isExpanded = _expandedIndex == index;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: _AppColors.itemBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _AppColors.border, width: 1),
                    ),
                    child: Column(
                      children: [
                        // Category Header
                        InkWell(
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? null : index;
                            });
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 18,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.settings_outlined,
                                  color: _AppColors.blueText,
                                  size: 18,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: const TextStyle(
                                      color: _AppColors.blueText,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: _AppColors.blueText,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Sub Reports (Accordion Content)
                        AnimatedCrossFade(
                          firstChild: const SizedBox.shrink(),
                          secondChild: Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              border: Border(
                                top: BorderSide(color: _AppColors.border, width: 1),
                              ),
                            ),
                            child: Column(
                              children: item.subReports.map((subItem) {
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 2,
                                  ),
                                  title: Text(
                                    subItem.title,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: subItem.isImplemented
                                          ? _AppColors.textDark
                                          : _AppColors.textMid.withOpacity(0.7),
                                      fontWeight: subItem.isImplemented
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  trailing: subItem.isImplemented
                                      ? const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 12,
                                          color: _AppColors.primaryLight,
                                        )
                                      : Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            'Coming Soon',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ),
                                  onTap: () {
                                    if (subItem.isImplemented) {
                                      widget.onNavigate(subItem.title);
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${subItem.title} is currently under development.',
                                          ),
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                                );
                              }).toList(),
                            ),
                          ),
                          crossFadeState: isExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          duration: const Duration(milliseconds: 200),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCategory {
  final String title;
  final List<_SubReportItem> subReports;

  const _ReportCategory({
    required this.title,
    required this.subReports,
  });
}

class _SubReportItem {
  final String title;
  final bool isImplemented;

  const _SubReportItem({
    required this.title,
    required this.isImplemented,
  });
}