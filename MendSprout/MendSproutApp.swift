import SwiftUI
import PhotosUI
import StoreKit

@main struct MendSproutApp: App {
    @StateObject private var store = ProjectStore()
    @StateObject private var purchases = AdFreeStore()
    @StateObject private var ads = Ads()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store).environmentObject(purchases).environmentObject(ads)
                .preferredColorScheme(.light).tint(.pine)
                .task { await purchases.refresh() }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: ProjectStore
    @EnvironmentObject var purchases: AdFreeStore
    @EnvironmentObject var ads: Ads
    @AppStorage("adultContext") private var adult = false
    @AppStorage("allowAdvertising") private var advertise = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = 0
    @State private var newRepair = false
    @State private var selectedProblem: Problem = .hole
    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack(alignment: .center) {
                            BrandMark(size: 32)
                            Text("mendsprout").font(.system(.title2, design: .serif).weight(.bold)).foregroundStyle(Color.pine)
                            Spacer()
                            Text("MAKE IT LAST").font(.caption2.weight(.semibold)).tracking(1).foregroundStyle(Color.pine.opacity(0.7))
                        }
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("A little mend.\nA new life.").font(.system(.largeTitle, design: .serif).weight(.semibold)).foregroundStyle(.white)
                                    Text("Make something good out of clothes you already own.").foregroundStyle(.white.opacity(0.8)).font(.subheadline)
                                }
                                Spacer(minLength: 0)
                                BrandMark(size: 92)
                                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.paper.opacity(0.65), lineWidth: 1.5))
                                    .rotationEffect(.degrees(-8))
                                    .shadow(color: .black.opacity(0.18), radius: 5, x: 2, y: 3)
                                    .accessibilityHidden(true)
                            }
                            Button { selectedProblem = .hole; newRepair = true } label: { Label("Start a repair", systemImage: "plus.circle.fill").font(.headline).frame(maxWidth: .infinity).padding(14).foregroundStyle(Color.pine).background(Color.paper, in: RoundedRectangle(cornerRadius: 14)) }
                        }.padding(22).background(Color.pine, in: RoundedRectangle(cornerRadius: 26))
                        HStack { Text("What needs fixing?").font(.title3.bold()); Spacer(); Text("GUIDES").font(.caption2.weight(.semibold)).tracking(1).foregroundStyle(.secondary) }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145),spacing: 12)], spacing: 12) {
                            ForEach(Problem.allCases) { problem in
                                Button { selectedProblem = problem; newRepair = true } label: {
                                    VStack(alignment: .leading, spacing: 12) {
                                        Image(systemName: problem.symbol).font(.title2).foregroundStyle(Color.clay).padding(10).background(Color.paper,in: RoundedRectangle(cornerRadius: 12))
                                        Text(problem.rawValue).font(.headline).foregroundStyle(Color.pine)
                                    }.paperCard()
                                }.buttonStyle(.plain)
                            }
                        }
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(store.projects.filter(\.complete).count) projects finished").font(.headline)
                                Text("Your small wins add up.").font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.seal.fill").font(.largeTitle).foregroundStyle(Color.fern)
                        }.paperCard()
                    }.padding(20)
                }.background(Color.paper).navigationBarHidden(true)
            }.tabItem { Label("Studio", systemImage: "tshirt") }.tag(0)
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        if store.projects.isEmpty {
                            ContentUnavailableView("No projects yet", systemImage: "book.closed", description: Text("Start a repair to create your private journal."))
                            Button("Start a repair") { newRepair = true }.buttonStyle(PineButton())
                        }
                        ForEach(store.projects) { project in
                            NavigationLink {
                                ProjectDetail(id: project.id)
                            } label: {
                                HStack(spacing: 14) {
                                    if let data = project.before, let image = UIImage(data: data) {
                                        Image(uiImage: image).resizable().scaledToFill().frame(width: 68,height: 76).clipped().clipShape(RoundedRectangle(cornerRadius: 13))
                                    } else {
                                        Image(systemName: project.problem.symbol).font(.title).foregroundStyle(Color.fern).frame(width: 68,height: 76).background(Color.paper, in: RoundedRectangle(cornerRadius: 13))
                                    }
                                    VStack(alignment: .leading, spacing: 5) { Text(project.title).font(.headline); Text(project.complete ? "Finished" : project.guide.time).font(.subheadline).foregroundStyle(.secondary); ProgressView(value: Double(project.checked.count), total: Double(max(1,project.guide.steps.count))) }
                                    Spacer(); Image(systemName: "chevron.right").foregroundStyle(.secondary).font(.caption)
                                }.paperCard()
                            }.buttonStyle(.plain)
                        }
                        if ads.canDisplay && !purchases.isAdFree {
                            VStack(spacing: 5) { Text("Advertisement").font(.caption2).foregroundStyle(.secondary); AdBanner(ads:ads).frame(width: 320,height: 50) }.padding(.vertical, 16)
                        }
                    }.padding(20)
                }.background(Color.paper).navigationTitle("My projects").toolbar { ToolbarItem(placement: .primaryAction) { Button { newRepair = true } label: { Image(systemName: "plus") }.accessibilityLabel("New repair") } }
            }.tabItem { Label("Projects",systemImage: "book") }.tag(1)
            NavigationStack { SettingsView() }.tabItem { Label("Settings",systemImage: "gearshape") }.tag(2)
        }
        .sheet(isPresented: $newRepair) {
            NavigationStack {
                NewProject(problem: selectedProblem) { project in
                    store.save(project); newRepair = false; tab = 1
                }
            }
        }
        .alert("Couldn't save changes",isPresented: $store.saveError) { Button("OK",role: .cancel) {} } message: { Text("Check your available storage. Existing files were not replaced if the save failed.") }
        .onChange(of:scenePhase) { _, phase in
            if phase == .active { Task { await purchases.check() } }
        }
        .task(id: "\(adult)-\(advertise)-\(purchases.isAdFree)-\(purchases.checkedEntitlement)-\(purchases.busy)") {
            if adult && advertise && purchases.checkedEntitlement && !purchases.isAdFree && !purchases.busy { await ads.configure(purchases:purchases) } else { ads.stop() }
        }
    }
}

struct NewProject: View {
    @Environment(\.dismiss) var dismiss
    @State private var garment: Garment = .jeans
    @State private var fabric: Fabric = .woven
    @State var problem: Problem
    @State private var title = ""
    @State private var notes = ""
    @State private var photo: Data?
    var onSave: (RepairProject) -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 18) {
                Text("Let's see what we can save.").font(.system(.largeTitle, design: .serif).weight(.semibold)).foregroundStyle(Color.pine)
                PhotoField(label: "Before photo", data: $photo)
                VStack(alignment: .leading,spacing: 15) {
                    Text("Confirm the details").font(.headline)
                    Text("The photo is your private reference. Choose the damage and fabric yourself.").font(.subheadline).foregroundStyle(.secondary)
                    Picker("Garment",selection: $garment) { ForEach(Garment.allCases) { Text($0.rawValue).tag($0) } }
                    Picker("Fabric",selection: $fabric) { ForEach(Fabric.allCases) { Text($0.rawValue).tag($0) } }
                    Picker("Problem",selection: $problem) { ForEach(Problem.allCases) { Text($0.rawValue).tag($0) } }
                    TextField("Project title (optional)",text: $title).textFieldStyle(.roundedBorder)
                    TextField("Your notes (optional)",text: $notes,axis: .vertical).textFieldStyle(.roundedBorder).lineLimit(3...5)
                }.paperCard()
                Button("Create repair plan") {
                    let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    onSave(RepairProject(title: cleaned.isEmpty ? "\(garment.rawValue) • \(problem.rawValue)" : cleaned,garment: garment,fabric: fabric,problem: problem,notes: notes,before: photo))
                }.buttonStyle(PineButton())
            }.padding(20)
        }.background(Color.paper).navigationTitle("New project").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
    }
}

struct PhotoField: View {
    let label: LocalizedStringKey
    @Binding var data: Data?
    @State private var selection: PhotosPickerItem?
    @State private var camera = false
    @State private var loadingFailed = false
    var body: some View {
        VStack(alignment: .leading,spacing: 12) {
            Text(label).font(.headline)
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 240).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera.viewfinder").font(.system(size: 42,weight: .light)).foregroundStyle(Color.fern)
                    Text("Optional · stays on this device").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity,minHeight: 115).background(Color.paper,in: RoundedRectangle(cornerRadius: 16))
            }
            HStack {
                PhotosPicker(selection: $selection, matching: .images) { Label("Choose photo",systemImage:"photo") }
                Spacer()
                if UIImagePickerController.isSourceTypeAvailable(.camera) { Button { camera = true } label: { Label("Camera",systemImage:"camera") } }
                if data != nil { Button(role: .destructive) { data = nil; selection = nil } label: { Image(systemName: "trash") }.accessibilityLabel("Remove photo") }
            }.font(.subheadline)
            if loadingFailed { Text("Couldn't load photo. Choose another image.").font(.caption).foregroundStyle(.red) }
        }.paperCard()
        .task(id: selection) {
            guard let selection else { return }
            if let raw = try? await selection.loadTransferable(type: Data.self),let image = UIImage(data: raw),let compressed = compressedImage(image) { data = compressed; loadingFailed = false } else { loadingFailed = true }
        }
        .sheet(isPresented: $camera) { CameraView { image in data = compressedImage(image); camera = false }.ignoresSafeArea() }
    }
}
struct CameraView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    var onImage: (UIImage) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController(); picker.sourceType = .camera; picker.delegate = context.coordinator; return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(parent:self) }
    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        var parent: CameraView
        init(parent:CameraView) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey:Any]) { if let image = info[.originalImage] as? UIImage { parent.onImage(image) }; parent.dismiss() }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
