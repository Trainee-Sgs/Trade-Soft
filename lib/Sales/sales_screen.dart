import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
// GridItem model
// ─────────────────────────────────────────────
class GridItem {
  final String label;
  final String imagePath;
  final IconData icon;
  final String routeName;

  GridItem({
    required this.label,
    required this.imagePath,
    required this.icon,
    required this.routeName,
  });
}

// ─────────────────────────────────────────────
// BaseGridScreen
// ─────────────────────────────────────────────
class BaseGridScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData headerIcon;
  final List<GridItem> items;
  final ValueChanged<String> onItemTap;
  final String bannerPath;
  final int iconSize;

  const BaseGridScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.headerIcon,
    required this.items,
    required this.onItemTap,
    required this.bannerPath,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFE2E8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A4175),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Image header with top space + rounded corners
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12,0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 160,
                width: double.infinity,
                child: Image.asset(
                  bannerPath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // Bottom section
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  children: [
                    const SizedBox(height: 2),
                    // Header Card
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A4175),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF1A4175).withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  headerIcon,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subtitle,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Grid container
                        if (items.isNotEmpty)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: GridView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    childAspectRatio: 0.78,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 16,
                                  ),
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                return _buildGridItem(context, items[index]);
                              },
                            ),
                          ),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
            ),
          ],
        ),
      );
  }

  Widget _buildGridItem(BuildContext context, GridItem item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onItemTap(item.routeName),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE8F0FE),
                  border: Border.all(
                    color: const Color(0xFF1A4175),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A4175).withOpacity(0.1),
                      blurRadius: 8,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Image.asset(
                    item.imagePath,
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        item.icon,
                        color: const Color(0xFF1A4175),
                        size: 28,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SalesScreen
// ─────────────────────────────────────────────
class SalesScreen extends StatelessWidget {
  final ValueChanged<String> onNavigate;

  const SalesScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return BaseGridScreen(
      title: 'Sales',
      subtitle: 'Invoice raised. Trust built.',
      headerIcon: Icons.bar_chart,
      iconSize: 2,
      onItemTap: onNavigate,
      bannerPath: 'assets/images/sales_banner.jpeg',
      items: [
        GridItem(
          label: 'Sales Quotation',
          imagePath: 'assets/images/sales quotation.png',
          icon: Icons.request_quote_rounded,
          routeName: 'Sales Quotation',
        ),
        GridItem(
          label: 'Sales Order',
          imagePath: 'assets/images/sales order.png',
          icon: Icons.receipt_long_rounded,
          routeName: 'Sales Order',
        ),
        GridItem(
          label: 'Direct Delivery',
          imagePath: 'assets/images/sales delivery.png',
          icon: Icons.local_shipping_rounded,
          routeName: 'Sales Delivery',
        ),
        GridItem(
          label: 'Sales Invoice',
          imagePath: 'assets/images/sales invoice.png',
          icon: Icons.description_rounded,
          routeName: 'Sales Invoice',
        ),
        GridItem(
          label: 'Sales Return Invoice',
          imagePath: 'assets/images/sales invoice return.png',
          icon: Icons.assignment_return_rounded,
          routeName: 'Sales Return Invoice',
        ),
      ],
    );
  }
}
