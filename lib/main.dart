import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'firebase_options.dart';
import 'src/app.dart';
import 'src/core/storage/hive_boxes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await HiveBoxes.initialize();
  if (!kIsWeb) {
    // Must resolve (show if required, or skip if not) before any ad widget
    // gets a chance to call BannerAd/NativeAd/RewardedAd.load() — otherwise
    // ads would be requested with no GDPR/UK consent decision at all.
    await _requestAdConsent();
    await MobileAds.instance.initialize();
  }

  runApp(
    const ProviderScope(
      child: WeAfricaApp(),
    ),
  );
}

Future<void> _requestAdConsent() async {
  final completer = Completer<void>();

  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () {
      ConsentForm.loadAndShowConsentFormIfRequired((formError) {
        if (!completer.isCompleted) completer.complete();
      });
    },
    (FormError error) {
      if (!completer.isCompleted) completer.complete();
    },
  );

  // Don't let a slow or unreachable consent server hang app startup —
  // ads simply won't request personalized data if this never resolves.
  await completer.future.timeout(const Duration(seconds: 10), onTimeout: () {});
}
