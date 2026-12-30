import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:women_sos/providers/language_provider.dart';

class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentLang = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.tr('help_center', currentLang)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "How can we help you?",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "We're here to support you 24/7. Choose an option below to get assistance.",
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 30),
            _buildSupportOption(
              context,
              Icons.contact_support_rounded,
              "Contact Us",
              "Get in touch with our team for any queries.",
              Colors.blueAccent,
              onTap: () => _launchUri(
                context,
                Uri(scheme: 'tel', path: '112'),
                "Dialing National Emergency 112...",
              ),
            ),
            _buildSupportOption(
              context,
              Icons.question_answer_rounded,
              "FAQs",
              "Find quick answers to common questions below.",
              Colors.orangeAccent,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Scroll down to view Frequently Asked Questions."),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            _buildSupportOption(
              context,
              Icons.email_rounded,
              "Email Support",
              "Send us an email for detailed assistance.",
              Colors.teal,
              onTap: () => _launchUri(
                context,
                Uri(
                  scheme: 'mailto',
                  path: 'support@womensos.example.com',
                  queryParameters: {'subject': 'Women SOS App Support'},
                ),
                "No email client available on this device.",
              ),
            ),
            _buildSupportOption(
              context,
              Icons.phone_rounded,
              "Emergency Helpline",
              "Direct call to Women Helpline (1091).",
              Colors.redAccent,
              onTap: () => _launchUri(
                context,
                Uri(scheme: 'tel', path: '1091'),
                "Unable to open phone dialer for 1091.",
              ),
            ),
            const SizedBox(height: 30),
            Text(
              "Frequently Asked Questions",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 15),
            _buildFAQTile(
              context,
              "How does the SOS alert work?",
              "When you press the SOS button or shake your device, the app sends your live location to your trusted contacts via SMS and notifications.",
            ),
            _buildFAQTile(
              context,
              "Is my data safe?",
              "Yes, we use industry-standard encryption to protect your personal data and location information.",
            ),
            _buildFAQTile(
              context,
              "Can I add multiple guardians?",
              "Yes, you can add up to 5 trusted contacts in the 'Trusted Contacts' section.",
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _launchUri(
    BuildContext context,
    Uri uri,
    String fallbackMessage,
  ) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(fallbackMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildSupportOption(
    BuildContext context,
    IconData icon,
    String title,
    String desc,
    Color color, {
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          desc,
          style: TextStyle(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 18, color: Colors.grey),
        onTap: onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("$title selected"),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
      ),
    );
  }

  Widget _buildFAQTile(BuildContext context, String question, String answer) {
    final theme = Theme.of(context);
    return ExpansionTile(
      title: Text(
        question,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: theme.colorScheme.onSurface,
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            answer,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
