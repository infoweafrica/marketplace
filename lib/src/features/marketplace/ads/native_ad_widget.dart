import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_units.dart';

/// In-feed native ad widget styled to match ProductCard dimensions and feel.
///
/// Placed between product sections to prevent banner blindness.
/// Uses Google AdMob NativeAd with medium template (ca. 160x190) matching
/// the horizontal product card slots on the homepage.
class MarketplaceNativeAd extends StatefulWidget {
  const MarketplaceNativeAd({super.key});

  @override
  State<MarketplaceNativeAd> createState() => _MarketplaceNativeAdState();
}

class _MarketplaceNativeAdState extends State<MarketplaceNativeAd> {
  NativeAd? _nativeAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) return;

    _nativeAd = NativeAd(
      factoryId: 'listTile',
      adUnitId: Platform.isIOS
          ? AdUnits.iosNativeInline
          : AdUnits.androidNativeInline,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _loaded = false);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox.shrink();
    if (!_loaded || _nativeAd == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        // Match ProductCard cardWidth (160) + padding
        width: 160,
        height: 190,
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: AdWidget(ad: _nativeAd!),
      ),
    );
  }
}