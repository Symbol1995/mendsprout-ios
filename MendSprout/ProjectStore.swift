import Foundation
import Combine

@MainActor final class ProjectStore: ObservableObject {
    @Published private(set) var projects: [RepairProject] = []
    @Published var saveError: Bool = false
    let file: URL
    init(file: URL? = nil) {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MendSprout", isDirectory: true)
        self.file = file ?? directory.appendingPathComponent("projects.json")
        if let data = try? Data(contentsOf: self.file) {
            do { projects = try JSONDecoder().decode([RepairProject].self, from: data) }
            catch { saveError = true }
        }
    }
    func save(_ project: RepairProject) {
        var next = projects
        if let index = next.firstIndex(where: { $0.id == project.id }) { next[index] = project }
        else { next.insert(project, at: 0) }
        commit(next)
    }
    func remove(_ id: UUID) { commit(projects.filter { $0.id != id }) }
    func clear() { commit([]) }
    private func commit(_ updated: [RepairProject]) {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(updated)
            try data.write(to: file, options: [.atomic, .completeFileProtection])
            var url = file.deletingLastPathComponent()
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? url.setResourceValues(values)
            projects = updated
            saveError = false
        } catch { saveError = true }
    }
}
