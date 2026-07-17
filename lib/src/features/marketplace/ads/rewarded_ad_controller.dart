import 'dart:io';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_units.dart';

/// Loads and shows the "Boost" rewarded ad. The reward callback only fires
/// if AdMob confirms the user actually watched to completion.
class RewardedAdController {
  static String get _adUnitId =>
      Platform.isIOS ? AdUnits.iosRewardedBoost : AdUnits.androidRewardedBoost;

  static void showForReward({
    required void Function() onRewardEarned,
    required void Function(String message) onFailed,
  }) {
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              onFailed('Ad failed to show. Please try again.');
            },
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
          );
          ad.show(
            onUserEarnedReward: (ad, reward) => onRewardEarned(),
          );
        },
        onAdFailedToLoad: (error) {
          onFailed('No ad available right now. Please try again later.');
        },
      ),
    );
  }
}
