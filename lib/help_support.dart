import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  static const _faqList = [
    (
      q: 'How do I create a Sales Invoice?',
      a: 'Sales → Sales Invoice → Select Customer → Add Items → Save & Print.',
    ),
    (
      q: 'How to apply discount on a bill?',
      a: 'While adding items in the invoice, enter the discount percentage in the Discount field.',
    ),
    (
      q: 'How to record a customer payment?',
      a: 'Transaction → Receipt → Select Customer → Enter Amount → Save.',
    ),
    (
      q: 'Customer returned goods. What to do?',
      a: 'Sales → Return Invoice → Select original bill → Enter returned items → Save.',
    ),
    (
      q: 'How to print or share a bill?',
      a: 'Open any saved invoice → Tap Print / Share to send via WhatsApp or PDF.',
    ),
    (
      q: 'How to check pending customer payments?',
      a: 'Reports → Customer Balance → View all outstanding amounts.',
    ),
    (
      q: 'How to manage supplier bills?',
      a: 'Purchase → Purchase Invoice → Select Supplier → Enter items → Save.',
    ),
    (
      q: 'Stock not updating after billing?',
      a: 'Check Settings → Bulk Transaction Stock and ensure stock update is enabled.',
    ),
  ];

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Intro text ─────────────────────────────
          const Text(
            "We're here to help you every step of the way.\n"
            "Got questions, issues, or feedback?\n"
            "Find answers quickly or connect with our support team for personalized assistance.",
            style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
          ),

          const SizedBox(height: 20),

          // ── Reach Us ───────────────────────────────
          const Text(
            'Reach Us',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),

          _ContactCard(
            icon: Icons.phone_in_talk_outlined,
            iconColor: const Color(0xFF1E9FD8),
            title: 'Call Us',
            subtitle: '+91 84765 87489',
          ),
          const SizedBox(height: 10),
          _ContactCard(
            leading: Image.asset(
              'assets/images/whatsapp.png',
              width: 34,
              height: 34,
            ),
            title: 'WhatsApp Support',
            subtitle: '+91 98765 43210',
          ),
          const SizedBox(height: 10),
          _ContactCard(
            icon: Icons.mail_outline_rounded,
            iconColor: Colors.black87,
            title: 'Email Us',
            subtitle: 'support@tradesoft.in',
          ),
          const SizedBox(height: 10),
          _ContactCard(
            icon: Icons.access_time_rounded,
            iconColor: Colors.orange,
            title: 'Working Hours',
            subtitle: 'Mon – Sat, 9:00 AM – 6:00 PM IST',
          ),

          const SizedBox(height: 24),

          // ── FAQ ────────────────────────────────────
          const Text(
            'Common Billing Questions',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),

          ..._faqList.map((faq) => _FaqCard(question: faq.q, answer: faq.a)),

          const SizedBox(height: 24),

          const Center(
            child: Text(
              'We respond within 24 business hours.',
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Contact Card — screenshot style
// ─────────────────────────────────────────────
class _ContactCard extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ContactCard({
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            leading ?? Icon(icon, color: iconColor, size: 30),

            const SizedBox(width: 14),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  FAQ Card — expandable
// ─────────────────────────────────────────────
class _FaqCard extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqCard({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.only(left: 14, right: 14, bottom: 12),
        shape: const Border(),
        title: Text(
          question,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              answer,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
