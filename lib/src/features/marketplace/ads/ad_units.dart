class AdUnits {
  static const String androidBanner = 'ca-app-pub-5041738275497275/4916136555';
  static const String androidRewardedBoost =
      'ca-app-pub-5041738275497275/5003766469';
  static const String androidNativeInline =
      'ca-app-pub-5041738275497275/3952059155';

  // No real iOS ad units yet — these are Google's official public test IDs
  // (always serve test ads, safe to ship). Swap for real WA_*_iOS unit IDs
  // once they exist in AdMob; the previous values here were accidentally
  // copies of the Android unit IDs in the wrong ad format, which would have
  // silently failed to load on iOS (AdMob ad units are locked to one format).
  static const String iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String iosNativeInline =
      'ca-app-pub-3940256099942544/3986624511';
  static const String iosRewardedBoost =
      'ca-app-pub-3940256099942544/1712485313';
}
