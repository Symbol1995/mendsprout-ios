import SwiftUI
import UIKit

struct ProjectDetail: View {
    @EnvironmentObject var store: ProjectStore
    @EnvironmentObject var ads: Ads
    @EnvironmentObject var purchases: AdFreeStore
    @Environment(\.dismiss) var dismiss
    let id: UUID
    @State private var draft: RepairProject?
    @State private var focus: Int?
    @State private var aiUsed = false
    @State private var thinking = false
    @State private var unlocked = false
    @State private var shareImage: UIImage?
    @State private var showShare = false
    @State private var confirmDelete = false
    @State private var editDetails = false
    var body: some View {
        Group {
            if let project = draft {
                ScrollView {
                    VStack(alignment: .leading,spacing: 20) {
                        VStack(alignment: .leading,spacing: 10) {
                            Text(project.guide.name).font(.system(.largeTitle,design:.serif).weight(.semibold)).foregroundStyle(.white)
                            HStack { Label(project.guide.time,systemImage:"clock"); Spacer(); Label("Beginner",systemImage:"hands.sparkles") }.font(.subheadline).foregroundStyle(.white.opacity(0.85))
                            ProgressView(value: Double(project.checked.count),total:Double(project.guide.steps.count)).tint(Color.fern)
                            Text("\(project.checked.count) of \(project.guide.steps.count) steps").font(.caption).foregroundStyle(.white)
                        }.padding(22).background(Color.pine,in:RoundedRectangle(cornerRadius:24))
                        VStack(alignment:.leading,spacing:9) {
                            Label("Safety first",systemImage:"exclamationmark.shield").font(.headline).foregroundStyle(Color.clay)
                            Text(project.guide.caution).font(.subheadline)
                        }.paperCard()
                        VStack(alignment:.leading,spacing:8) {
                            Text("Gather your tools").font(.headline)
                            ForEach(project.guide.tools,id:\.self) { Text("•  " + $0).font(.subheadline) }
                        }.paperCard()
                        if !project.guide.referral {
                            VStack(alignment:.leading,spacing:10) {
                                Label(LocalAI.available ? "On-device AI focus" : "Offline checklist assistant",systemImage:"sparkles").font(.headline).foregroundStyle(Color.pine)
                                Text("Highlights a step from the curated guide; no photo is analysed by the AI.").font(.caption).foregroundStyle(.secondary)
                                Button(thinking ? "Finding a step…" : "Suggest my next step") {
                                    thinking = true
                                    Task { let result = await LocalAI.focus(for:project); focus = result.index; aiUsed = result.usedAI; thinking = false }
                                }.buttonStyle(.bordered).disabled(thinking)
                                if let focus, project.guide.steps.indices.contains(focus) {
                                    Text(aiUsed ? "AI selected step \(focus + 1)" : "Offline suggestion: step \(focus + 1)").font(.caption.bold()).foregroundStyle(Color.pine)
                                    Text(project.guide.steps[focus]).font(.subheadline)
                                }
                            }.paperCard()
                        }
                        Button { editDetails = true } label: { Label("Edit garment or problem",systemImage:"square.and.pencil") }.buttonStyle(.bordered)
                        Text("Step by step").font(.title2.bold())
                        ForEach(Array(project.guide.steps.enumerated()),id:\.offset) { index, step in
                            Button {
                                guard var copy = draft else { return }
                                if copy.checked.contains(index) { copy.checked.remove(index); copy.complete = false } else { copy.checked.insert(index) }
                                update(copy)
                            } label: {
                                HStack(alignment:.top,spacing:12) {
                                    Image(systemName:project.checked.contains(index) ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(project.checked.contains(index) ? Color.fern:Color.pine.opacity(0.45))
                                    VStack(alignment:.leading,spacing:5) { Text("STEP \(index+1)").font(.caption.weight(.bold)).foregroundStyle(Color.clay); Text(step).foregroundStyle(.primary).multilineTextAlignment(.leading).font(.body) }
                                }.paperCard()
                            }.buttonStyle(.plain).accessibilityAddTraits(project.checked.contains(index) ? .isSelected : [])
                        }
                        VStack(alignment:.leading,spacing:12) {
                            Text("Make it your own").font(.headline)
                            if let idea = project.guide.ideas.first { Text(idea).font(.subheadline) }
                            if unlocked || purchases.isAdFree {
                                ForEach(project.guide.ideas.dropFirst(),id:\.self) { Text("•  " + $0).font(.subheadline) }
                            } else if project.guide.ideas.count > 1 {
                                if ads.canDisplay {
                                    Button("Watch an optional ad for extra ideas") {
                                        ads.reward { unlocked = true }
                                    }.buttonStyle(.bordered)
                                } else {
                                    Button("See extra ideas") { unlocked = true }.buttonStyle(.bordered)
                                }
                                Text("Extra inspiration only. All repair steps are already available.").font(.caption).foregroundStyle(.secondary)
                            }
                        }.paperCard()
                        PhotoField(label:"Before photo",data:Binding(get:{ draft?.before },set:{ value in if var copy = draft { copy.before = value; update(copy) } }))
                        if !project.guide.referral {
                            PhotoField(label:"After photo",data:Binding(get:{ draft?.after },set:{ value in if var copy = draft { copy.after = value; update(copy) } }))
                            TextField("Add notes",text:Binding(get:{ draft?.notes ?? "" },set:{ value in if var copy = draft { copy.notes = value; update(copy) } }),axis:.vertical).textFieldStyle(.roundedBorder).lineLimit(3...6)
                            if project.complete {
                                Label("Repair finished!",systemImage:"checkmark.seal.fill").font(.title2.bold()).foregroundStyle(Color.pine)
                                if project.before != nil && project.after != nil {
                                    Button("Share my before & after") {
                                        let renderer = ImageRenderer(content: ShareCard(project:project).frame(width:540,height:640))
                                        renderer.scale = 2
                                        shareImage = renderer.uiImage
                                        showShare = shareImage != nil
                                    }.buttonStyle(PineButton())
                                } else { Text("Add both photos to create a share card.").font(.caption).foregroundStyle(.secondary) }
                            } else {
                                Button("Finish project") {
                                    var copy = project; copy.complete = true
                                    update(copy)
                                    if store.projects.contains(where:{ $0.id == copy.id && $0.complete }) && !purchases.isAdFree { ads.finished(count: store.projects.filter(\.complete).count) }
                                }.buttonStyle(PineButton()).disabled(project.checked.count != project.guide.steps.count).opacity(project.checked.count == project.guide.steps.count ? 1:0.5)
                            }
                        }
                        Button("Delete project",role:.destructive) { confirmDelete = true }.frame(maxWidth:.infinity)
                    }.padding(20)
                }.background(Color.paper).navigationTitle(project.title).navigationBarTitleDisplayMode(.inline)
            } else { ProgressView() }
        }
        .onAppear { draft = store.projects.first(where:{ $0.id == id }) }
        .sheet(isPresented:$showShare) { if let shareImage { ActivityShare(items:[shareImage]) } }
        .sheet(isPresented:$editDetails) {
            if let draft {
                NavigationStack {
                    EditRepair(project:draft) { updated in
                        update(updated); focus = nil; unlocked = false; editDetails = false
                    }
                }
            }
        }
        .confirmationDialog("Delete this project and its photos?",isPresented:$confirmDelete,titleVisibility:.visible) {
            Button("Delete",role:.destructive) { store.remove(id); if !store.projects.contains(where:{ $0.id == id }) { dismiss() } }
        }
    }
    private func update(_ project:RepairProject) { store.save(project); draft = store.projects.first(where:{ $0.id == id }) }
}
struct ShareCard: View {
    let project: RepairProject
    var body: some View {
        VStack(alignment:.leading,spacing:22){
            HStack(spacing: 9) {
                BrandMark(size: 32)
                Text("mendsprout").font(.system(size:24,weight:.bold,design:.serif))
            }
            Text("Mended, not replaced.").font(.system(size:45,weight:.semibold,design:.serif))
            HStack(spacing:12){ panel(project.before,"BEFORE"); panel(project.after,"AFTER") }
            Text(project.title).font(.system(size:22,weight:.semibold)).lineLimit(2)
            Text("A little mend. A new life.").font(.system(size:17))
        }.padding(30).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading).background(Color.paper).foregroundStyle(Color.pine)
    }
    func panel(_ data:Data?,_ label:String)->some View {
        VStack(alignment:.leading,spacing:8){
            if let data,let image = UIImage(data:data){ Image(uiImage:image).resizable().scaledToFill().frame(width:230,height:300).clipped().clipShape(RoundedRectangle(cornerRadius:16)) }
            Text(label).font(.system(size:14,weight:.bold)).tracking(2)
        }
    }
}
struct ActivityShare:UIViewControllerRepresentable {
    let items:[Any]
    func makeUIViewController(context:Context)->UIActivityViewController { UIActivityViewController(activityItems:items,applicationActivities:nil) }
    func updateUIViewController(_ uiViewController:UIActivityViewController,context:Context){}
}

struct EditRepair: View {
    @Environment(\.dismiss) private var dismiss
    @State var project: RepairProject
    let onSave: (RepairProject) -> Void
    var body: some View {
        Form {
            Section("Project details") {
                TextField("Title",text:$project.title)
                Picker("Garment",selection:$project.garment){ForEach(Garment.allCases){Text($0.rawValue).tag($0)}}
                Picker("Fabric",selection:$project.fabric){ForEach(Fabric.allCases){Text($0.rawValue).tag($0)}}
                Picker("Problem",selection:$project.problem){ForEach(Problem.allCases){Text($0.rawValue).tag($0)}}
                Text("Saving changes restarts the repair checklist. Your photos and notes stay.").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("Edit repair").toolbar {
            ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}}
            ToolbarItem(placement:.confirmationAction){Button("Save"){
                project.checked.removeAll(); project.complete = false
                if project.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {project.title = project.garment.rawValue}
                onSave(project)
            }}
        }
    }
}
