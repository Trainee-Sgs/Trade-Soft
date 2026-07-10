import 'package:flutter/material.dart';
import '../Sales/sales_screen.dart';

// ─────────────────────────────────────────────
// PurchaseScreen — reuses BaseGridScreen from sales_screen.dart
// ─────────────────────────────────────────────
class PurchaseScreen extends StatelessWidget {
  final ValueChanged<String> onNavigate;

  const PurchaseScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return BaseGridScreen(
      title: 'Purchase',
      subtitle: 'Manage orders, delivery & invoices',
      headerIcon: Icons.shopping_cart,
      onItemTap: onNavigate,
      bannerPath: 'assets/images/purchase_banner.jpeg',
      items: [
        GridItem(
          label: 'Purchase Order',
          imagePath: 'assets/images/purchase order.png',
          icon: Icons.shopping_cart_rounded,
          routeName: 'Purchase Order',
        ),
        GridItem(
          label: 'Purchase GRN',
          imagePath: 'assets/images/grn.png',
          icon: Icons.local_shipping_rounded,
          routeName: 'GRN',
        ),
        GridItem(
          label: 'Purchase Invoice',
          imagePath: 'assets/images/purchase invoice.png',
          icon: Icons.description_rounded,
          routeName: 'Purchase Invoice',
        ),
        GridItem(
          label: 'Purchase Return Invoice',
          imagePath: 'assets/images/purchase return invoice.png',
          icon: Icons.assignment_return_rounded,
          routeName: 'Purchase Return Invoice',
        ),
      ], iconSize: 20,
    );
  }
}
