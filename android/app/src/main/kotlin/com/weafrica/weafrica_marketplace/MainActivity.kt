package com.weafrica.weafrica_marketplace

import android.content.Context
import android.view.LayoutInflater
import android.widget.TextView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "listTile",
            ListTileNativeAdFactory(this)
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(
            flutterEngine,
            "listTile"
        )
        super.cleanUpFlutterEngine(flutterEngine)
    }
}


class ListTileNativeAdFactory(
    private val context: Context
) : GoogleMobileAdsPlugin.NativeAdFactory {


    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?
    ): NativeAdView {


        val adView = LayoutInflater.from(context)
            .inflate(
                R.layout.native_ad_layout,
                null
            ) as NativeAdView


        val headlineView =
            adView.findViewById<TextView>(R.id.native_ad_headline)

        val bodyView =
            adView.findViewById<TextView>(R.id.native_ad_body)


        headlineView.text =
            nativeAd.headline ?: "Sponsored"


        bodyView.text =
            nativeAd.body ?: ""


        adView.headlineView = headlineView
        adView.bodyView = bodyView

        adView.setNativeAd(nativeAd)


        return adView
    }
}
