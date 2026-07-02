import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

/// Banner ad widget matching the home screen card style.
///
/// Delegates to [AdServiceManager.instance.buildBannerAd] so the correct SDK
/// (AdMob overseas / Pangle in China) renders the actual ad widget.
class BannerAdWidget extends StatelessWidget {
  const BannerAdWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AdServiceManager.instance.buildBannerAd(
        adUnitId: AdConfig.bannerGame,
      ),
    );
  }
}
