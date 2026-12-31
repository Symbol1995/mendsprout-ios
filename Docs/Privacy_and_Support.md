# Privacy and support drafts — publish only after owner verifies facts
Developer: Khalid Ramze. Privacy: https://symbol1995.github.io/mendsprout/privacy/ ; Support: https://symbol1995.github.io/mendsprout/support/ . Verify public pages and contact before App Store submission.

MendSprout allows users to record garment repair projects. Photos selected in the photo picker or taken with the camera, garment choices, notes and progress are stored in the application's private local directory. Image input is re-encoded to remove original metadata. The application does not transmit this project data to a server. We do not request access to the entire photo library. Users may remove images or projects individually, delete all projects from Settings, or choose to share a result using the iOS share sheet. Deleting the application removes the local app data; we attempt to exclude its data folder from backups.

No account is required. On Apple Intelligence compatible devices with a supported language/region, a local language model may choose a curated checklist step based on user-confirmed text. It does not analyze photos. When unavailable the app uses an offline checklist fallback. It does not generate arbitrary repair instructions.

In production, once real advertising is authorized and enabled, if an adult user activates advertising in Settings and applicable consent is obtained, Google Mobile Ads and its UMP consent tool may process device/app information, approximate location inferred from IP, device identifiers, product/ad interactions, crash and performance diagnostics, and advertising-related data for delivery, fraud prevention and measurement. Requests are configured for non-personalized ads; publisher first-party ID and publisher personalization are disabled, the SDK coarse-location collection setting is off, and ad measurement initiation is delayed; UMP applies more-restrictive limited or technical ad delivery where applicable; the app does not request ATT and does not send its journaling data to ad providers. Non-personalized ads can still use storage or process data and IP-derived location when allowed; limited/technical delivery depends on the CMP choices and Google eligibility. Disabling ads is available independently. Users can change their ad settings in the app, and applicable consent options in Settings. Under-18 and unconfirmed users never enable ads. Review the [Google SDK disclosure guide](https://developers.google.com/admob/ios/privacy/data-disclosure) and actual version before submitting privacy labels.
Google privacy policy: https://policies.google.com/privacy
Apple Privacy: https://www.apple.com/legal/privacy/

Apple processes an optional one-time, non-consumable Remove Ads purchase through StoreKit. The app verifies the current purchase entitlement and does not receive payment details. The localized price is displayed before purchase, and users can restore the entitlement. No subscription or recurring payment. Paid users see no ads and extra ideas are available without watching an ad.

Contact: PLACEHOLDER verified developer support email.
Last updated: publish date. TestFlight and development builds do not request live ads. ProductionAdsEnabled remains false in source; an explicitly authorized release candidate workflow can enable the production gate after CMP, privacy, and consent checks.

## Support page draft
MendSprout support
- Choose Studio > Start a repair; optionally photograph the garment and confirm problem/fabric.
- Open My projects to check off steps and add an after photo. Finish all steps to create a completed project; both photos are required to share a before/after image.
- Photos do not automatically identify damage. AI on compatible hardware selects a curated checklist item; the offline assistant selects the next incomplete step.
- For delicate, valuable, protective or unfamiliar fabrics, seek a qualified repairer. Never work on a garment while wearing it. Keep tools away from children.
- Settings contains advertising control, privacy choices where applicable, Restore Purchases, and Delete all projects.
- Contact: PLACEHOLDER verified owner public support email.

Before submission: update policy to reflect live build, confirm ad SDK actual disclosure including data linked to identity and tracking status, publish policy/support URLs, review Apple guidelines, configure UMP consent messages and ad review. The local manifest does not substitute for Google's SDK manifest or App Store privacy answers.
