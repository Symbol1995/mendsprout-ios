import SwiftUI
import StoreKit

struct SettingsView:View {
    @EnvironmentObject var pro:ProStore
    @EnvironmentObject var ads:Ads
    @EnvironmentObject var store:ProjectStore
    @AppStorage("adultContext") private var adult = false
    @AppStorage("allowAdvertising") private var advertising = false
    @State private var confirm = false
    var body:some View {
        Form {
            Section {
                HStack { Image(systemName:"leaf.circle.fill").font(.largeTitle).foregroundStyle(Color.fern); VStack(alignment:.leading){Text("MendSprout Pro").font(.headline); Text(pro.isPro ? "Active" : "Optional upgrade").font(.subheadline).foregroundStyle(.secondary)} }
                Text("Ad-free studio and extra creative ideas. All core repair checklists are free.")
                if pro.products.isEmpty && !pro.isPro { Button("Check for available plans") {Task{await pro.refresh()}} }
                if !pro.isPro {
                    ForEach(pro.products,id:\.id) { product in
                        Button {
                            Task {await pro.buy(product)}
                        } label:{
                            HStack{
                                VStack(alignment:.leading){Text(product.displayName).font(.headline); Text(product.description).font(.caption).foregroundStyle(.secondary)}
                                Spacer()
                                Text(product.displayPrice + (product.subscription?.subscriptionPeriod.unit == .year ? " / year" : " / month")).fontWeight(.semibold)
                            }
                        }.disabled(pro.busy)
                    }
                    Text("Subscriptions renew automatically unless canceled. Manage or cancel in your Apple Account settings.").font(.caption).foregroundStyle(.secondary)
                }
                Button("Restore purchases"){Task{await pro.restore()}}.disabled(pro.busy)
                Link("Manage subscriptions",destination:URL(string:"https://apps.apple.com/account/subscriptions")!)
                Link("Terms of use",destination:URL(string:"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                if !pro.status.isEmpty {Text(pro.status).font(.caption).foregroundStyle(.secondary)}
            }
            Section("Privacy & advertising") {
                Toggle("I am 18 or older",isOn:$adult).onChange(of:adult){ _, new in if !new {advertising = false} }
                Toggle("Allow non-personalized ads",isOn:$advertising).disabled(!adult || pro.isPro || !AdConfig.enabled)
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
