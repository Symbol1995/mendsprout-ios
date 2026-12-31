# MendSprout: Clothing Repair
Original iPhone SwiftUI app for clothes repair and upcycling. iOS 17+, on-device checklist AI on compatible iOS 26+ devices. No cloud API keys or services. Created for Symbol1995; not submitted to Apple.

## Build
Install Xcode 26+ and XcodeGen. Run xcodegen generate, then open MendSprout.xcodeproj and build the MendSprout scheme. The Google Mobile Ads package includes UMP. To run tests use xcodebuild with an installed iPhone simulator destination or GitHub Actions > Validate iOS > Run workflow. The workflow does not access credentials or upload to App Store Connect. Tests include fabric referral, ad capping, round-trip storage, app launch and camera-optional repair creation. No Mac SDK available in this preparation environment: actual simulator build/unit/UI execution requires the CI run before further account submission.

## Release configuration
- Bundle ID com.symbol1995.mendsprout. Team and signing must be set through approved credentials.
- No production advertising by default. DEBUG uses Google's dedicated samples only; Release ads require verified production AppTransaction environment, ProductionAdsEnabled=true and the dedicated real app/banner/rewarded/interstitial IDs now configured in the Release section of project.yml. TestFlight stays ad-free in Release even when production is enabled. Never publish test ad units as production. Set up Google UMP privacy messages, app-ads.txt, ad content rating, no mediation until separately reviewed, and test with staging before enabling. Ad measurement initialization is delayed. Publisher personalization and first-party ID are disabled; the SDK coarse-location collection flag is off; all requests set npa=1 and defer to UMP for more restrictive consent-required modes. No ATT permission requested; do not enable cross-app tracking. Ads start only when a user confirms adult status, explicitly enables advertising, no verified Pro entitlement is present and fresh UMP consent permits requests. Interstitials occur only after a successful third completed project and at least twenty minutes since the last presentation, with the cap persisted. Debug uses the sample application ID in its processed plist; Release uses the real application ID but does not initialize ads in TestFlight or until the production switch is enabled.
- Product IDs com.symbol1995.mendsprout.pro.monthly and .pro.yearly. No subscription is fabricated; StoreKit fetches real product metadata. Configure approved products and subscription group in ASC only when ongoing value and terms approved. Restore Purchases and management links included.
- StoreKit test config is in Docs; select it in Xcode scheme Run > Options (local only; never bundle as production entitlement). 
- Privacy/support links: https://symbol1995.github.io/mendsprout/privacy/ and https://symbol1995.github.io/mendsprout/support/ . Verify these are live and match the actual shipped binary, and finalize app-data labels from Docs. Verify policy, SDK, signing and App Store screenshots. App is English currently; other locale drafts are not shipping translations.
- Do not submit to Apple review without Khalid's explicit approval.

## Structure
MendSprout: SwiftUI studio/project screens, camera/photo picker, repair catalog, private local project store, share card, on-device optional AI, consent-aware ads, StoreKit.
Tests: repair, safety, persistence and consent-policy tests.
UITests: actual app-entry smoke test and xcresult screenshot attachments.
Docs: original icon preview, market/ASO and privacy/support drafts, preflight checklist and StoreKit configuration.
