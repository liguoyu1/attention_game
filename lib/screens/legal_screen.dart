import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';

/// Privacy policy and terms of service screen.
class LegalScreen extends StatelessWidget {
  final bool showTerms;
  const LegalScreen({super.key, this.showTerms = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(showTerms ? l.termsOfService : l.privacyPolicy),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              showTerms ? l.termsOfService : l.privacyPolicy,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 16),
            if (showTerms) _termsContent(l) else _privacyContent(l),
          ],
        ),
      ),
    );
  }

  Widget _privacyContent(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        _section(l.legalDataCollection, l.legalDataCollectionBody),
        _section(l.legalDataUsage, l.legalDataUsageBody),
        _section(l.legalDataSharing, l.legalDataSharingBody),
        _section(l.legalContact, l.legalContactBody),
        const SizedBox(height: 24),
        Text(l.legalLastUpdated,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _termsContent(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        _section(l.legalAcceptance, l.legalAcceptanceBody),
        _section(l.legalSubscriptionTerms, l.legalSubscriptionTermsBody),
        _section(l.legalUserConduct, l.legalUserConductBody),
        _section(l.legalLimitation, l.legalLimitationBody),
        const SizedBox(height: 24),
        Text(l.legalLastUpdated,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
              fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text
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
