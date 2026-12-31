# MendSprout: Clothing Repair
Original iPhone SwiftUI app for clothes repair and upcycling. iOS 17+, on-device checklist AI on compatible iOS 26+ devices. No cloud API keys or services. Created for Symbol1995; not submitted to Apple.

## Build
Install Xcode 26+ and XcodeGen. Run xcodegen generate, then open MendSprout.xcodeproj and build the MendSprout scheme. The Google Mobile Ads package includes UMP. To run tests use xcodebuild with an installed iPhone simulator destination or GitHub Actions > Validate iOS > Run workflow. The workflow does not access credentials or upload to App Store Connect. Tests include fabric referral, ad capping, round-trip storage, app launch and camera-optional repair creation. CI validates native simulator build, unit and UI tests and exports native screenshots; run again for each release change.

## Release configuration
- Bundle ID com.symbol1995.mendsprout. Team and signing must be set through approved credentials.
- No production advertising by default. DEBUG uses Google's dedicated samples only; Release ads require verified production AppTransaction environment, ProductionAdsEnabled=true and the dedicated real app/banner/rewarded/interstitial IDs now configured in the Release section of project.yml. TestFlight stays ad-free in Release even when production is enabled. Never publish test ad units as production. Set up Google UMP privacy messages, app-ads.txt, ad content rating, no mediation until separately reviewed, and test with staging before enabling. Ad measurement initialization is delayed. Publisher personalization and first-party ID are disabled; the SDK coarse-location collection flag is off; all requests set npa=1 and defer to UMP for more restrictive consent-required modes. No ATT permission requested; do not enable cross-app tracking. Ads start only when a user confirms adult status, explicitly enables advertising, no verified Remove Ads entitlement is present and fresh UMP consent permits requests. Interstitials occur only after a successful third completed project and at least twenty minutes since the last presentation, with the cap persisted. Debug uses the sample application ID in its processed plist; Release uses the real application ID but does not initialize ads in TestFlight or until the production switch is enabled.
- Product ID `com.symbol1995.mendsprout.removeads`: non-consumable, one-time ad-free upgrade, approved Germany base price €2.99. StoreKit fetches the actual localized price; no subscription. The full repair toolkit remains free, and ad-free purchasers see all extra ideas immediately. Restore Purchases and verified transaction updates are supported.
- StoreKit local test configuration is in Docs and attached only to test targets and Debug scheme. Unit tests cover purchase, recovered entitlement on new store, and refund; UI tests capture the actual paywall and localized price for review. Production archive must not contain the test config.
- Privacy/support links: https://symbol1995.github.io/mendsprout/privacy/ and https://symbol1995.github.io/mendsprout/support/ . Verify these are live and match the actual shipped binary, and finalize app-data labels from Docs. Verify policy, SDK, signing and App Store screenshots. App is English currently; other locale drafts are not shipping translations.
- Do not submit to Apple review without Khalid's explicit approval.

## Structure
MendSprout: SwiftUI studio/project screens, camera/photo picker, repair catalog, private local project store, share card, on-device optional AI, consent-aware ads, StoreKit.
Tests: repair, safety, persistence and consent-policy tests.
UITests: actual app-entry smoke test and xcresult screenshot attachments.
Docs: original icon preview, market/ASO and privacy/support drafts, preflight checklist and StoreKit configuration.

## App Store candidate upload
Use the manual owner-only **MendSprout App Store candidate** workflow, after approving the final privacy settings. Enter a strictly increasing unused build number for version 1.0, verifying the most recent uploaded build in App Store Connect. Select `enable_production_ads` only once final consent/disclosure checks are complete. This archives and uploads a normal App Store-eligible build, not an internal-only build, and never submits or releases it.
