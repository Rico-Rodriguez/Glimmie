import SwiftUI

/// The generator places the chin at (512, 538). One rig moves it and
/// every wearable to the top of the new short neck. The wardrobe stays
/// planted. A 360-unit crown becomes 241 units above 365 units of body.
enum DressUpFace {
    static let scale: CGFloat = 0.67
    static let head = CGAffineTransform(translationX: 512, y: 514)
        .scaledBy(x: scale, y: scale).translatedBy(x: -512, y: -538)

    static func isHead(_ category: String) -> Bool {
        switch category {
        case "hairBack", "hairFront", "face", "eyes", "special", "brows",
             "mouth", "nose", "cheeks", "makeup", "hat", "earrings", "glasses":
            return true
        default:
            return false
        }
    }

    /// Warm lower plane, tiny nose, translucent cheek ink and mouth.
    /// In SKIN order, matched against the approved eight-swatch strip.
    private struct Tone {
        let shade, nose, cheek, mouth: RGB
        init(_ s: String, _ n: String, _ c: String, _ m: String) {
            shade = RGB(hex: s); nose = RGB(hex: n)
            cheek = RGB(hex: c); mouth = RGB(hex: m)
        }
    }
    private static let tones = [
        Tone("#FCD0BD", "#E2857E", "#F48B84", "#994C45"),
        Tone("#F8BDA4", "#DF8068", "#F48274", "#994C45"),
        Tone("#EDAA84", "#D37557", "#F37669", "#90413B"),
        Tone("#D98D65", "#C36D51", "#F06C60", "#893C36"),
        Tone("#BF7350", "#AD563E", "#FA7565", "#80342B"),
        Tone("#9D573D", "#813B2D", "#FF8873", "#6C302C"),
        Tone("#773F30", "#E69D74", "#FF8977", "#562829"),
        Tone("#582F27", "#E29570", "#FFA084", "#43212A")
    ]
    private static let deepNavy = RGB(hex: "#202D42")
    private static let cocoa = RGB(hex: "#5B534C")
    private static let tongue = RGB(hex: "#F28E83")

    /// Shared by both manifests, including Salon/Spa's legacy-layer consumers.
    static func inks(_ category: String, tone: Int, base: RGB) -> (main: RGB, accent: RGB)? {
        let swatch = tones[safe: tone] ?? tones[1]
        switch category {
        case "face": return (swatch.shade, swatch.nose)
        case "eyes", "special": return ((tone >= 6 ? deepNavy : Shades.ink).mix(base, 0.10), Shades.white)
        case "brows": return (base.mix(tone >= 5 ? swatch.mouth : cocoa, 0.68), cocoa)
        case "nose": return (swatch.nose, swatch.shade)
        case "cheeks": return (swatch.cheek, swatch.nose)
        case "mouth": return (swatch.mouth, tongue)
        default: return nil
        }
    }
}
