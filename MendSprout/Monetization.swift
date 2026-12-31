import SwiftUI
import StoreKit
import GoogleMobileAds
import UserMessagingPlatform

@MainActor final class ProStore: ObservableObject {
    static let ids = ["com.symbol1995.mendsprout.pro.monthly","com.symbol1995.mendsprout.pro.yearly"]
    @Published private(set) var products:[Product] = []
    @Published private(set) var isPro = false
    @Published private(set) var checkedEntitlement = false
    @Published var status = ""
    @Published var busy = false
    private var updates: Task<Void,Never>?
    init() {
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                if case .verified(let transaction) = result, Self.ids.contains(transaction.productID) {
                    await self?.check()
                    await transaction.finish()
                }
            }
        }
    }
    deinit { updates?.cancel() }
    func check() async {
        var active = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let item) = result, Self.ids.contains(item.productID), item.revocationDate == nil, !item.isUpgraded, item.expirationDate.map({$0 > Date()}) ?? true { active = true }
        }
        isPro = active; checkedEntitlement = true
    }
    func refresh() async {
        await check()
        do {
            products = try await Product.products(for:Self.ids).sorted { $0.price < $1.price }
            if products.isEmpty { status = "Plans are not currently available." }
        } catch { status = "Couldn't load plans. Please try again later." }
    }
    func buy(_ product:Product) async {
        guard !busy else {return}; busy = true; defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await check(); await transaction.finish(); status = "Purchase verified."
                } else { status = "Couldn't verify the purchase." }
            case .pending: status = "Purchase pending."
            case .userCancelled: status = ""
            @unknown default: status = "Purchase not completed."
            }
        } catch { status = "Purchase unavailable. Please try again." }
    }
    func restore() async {
        guard !busy else {return}; busy = true; defer { busy = false }
        do { try await AppStore.sync(); await check(); status = isPro ? "Pro restored." : "No active Pro subscription found." }
        catch { status = "Couldn't restore purchases." }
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
    func configure() async {
        guard AdConfig.enabled,
              UserDefaults.standard.bool(forKey:"adultContext"),
              UserDefaults.standard.bool(forKey:"allowAdvertising"),
              !ready, !configuring else {return}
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
        guard allowed, epoch == myEpoch, !Task.isCancelled else {return}
        let parameters = RequestParameters()
        let error = await withCheckedContinuation { (continuation: CheckedContinuation<Error?,Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with:parameters) { error in continuation.resume(returning:error) }
        }
        guard error == nil, allowed, epoch == myEpoch, !Task.isCancelled else {return}
        requiresPrivacyOptions = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        do { try await ConsentForm.loadAndPresentIfRequired(from:nil) }
        catch { message = "Ads unavailable. Enjoy your repair."; return }
        guard allowed, epoch == myEpoch,!Task.isCancelled else {return}
        requiresPrivacyOptions = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard ConsentInformation.shared.canRequestAds else {return}
        if !initialized {
            MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
            MobileAds.shared.requestConfiguration.maxAdContentRating = .general
            MobileAds.shared.requestConfiguration.publisherPrivacyPersonalizationState = .disabled
            MobileAds.shared.requestConfiguration.coarseLocationCollectionEnabled = false
            await withCheckedContinuation { (continuation:CheckedContinuation<Void,Never>) in
                MobileAds.shared.start { _ in continuation.resume() }
            }
            initialized = true
        }
        guard allowed, epoch == myEpoch,!Task.isCancelled,ConsentInformation.shared.canRequestAds else {return}
        ready = true
        await preload()
    }
    func stop() { allowed = false; pauseAds() }
    private func pauseAds() { epoch = UUID(); ready = false; interstitial = nil; rewarded = nil; rewardAvailable = false }
    private func preload() async {
        guard allowed,ready,ConsentInformation.shared.canRequestAds else {return}
        let myEpoch = epoch
        let newInterstitial = try? await InterstitialAd.load(with:AdConfig.id("GADInterstitialID"),request:AdConfig.request())
        guard ready,epoch == myEpoch else {return}
        interstitial = newInterstitial
        newInterstitial?.fullScreenContentDelegate = self
        let newRewarded = try? await RewardedAd.load(with:AdConfig.id("GADRewardedID"),request:AdConfig.request())
        guard ready,epoch == myEpoch else {return}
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
            // Do not re-enable requests if advertising, age, or Pro status changed.
            guard allowed, epoch == myEpoch,
                  UserDefaults.standard.bool(forKey:"adultContext"),
                  UserDefaults.standard.bool(forKey:"allowAdvertising") else {return}
            await configure()
        } catch { message = "Privacy options could not be opened. Ads are off." }
    }
    func finished(count:Int) {
        guard ready,!playing,ConsentInformation.shared.canRequestAds, count > shownForCount, AdPolicy.allowInterstitial(completedCount:count,elapsed:Date().timeIntervalSince(lastInterstitial)) else {return}
        guard Date().timeIntervalSince(loadedAt)<3500,let ad = interstitial else {Task{await preload()};return}
        shownForCount = count; UserDefaults.standard.set(count,forKey:"lastMendInterstitialCompletionCount"); lastInterstitial = Date(); UserDefaults.standard.set(lastInterstitial,forKey:"lastMendInterstitial"); playing = true; interstitial = nil
        ad.present(from:nil)
    }
    func reward(grant:@escaping ()->Void) {
        guard ready,!playing,ConsentInformation.shared.canRequestAds,Date().timeIntervalSince(loadedAt)<3500,let ad = rewarded else {message = "Extra ideas are available without an ad today.";grant();Task{await preload()};return}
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
    func makeUIView(context:Context)->BannerView {
        let view = BannerView(adSize:AdSizeBanner)
        view.adUnitID = AdConfig.id("GADBannerID")
        if AdConfig.enabled && ConsentInformation.shared.canRequestAds {view.load(AdConfig.request())}
        return view
    }
    func updateUIView(_ uiView:BannerView,context:Context){}
}
