import SwiftUI
import StoreKit

struct SettingsView:View {
    @EnvironmentObject var pro:AdFreeStore
    @EnvironmentObject var ads:Ads
    @EnvironmentObject var store:ProjectStore
    @AppStorage("adultContext") private var adult = false
    @AppStorage("allowAdvertising") private var advertising = false
    @State private var confirm = false
    var body:some View {
        Form {
            Section {
                HStack { BrandMark(size: 42); VStack(alignment:.leading){Text("Remove Ads").font(.headline); Text(pro.isAdFree ? "Ad-free active" : "Optional one-time upgrade").font(.subheadline).foregroundStyle(.secondary)} }
                Text("One purchase removes banner, interstitial and rewarded ads. Extra repair ideas remain available without watching ads. All core repair tools are free.")
                if !pro.isAdFree {
                    if let product = pro.product {
                        Button {
                            Task {await pro.buy(product)}
                        } label:{
                            HStack{
                                VStack(alignment:.leading){Text(product.displayName).font(.headline); Text("One-time purchase • No subscription").font(.caption).foregroundStyle(.secondary)}
                                Spacer()
                                Text(product.displayPrice).fontWeight(.semibold)
                            }
                        }.disabled(pro.busy).accessibilityIdentifier("removeAdsPurchase")
                    } else {
                        Button("Check availability") {Task{await pro.refresh()}}.disabled(pro.busy)
                    }
                }
                Button("Restore purchases"){Task{await pro.restore()}}.disabled(pro.busy)
                Link("Terms of use",destination:URL(string:"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                if !pro.status.isEmpty {Text(pro.status).font(.caption).foregroundStyle(.secondary)}
            }
            Section("Privacy & advertising") {
                Toggle("I am 18 or older",isOn:$adult).onChange(of:adult){ _, new in if !new {advertising = false} }
                Toggle("Allow non-personalized ads",isOn:$advertising).disabled(!adult || pro.isAdFree || !AdConfig.enabled)
                Text("Optional. If you don't enable ads, the repair tools still work. We don't ask for tracking permission or send your photos to ad providers. Ad providers process data to deliver and measure ads if you opt in.").font(.caption)
                if !AdConfig.enabled {Text("Ads are disabled in this build.").font(.caption).foregroundStyle(.secondary)}
                if adult && ads.requiresPrivacyOptions {Button("Ad privacy choices"){Task{await ads.privacyOptions()}}}
                if !ads.message.isEmpty {Text(ads.message).font(.caption)}
                NavigationLink("How your privacy works"){ScrollView{VStack(alignment:.leading,spacing:18){Text("Your sewing journal stays private.").font(.title2.bold());Text("MendSprout stores your photos, notes and progress locally on your device. They are excluded from app backups where possible. No login is required. When you tap Share, you choose where the image goes.");Text("On supported devices the optional AI selects a curated checklist step on-device. It does not interpret your photos. You can turn ads off at any time. StoreKit purchases use Apple's payment system. If ads are enabled, Google processes ad-related data according to its privacy policy.");Link("Google privacy policy",destination:URL(string:"https://policies.google.com/privacy")!);Link("Apple privacy policy",destination:URL(string:"https://www.apple.com/legal/privacy/")!)}.padding()}.navigationTitle("Privacy")}
                Link("MendSprout privacy policy",destination:URL(string:"https://symbol1995.github.io/mendsprout/privacy/")!)
                Button("Delete all projects and photos",role:.destructive){confirm = true}
            }
            Section("About") {
                Text("MendSprout • Version 1.0")
                Link("Support and help",destination:URL(string:"https://symbol1995.github.io/mendsprout/support/")!)
                Text("Guide intended for everyday garments. Check the care label and seek professional help for delicate, valuable or safety-critical items.").font(.caption)
            }
        }.navigationTitle("Settings").confirmationDialog("Permanently delete all projects?",isPresented:$confirm,titleVisibility:.visible){Button("Delete all",role:.destructive){store.clear()}}
    }
}
