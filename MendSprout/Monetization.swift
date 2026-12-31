import SwiftUI
import StoreKit
import GoogleMobileAds
import UserMessagingPlatform

@MainActor final class AdFreeStore: ObservableObject {
    static let productID = "com.symbol1995.mendsprout.removeads"
    @Published private(set) var product: Product?
    @Published private(set) var isAdFree = false
    @Published private(set) var checkedEntitlement = false
    @Published private(set) var status = ""
    @Published private(set) var busy = false
    private var updates: Task<Void,Never>?
    private var checkEpoch = UUID()

    init() {
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard let self else { return }
                switch result {
                case .verified(let transaction) where transaction.productID == Self.productID:
                    // A verified purchase suppresses ads immediately; a verified refund removes the entitlement.
                    if transaction.productType == .nonConsumable {
                        self.isAdFree = transaction.revocationDate == nil && !transaction.isUpgraded
                    }
                    await self.check()
                    await transaction.finish()
                    self.status = self.isAdFree ? "Ad-free purchase verified." : "Ad-free entitlement updated."
                case .unverified(let transaction, _) where transaction.productID == Self.productID:
                    self.checkedEntitlement = false
                    self.status = "Couldn't verify the purchase. Restore purchases to try again."
                default: break
                }
            }
        }
    }
    deinit { updates?.cancel() }

    func check() async {
        let token = UUID(); checkEpoch = token
        var active = false
        var indeterminate = false
        for await result in StoreKit.Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction) where transaction.productID == Self.productID:
                if transaction.productType == .nonConsumable && transaction.revocationDate == nil && !transaction.isUpgraded { active = true }
            case .unverified(let transaction, _) where transaction.productID == Self.productID:
                indeterminate = true
            default: break
            }
        }
        guard checkEpoch == token else { return }
        isAdFree = active
        // Unverified data cannot grant the product, and must not lead to ads for an uncertain purchaser.
        checkedEntitlement = active || !indeterminate
    }

    func refresh() async {
        await check()
        do {
            product = try await Product.products(for:[Self.productID]).first { $0.id == Self.productID && $0.type == .nonConsumable }
            if product == nil { status = "The ad-free purchase is not currently available." }
            else if checkedEntitlement && !busy { status = "" }
        } catch { product = nil; status = "Couldn't load the ad-free purchase. Please try again later." }
    }

    func buy(_ item: Product) async {
        guard !busy, !isAdFree, item.id == Self.productID, item.type == .nonConsumable else { return }
        busy = true; defer { busy = false }
        do {
            switch try await item.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result, transaction.productID == Self.productID,
                   transaction.productType == .nonConsumable, transaction.revocationDate == nil, !transaction.isUpgraded {
                    isAdFree = true
                    await check(); await transaction.finish()
                    status = isAdFree ? "Ad-free purchase verified." : "Purchase recorded. Restore purchases if needed."
                } else { checkedEntitlement = false; status = "Couldn't verify the purchase. Restore purchases to try again." }
            case .pending: status = "Purchase pending approval."
            case .userCancelled: status = ""
            @unknown default: status = "Purchase not completed."
            }
        } catch { status = "Purchase unavailable. Please try again." }
    }

    func restore() async {
        guard !busy else {return}; busy = true; defer { busy = false }
        do {
            try await AppStore.sync(); await check()
            status = isAdFree ? "Ad-free purchase restored." : (checkedEntitlement ? "No ad-free purchase found." : "Couldn't verify the restored purchase.")
        } catch { status = "Couldn't restore purchases. Please try again." }
    }
}

enum AdConfig {
    static let samplePublisher = "ca-app-pub-3940256099942544"
    static let samples = ["GADApplicationIdentifier": samplePublisher+"~1458002511",
                          "GADBannerID": samplePublisher+"/2435281174",
                          "GADInterstitialID": samplePublisher+"/4411468910",
                          "GADRewardedID": samplePublisher+"/1712485313"]
    static func id(_ key:String)->String {
        #if DEBUG
        return samples[key] ?? ""
        #else
        return Bundle.main.object(forInfoDictionaryKey:key) as? String ?? ""
        #endif
    }
    static var enabled:Bool {
        #if DEBUG
        // Prevent requests if Debug plist's app ID was replaced by a real ID.
        return (Bundle.main.object(forInfoDictionaryKey:"GADApplicationIdentifier") as? String) == samples["GADApplicationIdentifier"]
        #elseif targetEnvironment(simulator)
        return false
        #else
        guard Bundle.main.object(forInfoDictionaryKey:"ProductionAdsEnabled") as? Bool == true else {return false}
        let app = id("GADApplicationIdentifier")
        guard valid(app,separator:"~"), !app.hasPrefix(samplePublisher) else {return false}
        let publisher = app.split(separator:"~").first.map(String.init) ?? ""
        return ["GADBannerID","GADInterstitialID","GADRewardedID"].allSatisfy{ valid(id($0),separator:"/") && id($0).hasPrefix(publisher+"/") && !id($0).hasPrefix(samplePublisher) } &&
            Set([id("GADBannerID"),id("GADInterstitialID"),id("GADRewardedID")]).count == 3
        #endif
    }
    static func valid(_ value:String,separator:String)->Bool {
        value.range(of:"^ca-app-pub-[0-9]{16}"+separator+"[0-9]{10}$",options:.regularExpression) != nil
    }
    static func request()->Request {
        let request = Request()
        let extras = Extras(); extras.additionalParameters = ["npa":"1"]
        request.register(extras)
        return request
    }
}

@MainActor final class Ads: NSObject, ObservableObject, FullScreenContentDelegate {
    @Published private(set) var ready = false
    @Published private(set) var requiresPrivacyOptions = false
    @Published private(set) var rewardAvailable = false
    @Published var message = ""
    private weak var purchases: AdFreeStore?
    private var eligible: Bool {
        guard let purchases else { return false }
        return AdConfig.enabled && purchases.checkedEntitlement && !purchases.isAdFree && !purchases.busy &&
            UserDefaults.standard.bool(forKey:"adultContext") && UserDefaults.standard.bool(forKey:"allowAdvertising")
    }
    var canDisplay: Bool { ready && allowed && eligible && ConsentInformation.shared.canRequestAds }
    private var epoch = UUID()
    private var initialized = false
    private var configuring = false
    private var allowed = false
    private var interstitial: InterstitialAd?
    private var rewarded: RewardedAd?
    private var playing = false
    private var lastInterstitial = UserDefaults.standard.object(forKey:"lastMendInterstitial") as? Date ?? Date()
    private var shownForCount = UserDefaults.standard.integer(forKey:"lastMendInterstitialCompletionCount")
    private var loadedAt = Date.distantPast
    func configure(purchases: AdFreeStore) async {
        self.purchases = purchases
        guard eligible, !ready, !configuring else {return}
        allowed = true
        configuring = true
        defer { configuring = false }
        let myEpoch = UUID(); epoch = myEpoch
        #if !DEBUG
        // Never request production ads from TestFlight, development or unverified receipt builds.
        guard let transaction = try? await AppTransaction.shared,
              case .verified(let verified) = transaction,
              verified.environment == .production else { return }
        #endif
        guard eligible, allowed, epoch == myEpoch, !Task.isCancelled else {return}
        let parameters = RequestParameters()
        let error = await withCheckedContinuation { (continuation: CheckedContinuation<Error?,Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with:parameters) { error in continuation.resume(returning:error) }
        }
        guard error == nil, eligible, allowed, epoch == myEpoch, !Task.isCancelled else {return}
        requiresPrivacyOptions = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        do { try await ConsentForm.loadAndPresentIfRequired(from:nil) }
        catch { message = "Ads unavailable. Enjoy your repair."; return }
        guard eligible, allowed, epoch == myEpoch,!Task.isCancelled else {return}
        requiresPrivacyOptions = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard ConsentInformation.shared.canRequestAds else {return}
        if !initialized {
            // No cookie/mobile-identifier storage consent is assumed; allow only limited/technical delivery.
            // The CMP's fresh consent signals still apply and may prevent ad delivery entirely.
            UserDefaults.standard.set(0, forKey:"gad_has_consent_for_cookies")
            MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
            MobileAds.shared.requestConfiguration.maxAdContentRating = .general
            MobileAds.shared.requestConfiguration.publisherPrivacyPersonalizationState = .disabled
            MobileAds.shared.requestConfiguration.coarseLocationCollectionEnabled = false
            await withCheckedContinuation { (continuation:CheckedContinuation<Void,Never>) in
                MobileAds.shared.start { _ in continuation.resume() }
            }
            initialized = true
        }
        guard eligible, allowed, epoch == myEpoch,!Task.isCancelled,ConsentInformation.shared.canRequestAds else {return}
        ready = true
        await preload()
    }
    func stop() { allowed = false; pauseAds() }
    private func pauseAds() { epoch = UUID(); ready = false; interstitial = nil; rewarded = nil; rewardAvailable = false }
    private func preload() async {
        guard canDisplay else {return}
        let myEpoch = epoch
        let newInterstitial = try? await InterstitialAd.load(with:AdConfig.id("GADInterstitialID"),request:AdConfig.request())
        guard canDisplay,epoch == myEpoch else {return}
        interstitial = newInterstitial
        newInterstitial?.fullScreenContentDelegate = self
        let newRewarded = try? await RewardedAd.load(with:AdConfig.id("GADRewardedID"),request:AdConfig.request())
        guard canDisplay,epoch == myEpoch else {return}
        rewarded = newRewarded
        newRewarded?.fullScreenContentDelegate = self
        rewardAvailable = rewarded != nil
        loadedAt = Date()
    }
    func privacyOptions() async {
        guard requiresPrivacyOptions, !configuring, !playing,
              UserDefaults.standard.bool(forKey:"adultContext") else {return}
        pauseAds()
        let myEpoch = epoch
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from:nil)
            // Do not re-enable ads if age, opt-in or the paid entitlement changed.
            guard eligible, allowed, epoch == myEpoch, let purchases else {return}
            await configure(purchases:purchases)
        } catch { message = "Privacy options could not be opened. Ads are off." }
    }
    func finished(count:Int) {
        guard canDisplay,!playing, count > shownForCount, AdPolicy.allowInterstitial(completedCount:count,elapsed:Date().timeIntervalSince(lastInterstitial)) else {return}
        guard Date().timeIntervalSince(loadedAt)<3500,let ad = interstitial else {Task{await preload()};return}
        shownForCount = count; UserDefaults.standard.set(count,forKey:"lastMendInterstitialCompletionCount"); lastInterstitial = Date(); UserDefaults.standard.set(lastInterstitial,forKey:"lastMendInterstitial"); playing = true; interstitial = nil
        ad.present(from:nil)
    }
    func reward(grant:@escaping ()->Void) {
        guard canDisplay,!playing,Date().timeIntervalSince(loadedAt)<3500,let ad = rewarded else {message = "Extra ideas are available without an ad today.";grant();Task{await preload()};return}
        playing = true; rewarded = nil; rewardAvailable = false
        ad.present(from:nil) { grant() }
    }
    func adDidDismissFullScreenContent(_ ad:FullScreenPresentingAd) {
        Task { @MainActor in playing = false; await preload() }
    }
    func ad(_ ad:FullScreenPresentingAd,didFailToPresentFullScreenContentWithError error:Error) {
        Task { @MainActor in playing = false; message = "Ad unavailable. Your repair can continue."; await preload() }
    }
}
struct AdBanner:UIViewRepresentable {
    @ObservedObject var ads: Ads
    func makeUIView(context:Context)->BannerView {
        let view = BannerView(adSize:AdSizeBanner)
        view.adUnitID = AdConfig.id("GADBannerID")
        if ads.canDisplay {view.load(AdConfig.request())}
        return view
    }
    func updateUIView(_ uiView:BannerView,context:Context){}
}
