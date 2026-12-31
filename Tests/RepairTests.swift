import XCTest
@testable import MendSprout

final class RepairTests:XCTestCase {
    func testEveryCombinationProvidesSafeNonemptyGuide() {
        for problem in Problem.allCases { for fabric in Fabric.allCases {
            let guide = RepairCatalog.guide(problem,fabric:fabric)
            XCTAssertFalse(guide.name.isEmpty)
            XCTAssertGreaterThanOrEqual(guide.steps.count,3)
            XCTAssertFalse(guide.caution.isEmpty)
            XCTAssertFalse(guide.tools.isEmpty)
        }}
    }
    func testUnsafeFabricsReferred() {
        for problem in Problem.allCases {
            XCTAssertTrue(RepairCatalog.guide(problem,fabric:.technical).referral)
            XCTAssertTrue(RepairCatalog.guide(problem,fabric:.delicate).referral)
        }
        XCTAssertTrue(RepairCatalog.guide(.hole,fabric:.knit).referral)
        XCTAssertFalse(RepairCatalog.guide(.hole,fabric:.woven).referral)
    }
    func testNoInterstitialBeforeEveryThirdAndTwentyMinutes() {
        XCTAssertFalse(AdPolicy.allowInterstitial(completedCount:0,elapsed:1200))
        XCTAssertFalse(AdPolicy.allowInterstitial(completedCount:3,elapsed:1199))
        XCTAssertFalse(AdPolicy.allowInterstitial(completedCount:4,elapsed:1200))
        XCTAssertTrue(AdPolicy.allowInterstitial(completedCount:3,elapsed:1200))
    }
    func testProcessedDebugPlistContainsOnlySampleAdIDs() {
        #if DEBUG
        for (key, value) in AdConfig.samples {
            XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey:key) as? String,value)
            XCTAssertEqual(AdConfig.id(key),value)
        }
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey:"GADDelayAppMeasurementInit") as? Bool,true)
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey:"ProductionAdsEnabled") as? Bool,false)
        #endif
    }
    func testAdIDValidation() {
        XCTAssertTrue(AdConfig.valid("ca-app-pub-3940256099942544/2435281174",separator:"/"))
        XCTAssertFalse(AdConfig.valid("placeholder",separator:"/"))
    }
    @MainActor func testLocalProjectRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = directory.appendingPathComponent("projects.json")
        defer{try? FileManager.default.removeItem(at:directory)}
        let store = ProjectStore(file:file)
        var project = RepairProject(title:"Favorite jeans",garment:.jeans,fabric:.woven,problem:.hole,before:Data([1,2,3]))
        project.checked.insert(0)
        store.save(project)
        XCTAssertFalse(store.saveError)
        let reopened = ProjectStore(file:file)
        XCTAssertEqual(reopened.projects.first,project)
        reopened.remove(project.id)
        XCTAssertTrue(ProjectStore(file:file).projects.isEmpty)
    }
    func testAISelectionNeverLeavesUncheckedCatalog() async {
        var project = RepairProject(title:"Hem",garment:.shirt,fabric:.woven,problem:.hem)
        project.checked.insert(0)
        let result = await LocalAI.focus(for:project)
        XCTAssertTrue(project.guide.steps.indices.contains(result.index))
        XCTAssertFalse(project.checked.contains(result.index))
    }
}
