import SwiftUI
import UIKit

extension Color {
    static let pine = Color(red: 0.12, green: 0.31, blue: 0.26)
    static let fern = Color(red: 0.39, green: 0.63, blue: 0.49)
    static let paper = Color(red: 0.97, green: 0.96, blue: 0.92)
    static let clay = Color(red: 0.89, green: 0.40, blue: 0.30)
}
struct PaperCard: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.pine.opacity(0.10)))
    }
}
extension View { func paperCard() -> some View { modifier(PaperCard()) } }
struct PineButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity).padding(16).foregroundStyle(.white).background(Color.pine, in: RoundedRectangle(cornerRadius: 16)).opacity(configuration.isPressed ? 0.75 : 1)
    }
}
func compressedImage(_ image: UIImage) -> Data? {
    let size = image.size
    guard size.width > 0, size.height > 0 else { return nil }
    let factor = min(1, 1200 / max(size.width, size.height))
    let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
    let resized = CGSize(width: size.width * factor, height: size.height * factor)
    let renderer = UIGraphicsImageRenderer(size: resized, format: format)
    return renderer.image { context in
        UIColor.white.setFill(); context.fill(CGRect(origin: .zero, size: resized))
        image.draw(in: CGRect(origin: .zero, size: resized))
    }.jpegData(compressionQuality: 0.78)
}

/// Shared visual identity for the studio, settings and exported project summaries.
/// The decorative mark is hidden from VoiceOver because adjacent text names the app.
struct BrandMark: View {
    let size: CGFloat
    var body: some View {
        Image("BrandMark")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.235, style: .continuous))
            .accessibilityHidden(true)
    }
}
