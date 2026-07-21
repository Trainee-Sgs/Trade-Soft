import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'Reports/margin_report.dart';
import 'Reports/customer_category_wise_sales.dart';
import 'Provider/purchase_order_provider.dart';
import 'Provider/sales_invoice_provider.dart';
import 'help_support.dart';
import 'Cash & banking/cheque_received.dart';
import 'Cash & banking/fund_transfer.dart';
import 'Cash & banking/balance.dart';
import 'Cash & banking/cheque_issue.dart';
import 'Transaction/credit_note.dart';
import 'Transaction/debit_note.dart';
import 'Transaction/receipt_transaction.dart';
import 'Splash/Splash_screen.dart';
import 'Master/ledger.dart';
import 'Master/product.dart';
import 'Master/batch_lot.dart';
import 'Master/sales_price.dart';
import 'Master/purchase_price.dart';
import 'Purchase/grn.dart';
import 'Purchase/purchase_order.dart';
import 'Purchase/purchase_invoice.dart';
import 'Purchase/purchase_return_invoice.dart';
import 'Sales/sales_quotation.dart';
import 'Sales/sales_delivery.dart';
import 'Sales/sales_invoice.dart';
import 'Sales/sales_return_invoice.dart';
import 'Reports/customer_statement.dart';
import 'Reports/ledger_statement.dart';
import 'Reports/customer_balance.dart';
import 'Reports/customer_balance_datewise.dart';
import 'Reports/customer_balance_detail.dart';
import 'Reports/customer_agewise.dart';
import 'Reports/supplier_balance.dart';
import 'Reports/supplier_statement.dart';
import 'Reports/bill_wise_sales_report.dart';
import 'Reports/reports_screen.dart';
import 'Reports/product_wise_sales.dart';
import 'Reports/datewise_sales.dart';
import 'Reports/datewise_purchase.dart';
import 'Reports/product_wise_purchase.dart';
import 'Reports/datewise_receipt.dart';
import 'Reports/datewise_payment.dart';
import 'Reports/customer_product_wise_sales.dart';
import 'Reports/customer_summary.dart';
import 'Reports/stock_status.dart';
import 'Reports/all_stock_status.dart';
import 'Reports/stock_book_itemwise.dart';
import 'Reports/stock_book_batchwise.dart';
import 'Reports/stock_book_batchwise_kg.dart';
import 'Reports/stock_batch_summary.dart';
import 'Reports/stock_summary.dart';
import 'Reports/stock_sales_valuation.dart';
import 'Reports/stock_purchase_valuation.dart';
import 'Reports/supplier_summary.dart';
import 'Reports/bill_wise_grn.dart';
import 'Reports/bill_wise_purchase.dart';
import 'Reports/gst_sales_report_itemwise.dart';
import 'Reports/gst_sales_report_taxwise.dart';
import 'Reports/gst_sales_report_billwise.dart';
import 'Reports/gst_sales_report_datewise.dart';
import 'Reports/gst_sales_report_categorywise.dart';
import 'Reports/gst_purchase_report_billwise.dart';
import 'Reports/gst_purchase_report_taxwise.dart';
import 'Reports/gst_purchase_report_datewise.dart';
import 'Reports/gst_sales_tcs_report.dart';
import 'Reports/gstr1_report.dart';
import 'Reports/gstr2_report.dart';
import 'Reports/gstr3b_report.dart';
import 'Reports/gstr3b_detail_report.dart';
import 'Reports/customerwise_receipt_report.dart';
import 'Reports/supplierwise_payment_report.dart';
import 'Reports/billwise_payment_report.dart';
import 'Reports/bill_wise_receipt_report.dart';
import 'Reports/taxwise_sales_return_report.dart';
import 'Reports/gst_sales_report_hsnwise.dart';
import 'Reports/gst_purchase_report_itemwise.dart';
import 'Reports/billwise_sales_return_report.dart';
import 'Reports/trial_balance.dart';
import 'Reports/balance_sheet.dart';
import 'Profile/profile.dart';


import 'app_drawer.dart';
import 'Dashboard/dashboard.dart';
import 'Sales/sales_order.dart';
import 'Sales/sales_screen.dart';
import 'Purchase/purchase_screen.dart';
import 'Transaction/payment.dart';
import 'Profile/language.dart';
import 'Provider/sales_order_provider.dart';
import 'Provider/sales_delivery_provider.dart';
import 'Provider/sales_quotation_provider.dart';
import 'Provider/sales_return_invoice_provider.dart';
import 'Provider/grn_provider.dart';
import 'Provider/purchase_invoice_provider.dart';
import 'Provider/opening_stock_provider.dart';
import 'Transaction/opening_stock.dart';
import 'Provider/version_update_provider.dart';
import 'Provider/token_validation_provider.dart';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  runApp(
    const RestartWidget(
      child: MyAppProviders(),
    ),
  );
}

class RestartWidget extends StatefulWidget {
  final Widget child;
  const RestartWidget({super.key, required this.child});

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_RestartWidgetState>()?.restartApp();
  }

  @override
  State<RestartWidget> createState() => _RestartWidgetState();
}

class _RestartWidgetState extends State<RestartWidget> {
  Key key = UniqueKey();

  void restartApp() {
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: key,
      child: widget.child,
    );
  }
}

class MyAppProviders extends StatelessWidget {
  const MyAppProviders({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaxTypeProvider()),
        ChangeNotifierProvider(create: (_) => SalesDeliveryProvider()),
        ChangeNotifierProvider(create: (_) => SalesQuotationProvider()),
        ChangeNotifierProvider(create: (_) => SalesInvoiceProvider()),
        ChangeNotifierProvider(create: (_) => SalesReturnInvoiceProvider()),
        ChangeNotifierProvider(create: (_) => GrnProvider()),
        ChangeNotifierProvider(create: (_) => PurchaseOrderProvider()),
        ChangeNotifierProvider(create: (_) => PurchaseInvoiceProvider()),
        ChangeNotifierProvider(create: (_) => FundTransferProvider()),
        ChangeNotifierProvider(create: (_) => PoListProvider()),
        ChangeNotifierProvider(create: (_) => OpeningStockProvider()),
        ChangeNotifierProvider(create: (_) => VersionUpdateProvider()),
        ChangeNotifierProvider(create: (_) => TokenValidationProvider()),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trade Soft',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: const Color(0xFFF0F4F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A4A7A),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// ─── Bottom Nav Tab Model ─────────────────────────────────────────────────────

class _BottomTab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String defaultPage;

  const _BottomTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.defaultPage,
  });
}

const _kBottomTabs = [
  _BottomTab(
    label: 'Home',
    icon: Icons.home,
    activeIcon: Icons.home,
    defaultPage: 'Dashboard',
  ),
  _BottomTab(
    label: 'Sales',
    icon: Icons.point_of_sale_outlined,
    activeIcon: Icons.point_of_sale_rounded,
    defaultPage: 'Sales',
  ),
  _BottomTab(
    label: 'Purchase',
    icon: Icons.shopping_cart_outlined,
    activeIcon: Icons.shopping_cart_rounded,
    defaultPage: 'Purchase',
  ),
  _BottomTab(
    label: 'Reports',
    icon: Icons.bar_chart_outlined,
    activeIcon: Icons.bar_chart_rounded,
    defaultPage: 'Reports',
  ),
  _BottomTab(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    defaultPage: 'Profile',
  ),
];

const _kBottomTabPages = {
  'Dashboard',
  'Sales',
  'Purchase',
  'Reports',
  'Profile',
};

const _kPageToTabIndex = {
  'Dashboard': 0,
  'Sales':     1,
  'Purchase':  2,
  'Reports':   3,
  'Profile':   4,
};

// ─── Main Scaffold ────────────────────────────────────────────────────────────

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  String _currentTabPage = 'Dashboard';
  String? _drawerPage;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TokenValidationProvider>().startAutoValidation(context);
      }
    });
  }

  String get _currentPage    => _drawerPage ?? _currentTabPage;
  bool   get _isDrawerPage   => _drawerPage != null;
  int    get _currentTabIndex => _kPageToTabIndex[_currentTabPage] ?? 0;

  void _navigate(String page) {
    Navigator.pop(context);
    setState(() {
      if (_kBottomTabPages.contains(page)) {
        _currentTabPage = page;
        _drawerPage     = null;
      } else {
        _drawerPage = page;
      }
    });
  }

  void _onBack() {
    setState(() {
      _drawerPage = null;
    });
  }

  void _onBottomTabTapped(int index) {
    setState(() {
      _currentTabPage = _kBottomTabs[index].defaultPage;
      _drawerPage     = null;
    });
  }

  Widget _buildPage(String page) {
    switch (page) {
    // ── Master ──────────────────────────────────────────────────────────────
      case 'Ledger':
        return const LedgerPage();
      case 'Product':                 return const ProductPage();
      case 'Batch & Lot':             return const BatchandlotPage();
      case 'Sales Price':             return const SalesPricePage();
      case 'Purchase Price':          return const PurchasePricePage();

    // ── Dashboard ───────────────────────────────────────────────────────────
      case 'Dashboard':               return const DashboardPage();

    // ── Sales ───────────────────────────────────────────────────────────────
      case 'Sales':
        return SalesScreen(
          onNavigate: (targetPage) {
            setState(() {
              _drawerPage = targetPage;
            });
          },
        );
      case 'Sales Quotation':         return const SalesQuotationPage();
      case 'Sales Order':             return const SalesOrderPage();
      case 'Sales Invoice':           return const SalesInvoicePage();
      case 'Sales Delivery':          return const SalesDeliveryPage();
      case 'Sales Return Invoice':    return const SalesReturnInvoicePage();

    // ── Purchase ────────────────────────────────────────────────────────────
      case 'Purchase':
        return PurchaseScreen(
          onNavigate: (targetPage) {
            setState(() {
              _drawerPage = targetPage;
            });
          },
        );
      case 'Purchase Order':          return const PurchaseOrderPage();
      case 'GRN':                     return const GrnPage();
      case 'Purchase Invoice':        return const PurchaseInvoicePage();
      case 'Purchase Return Invoice': return const PurchaseReturnInvoicePage();

    // ── Transaction ─────────────────────────────────────────────────────────
      case 'Receipt':                 return const ReceiptTransactionPage();
      case 'Payment':                 return const paymentPage();
      case 'Credit Note':             return const CreditNotePage();
      case 'Debit Note':              return const DebitNotePage();
      case 'Opening Stock':           return const OpeningStockPage();

    // ── Cash and Banking ────────────────────────────────────────────────────
      case 'Fund Transfer':           return const FundTransferPage();
      case 'Balance':                 return const CashBankBalancePage();
      case 'Cheque Issue':            return const ChequeIssuePage();
      case 'Cheque Received':         return const ChequeReceivedPage();

    // ── Settings ────────────────────────────────────────────────────────────
      case 'Notification':            return const _PlaceholderPage(title: 'Notification');
      case 'Languages':               return const LanguageSelectionScreen();
      case 'Privacy Policy':          return const _PlaceholderPage(title: 'Privacy Policy');
      case 'Help & Support':          return const HelpSupportPage();

    // ── Other ───────────────────────────────────────────────────────────────
      case 'Profile':                 return ProfilePage();

    // ── Reports ─────────────────────────────────────────────────────────────
      case 'Reports':
        return ReportsScreen(
          onNavigate: (targetPage) {
            setState(() {
              _drawerPage = targetPage;
            });
          },
        );
      case 'Customer Balance':        return const CustomerBalancePage();
      case 'Customer Balance Datewise': return CustomerBalanceDatewisePage(onBack: _onBack);
      case 'Customer Balance Detail': return CustomerBalanceDetailPage(onBack: _onBack);
      case 'Customer Agewise':        return CustomerAgewisePage(onBack: _onBack);
      case 'Supplier Balance':        return const SupplierBalancePage();
      case 'Supplier Statement':      return const SupplierStatementPage();
      case 'Customer Statement':      return CustomerStatementPage(onBack: _onBack);
      case 'Ledger Statement':        return const LedgerStatementPage();
      case 'Product Wise Sales':      return const ProductWiseSalesPage();
      case 'Datewise Sales Report':   return const DatewiseSalesPage();
      case 'Customer Product Wise Sales Report': return const CustomerProductWiseSalesPage();
      case 'Customer Summary':         return const CustomerSummaryPage();
      case 'Supplier Summary':         return const SupplierSummaryPage();
      case 'Margin Report':           return const MarginReportPage();
      case 'Customer Category Wise Sales': return const CustomerCategoryWiseSalesPage();
      case 'Bill-wise Sales Report': return const BillWiseSalesReportPage();
      case 'Bill-wise Purchase Reports': return const BillWisePurchasePage();
      case 'Datewise Purchase Report': return const DatewisePurchasePage();
      case 'Product Wise Purchase Reports': return const ProductWisePurchasePage();
      case 'Datewise Receipt Reports': return const DatewiseReceiptPage();
      case 'Datewise Payment Reports': return const DatewisePaymentPage();
      case 'Supplier wise Payment Reports': return const SupplierwisePaymentReportPage();
      case 'Billwise Payment Reports': return const BillwisePaymentReportPage();
      case 'Bill-wise Receipt Report':  return const BillWiseReceiptReportPage();
      case 'Taxwise Sales Return Report': return const TaxwiseSalesReturnReportPage();
      case 'GST Sales Report HSN wise':  return const GstSalesReportHsnWisePage();
      case 'GST Purchase Report Itemwise': return const GstPurchaseReportItemwisePage();
      case 'Bill wise Grn Reports':   return const BillWiseGrnPage();
      case 'Stock Status':            return const StockStatusPage();
      case 'All Stock Status':        return const AllStockStatusPage();
      case 'Stock Book Itemwise':     return const StockBookItemwisePage();
      case 'Stock Book Batchwise':    return const StockBookBatchwisePage();
      case 'Stock Book Batchwise(Kg)': return const StockBookBatchwiseKgPage();
      case 'Stock Batchwise Summary': return const StockBatchwiseSummaryPage();
      case 'Stock Summary':           return const StockSummaryPage();
      case 'Stock Sales Valuation':   return const StockSalesValuationPage();
      case 'Stock Purchase Valuation': return const StockPurchaseValuationPage();
      case 'GST Sales Reports Itemwise': return const GstSalesReportsItemwisePage();
      case 'GST Sales Reports Taxwise': return const GstSalesReportsTaxwisePage();
      case 'GST Sales Billwise Reports': return const GstSalesBillwiseReportsPage();
      case 'GST Sales Report Datewise': return const GstSalesDatewiseReportsPage();
      case 'GST Sales Report Categorywise': return const GstSalesCategorywiseReportsPage();
      case 'GST Purchase Report Billwise': return const GstPurchaseBillwiseReportsPage();
      case 'GST Purchase Report Taxwise': return const GstPurchaseTaxwiseReportsPage();
      case 'GST Purchase Report Datewise': return const GstPurchaseDatewiseReportsPage();
      case 'GST Sales TCS Report': return const GstSalesTcsReportPage();
      case 'GSTR-1 Report': return const Gstr1ReportPage();
      case 'GSTR-2 Report': return const Gstr2ReportPage();
      case 'GSTR-3B Report': return const Gstr3bReportPage();
      case 'GSTR-3B Detail': return const Gstr3bDetailReportPage();
      case 'Customer wise Receipt Reports': return const CustomerwiseReceiptReportPage();
      case 'Billwise Sales Return Report': return const BillwiseSalesReturnReportPage();
      case 'Trial Balance': return const TrialBalancePage();
      case 'Balance Sheet': return const BalanceSheetPage();

      default:                        return _PlaceholderPage(title: page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq         = MediaQuery.of(context);
    final sw         = mq.size.width;
    final fontAppBar = sw * 0.050;

    return PopScope(
      canPop: !_isDrawerPage,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isDrawerPage) _onBack();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: const Color(0xFFF0F4F8),
        extendBody: true,

        appBar: (_currentPage == 'Sales' ||
                _currentPage == 'Purchase' ||
                _currentPage == 'Dashboard' ||
                _currentPage == 'Customer Balance Datewise' ||
                _currentPage == 'Customer Balance Detail' ||
                _currentPage == 'Customer Agewise' ||
                _currentPage == 'Customer Statement')
            ? null
            : AppBar(
          leading: _isDrawerPage
              ? IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: sw * 0.052),
            onPressed: _onBack,
          )
              : IconButton(
            icon: Icon(Icons.menu_rounded, size: sw * 0.060),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: Text(
            _currentPage,
            style: TextStyle(
              fontFamily:    'Poppins',
              fontSize:      fontAppBar,
              fontWeight:    FontWeight.w600,
              color:         Colors.white,
              letterSpacing: 0.3,
            ),
          ),
          // actions: [
          //   if (_currentPage == 'Dashboard')
          //     IconButton(
          //       icon: Icon(Icons.notifications_none_rounded, size: sw * 0.060),
          //       onPressed: () {},
          //     ),
          // ],
        ),

        drawer: _isDrawerPage
            ? null
            : AppDrawer(currentPage: _currentPage, onNavigate: _navigate),

        body: _buildPage(_currentPage),

        bottomNavigationBar: _isDrawerPage
            ? null
            : _FloatingPillNavBar(
          currentIndex: _currentTabIndex,
          onTap:        _onBottomTabTapped,
        ),
      ),
    );
  }
}

// ─── Floating Pill Bottom Nav ─────────────────────────────────────────────────

class _FloatingPillNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloatingPillNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final mq        = MediaQuery.of(context);
    final sw        = mq.size.width;
    final sh        = mq.size.height;
    final bottomPad = mq.padding.bottom;

    final pillWidth    = sw * 0.94;
    final pillHeight   = sh * 0.078;
    final iconSize     = sw * 0.054;
    final fontNav      = sw * 0.021;
    final activeCircle = sw * 0.114;

    final wrapperHeight = pillHeight + bottomPad + 30.0;

    return SizedBox(
      height: wrapperHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: bottomPad + 14.0,
            left:   (sw - pillWidth) / 2,
            child: Container(
              width:  pillWidth,
              height: pillHeight,
              decoration: BoxDecoration(
                color:        const Color(0xFF1A4A7A),
                borderRadius: BorderRadius.circular(pillHeight / 2),
                boxShadow: [
                  BoxShadow(
                    color:        const Color(0xFF1A4A7A).withOpacity(0.40),
                    blurRadius:   20,
                    spreadRadius: 1,
                    offset:       const Offset(0, 6),
                  ),
                  BoxShadow(
                    color:      Colors.black.withOpacity(0.10),
                    blurRadius: 8,
                    offset:     const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_kBottomTabs.length, (i) {
                  final tab    = _kBottomTabs[i];
                  final active = i == currentIndex;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onTap(i);
                    },
                    child: SizedBox(
                      width: pillWidth / _kBottomTabs.length,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _AnimatedNavIcon(
                            active:       active,
                            activeCircle: activeCircle,
                            iconSize:     iconSize,
                            icon:         active ? tab.activeIcon : tab.icon,
                          ),
                          AnimatedCrossFade(
                            duration:    const Duration(milliseconds: 180),
                            firstChild:  const SizedBox.shrink(),
                            secondChild: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                tab.label,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize:   fontNav,
                                  fontWeight: FontWeight.w500,
                                  color:      Colors.white.withOpacity(0.70),
                                ),
                              ),
                            ),
                            crossFadeState: active
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Animated Nav Icon ────────────────────────────────────────────────────────

class _AnimatedNavIcon extends StatefulWidget {
  final bool active;
  final double activeCircle;
  final double iconSize;
  final IconData icon;

  const _AnimatedNavIcon({
    required this.active,
    required this.activeCircle,
    required this.iconSize,
    required this.icon,
  });

  @override
  State<_AnimatedNavIcon> createState() => _AnimatedNavIconState();
}

class _AnimatedNavIconState extends State<_AnimatedNavIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _sizeAnim;
  late Animation<double> _shadowAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _sizeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _shadowAnim = Tween<double>(begin: 0.0, end: 0.18).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    _opacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    if (widget.active) _ctrl.value = 1.0;
  }

  @override
  void didUpdateWidget(_AnimatedNavIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inactiveSize = widget.iconSize * 1.1;
    final activeSize   = widget.activeCircle;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final size        = inactiveSize + (activeSize - inactiveSize) * _sizeAnim.value;
        final shadowColor = Colors.black.withOpacity(_shadowAnim.value);
        final bgOpacity   = _opacityAnim.value;

        return Container(
          width:  size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(bgOpacity),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color:      shadowColor,
                blurRadius: 10,
                offset:     const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              widget.icon,
              size:  widget.iconSize,
              color: widget.active
                  ? const Color(0xFF1A4A7A)
                  : Colors.white.withOpacity(0.60),
            ),
          ),
        );
      },
    );
  }
}

// ─── Placeholder Page ─────────────────────────────────────────────────────────

class _PlaceholderPage extends StatelessWidget {
  final String title;
  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    final mq          = MediaQuery.of(context);
    final sw          = mq.size.width;
    final sh          = mq.size.height;
    final iconBoxSize = sw * 0.200;
    final iconSize    = sw * 0.095;
    final titleFont   = sw * 0.050;
    final subFont     = sw * 0.034;
    final radius      = sw * 0.050;

    IconData pageIcon  = Icons.construction_rounded;
    Color    pageColor = const Color(0xFF2B6CB0);

    switch (title) {
      case 'Payment':
        pageIcon  = Icons.payments_outlined;
        pageColor = const Color(0xFF28A745);
        break;
      case 'Credit Note':
        pageIcon  = Icons.note_add_rounded;
        pageColor = const Color(0xFF17A2B8);
        break;
      case 'Debit Note':
        pageIcon  = Icons.note_alt_outlined;
        pageColor = const Color(0xFFDC3545);
        break;
      case 'Customer Balance':
        pageIcon  = Icons.account_balance_wallet_rounded;
        pageColor = const Color(0xFF2B6CB0);
        break;
      case 'Customer Statement':
        pageIcon  = Icons.person_search_rounded;
        pageColor = const Color(0xFF6F42C1);
        break;
      case 'Product Wise Sales':
        pageIcon  = Icons.bar_chart_rounded;
        pageColor = const Color(0xFFFFC107);
        break;
      case 'Fund Transfer':
        pageIcon  = Icons.compare_arrows_rounded;
        pageColor = const Color(0xFF17A2B8);
        break;
      case 'Balance':
        pageIcon  = Icons.account_balance_wallet_rounded;
        pageColor = const Color(0xFF28A745);
        break;
      case 'Cheque Issue':
        pageIcon  = Icons.check_circle_outline_rounded;
        pageColor = const Color(0xFFDC3545);
        break;
      case 'Cheque Received':
        pageIcon  = Icons.check_circle_rounded;
        pageColor = const Color(0xFF2B6CB0);
        break;
      case 'Notification':
        pageIcon  = Icons.notifications_rounded;
        pageColor = const Color(0xFFFFC107);
        break;
      case 'Privacy Policy':
        pageIcon  = Icons.privacy_tip_rounded;
        pageColor = const Color(0xFF2B6CB0);
        break;
      case 'Help & Support':
        pageIcon  = Icons.help_rounded;
        pageColor = const Color(0xFF17A2B8);
        break;
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width:  iconBoxSize,
            height: iconBoxSize,
            decoration: BoxDecoration(
              color:        pageColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Icon(pageIcon, color: pageColor, size: iconSize),
          ),
          SizedBox(height: sh * 0.020),
          Text(
            title,
            style: TextStyle(
              fontSize:   titleFont,
              fontWeight: FontWeight.w700,
              color:      const Color(0xFF1A2E45),
            ),
          ),
          SizedBox(height: sh * 0.010),
          Text(
            'This section is under development',
            style: TextStyle(
              fontSize: subFont,
              color:    const Color(0xFF4A6380),
            ),
          ),
        ],
      ),
    );
  }
}