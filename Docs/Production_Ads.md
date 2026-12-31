# Verified AdMob app and unit configuration
These are public identifiers, not credentials. The app ID and all units belong to the same publisher.
- App: ca-app-pub-7744346422044001~5704446602
- Banner: ca-app-pub-7744346422044001/8375732629
- Interstitial: ca-app-pub-7744346422044001/6860159332
- Rewarded: ca-app-pub-7744346422044001/9779422989

ProductionAdsEnabled remains **false** in the repository. The owner-only App Store candidate workflow accepts an explicit enable_production_ads switch (default false). Set it only after confirming Google CMP messages, app-ads.txt/ownership, final privacy disclosures, consent flows, age controls and approved activation. Debug has Google's dedicated demo app/units in its plist and code. Release validates all four IDs, rejects sample IDs, requires a verified production AppTransaction receipt, requires adult self-confirmation/explicit local ad opt-in and no active Remove Ads entitlement, and refreshes UMP consent before initializing SDK or requesting ads. TestFlight is ad-free.

SDK initialization/advertising measurement is delayed; `gad_has_consent_for_cookies=0` is set before SDK start to restrict delivery to limited/technical ads when applicable; publisher first-party ID disabled; publisher privacy personalization disabled; coarse-location collection disabled; maximum content rating general. Requests send npa=1; UMP and Google apply more-restrictive consent signals including limited/technical ad delivery where eligible. No ATT prompt or IDFA authorization, no direct app analytics or local journal data sent into ads. Non-personalized does not imply data-free: IP address and contextual ad/SDK processing may still occur; verify exact SDK disclosure and settings at release.
- [Google targeting & privacy flags](https://developers.google.com/admob/ios/targeting)
- [Google consent and ad serving modes](https://developers.google.com/admob/ios/privacy/ad-serving-modes)
- [Google SDK data disclosure](https://developers.google.com/admob/ios/privacy/data-disclosure)
- [Google UMP integration](https://developers.google.com/admob/ios/privacy)

Production documentation: https://symbol1995.github.io/mendsprout/privacy/ , https://symbol1995.github.io/mendsprout/support/ . Final disclosures must accurately reflect the released product. 
