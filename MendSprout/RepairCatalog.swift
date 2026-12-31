import Foundation

enum Garment: String, CaseIterable, Codable, Identifiable {
    case jeans = "Jeans", shirt = "Shirt", knit = "Knitwear", trousers = "Trousers", jacket = "Jacket", other = "Other"
    var id: String { rawValue }
}
enum Fabric: String, CaseIterable, Codable, Identifiable {
    case woven = "Woven cotton / denim", knit = "Stretch knit", delicate = "Delicate / unknown", technical = "Protective / technical"
    var id: String { rawValue }
}
enum Problem: String, CaseIterable, Codable, Identifiable {
    case seam = "Open seam", button = "Missing button", hem = "Loose hem", hole = "Small hole", snag = "Pulled thread", upcycle = "Creative upcycle"
    var id: String { rawValue }
    var symbol: String {
        switch self { case .seam: return "point.topleft.down.to.point.bottomright.curvepath"; case .button: return "circle.grid.2x2.fill"; case .hem: return "scissors"; case .hole: return "square.dashed"; case .snag: return "scribble"; case .upcycle: return "sparkles" }
    }
}
struct Guide: Equatable {
    let name: String
    let time: String
    let tools: [String]
    let steps: [String]
    let caution: String
    let ideas: [String]
    var referral: Bool = false
}
enum RepairCatalog {
    static func guide(_ problem: Problem, fabric: Fabric) -> Guide {
        if fabric == .technical || fabric == .delicate || (fabric == .knit && problem == .hole) {
            return Guide(name: "Get the right repair", time: "5 min assessment", tools: ["Care label", "Good light"], steps: ["Check the care label and look at the damaged area without pulling it.", "Photograph both sides of the damage and note the fabric.", "For technical, protective, delicate or unraveling knit fabric, consult a qualified repairer before stitching or applying heat."], caution: "Do not depend on a home repair for protective clothing, waterproof gear or climbing equipment. Do not cut a snag or apply heat to unknown fibers.", ideas: [], referral: true)
        }
        let common = "Take the garment off first. Keep needles and scissors away from children and pets. Do not attempt these repairs on garments for children aged three or younger, or safety-critical clothing. Follow the care label; test stitches in an inconspicuous area."
        switch problem {
        case .seam:
            return Guide(name: "Close a small open seam", time: "15–25 min", tools: ["Hand sewing needle","Matching thread","Fabric clips","Small scissors"], steps: ["Turn the garment inside out and check that the fabric itself is intact.", "Align the original seam edges and hold with clips.", fabric == .knit ? "Use small, slightly loose backstitches along the original seam line, avoiding stretching or puckering the knit." : "Thread the needle and use small backstitches along the original seam line, overlapping sound stitches at both ends.", "Tie off securely on the inside. Remove clips and gently check that the repaired seam lies flat."], caution: common, ideas: ["Add a contrasting decorative stitch on a sound nearby seam.", "Use a coordinating thread for an understated finish."])
        case .button:
            return Guide(name: "Replace a sew-through button", time: "10–15 min", tools: ["Matching sew-through button","Needle","Thread","Small scissors"], steps: ["Choose a button that matches the original size, hole spacing and buttonhole.", "Mark its position before removing loose old thread.", "Thread a needle, anchor it on the inside, and pass thread through the button holes several times without pulling the fabric tight.", "For a thicker garment, wrap thread gently around the stitches beneath the button to give it room. Tie off on the inside and test the closure."], caution: common + " This guide is not for riveted jeans buttons or snap fasteners.", ideas: ["Replace all compatible buttons with a matching vintage set.", "Use a subtle contrasting thread as an accent."])
        case .hem:
            return Guide(name: "Secure a loosened hem", time: "20–30 min", tools: ["Needle","Matching thread","Fabric clips"], steps: ["Check the original hem fold and remove only loose thread.", "Refold along the existing crease and support with clips.", fabric == .knit ? "Use small relaxed catch stitches on the inside. Keep the hem flexible and avoid stretching it." : "Take tiny bites of outer fabric and then the folded hem, loosely securing the fold so stitches are hard to see.", "Tie off, remove clips and check the outside before wearing."], caution: common, ideas: ["Add a narrow decorative edge away from the original hem.", "Try a contrasting stitch on a fabric scrap before embellishing."])
        case .hole:
            return Guide(name: "Patch a small woven fabric hole", time: "25–40 min", tools: ["Washable fabric scrap of similar weight","Needle","Thread","Clips","Scissors"], steps: ["Check that the surrounding fabric is strong and the hole is small; avoid high-stress areas.", "Separate garment layers so you do not sew them together. Cut a patch from compatible scrap fabric that extends beyond the worn area on all sides.", "Fold the patch edges under, place over the hole on the inside or outside and clip in position.", "Secure the edge with small even stitches into sound fabric. Add rows of loose running stitch across the patch if useful.", "Tie off and check for loose edges. Wash according to both fabrics’ care labels."], caution: common, ideas: ["Use a geometric patch from leftover denim.", "Try parallel rows of contrasting visible-mending stitches.", "Combine two small compatible fabric scraps into a color-block patch."])
        case .snag:
            return Guide(name: "Tidy a pulled thread", time: "5–10 min", tools: ["Blunt embroidery needle","Good light"], steps: ["Lay the garment flat and avoid pulling the loop.", "Check whether the yarn is intact and the damage is only a single snag.", "Use a blunt needle to guide the loop through to the reverse without cutting it. Gently massage the surrounding fabric to redistribute slack.", "Stop if the fabric unravels, the yarn is broken or resistance increases. Seek a repairer for fragile knits."], caution: common + " Never cut the snag.", ideas: ["Keep the result invisible with matching thread if a repairer advises it."])
        case .upcycle:
            return Guide(name: "Make a removable fabric accent", time: "25–45 min", tools: ["Compatible fabric scrap","Needle","Thread","Scissors"], steps: ["Choose a sound garment and a low-stress area for a small accent patch.", "Sketch a simple shape on a fabric scrap and check color and wash compatibility.", "Cut the scrap shape with enough extra fabric to fold the raw edges under.", "Separate garment layers. Temporarily baste the shape in position and check the look before making permanent stitches.", "Secure the folded edges with small running stitches. Tie off and inspect the back for loose thread."], caution: common, ideas: ["Try stacked circles in tonal colors.", "Create a small leaf silhouette with a contrast stitch.", "Use a retired pocket as a decorative patch if the cloth is sound."])
        }
    }
}
struct RepairProject: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var garment: Garment
    var fabric: Fabric
    var problem: Problem
    var notes = ""
    var before: Data?
    var after: Data?
    var checked: Set<Int> = []
    var complete = false
    var created = Date()
    var guide: Guide { RepairCatalog.guide(problem, fabric: fabric) }
}

struct AdPolicy {
    static func allowInterstitial(completedCount: Int, elapsed: TimeInterval) -> Bool {
        completedCount > 0 && completedCount.isMultiple(of: 3) && elapsed >= 1200
    }
}
