import 'package:flutter/material.dart';

/// Static privacy policy and terms of service screen.
/// Legal text is intentionally hardcoded in English as is standard practice
/// for compliance documents.
class LegalScreen extends StatelessWidget {
  final bool showTerms;
  const LegalScreen({super.key, this.showTerms = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(showTerms ? 'Terms of Service' : 'Privacy Policy'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1E293B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              showTerms ? 'Terms of Service' : 'Privacy Policy',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 16),
            if (showTerms) _termsContent() else _privacyContent(),
          ],
        ),
      ),
    );
  }

  Widget _privacyContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        _section(
          'Data Collection',
          'We collect minimal data required for app functionality: game progress, '
          'achievement data, and anonymous usage statistics. We do not collect '
          'personal information unless voluntarily provided (e.g., display name).',
        ),
        _section(
          'Data Usage',
          'Your data is used solely to provide and improve the app experience. '
          'Game progress is stored locally on your device. Anonymous analytics '
          'may be used to understand feature usage patterns.',
        ),
        _section(
          'Data Sharing',
          'We do not sell, trade, or share your personal data with third parties. '
          'Aggregated, anonymized data may be shared for research purposes.',
        ),
        _section(
          'Contact',
          'For privacy inquiries: support@attentionforge.app',
        ),
        const SizedBox(height: 24),
        const Text('Last updated: 2024-06-01',
          style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
      ],
    );
  }

  Widget _termsContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        _section(
          'Acceptance',
          'By using Attention Forge, you agree to these terms. If you do not agree, '
          'do not use the app.',
        ),
        _section(
          'Subscriptions',
          'Pro subscription: auto-renews unless cancelled 24 hours before renewal. '
          'Manage subscriptions in App Store settings. No refunds for partial periods.',
        ),
        _section(
          'User Conduct',
          'You agree not to abuse, reverse engineer, or disrupt the app or its services.',
        ),
        _section(
          'Limitation of Liability',
          'Attention Forge is provided "as is" without warranty. We are not liable '
          'for damages arising from app use.',
        ),
        const SizedBox(height: 24),
        const Text('Last updated: 2024-06-01',
          style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
      ],
    );
  }

  Widget _section(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
            style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)
            ),
          ),
          const SizedBox(height: 6),
          Text(body,
            style: const TextStyle(
              fontSize: 14, color: Color(0xFF475569), height: 1.6
            ),
          ),
        ],
      ),
    );
  }
}
