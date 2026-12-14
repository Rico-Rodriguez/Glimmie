import Foundation

/// Speak recognizable swatch names rather than renderer keys or numeric hex.
/// Nearby shades can share a name; callers also expose their palette position.
enum AccessColor {
    private static let swatches: [(String, RGB)] = [
        ("Black", RGB(hex: "12131B")), ("Charcoal", RGB(hex: "3C4251")),
        ("Gray", RGB(hex: "83848A")), ("Silver", RGB(hex: "C4C6CA")),
        ("White", RGB(hex: "FFFFFF")), ("Cream", RGB(hex: "FFF2D8")),
        ("Red", RGB(hex: "F32735")), ("Cherry", RGB(hex: "B52F48")),
        ("Rose", RGB(hex: "D96F86")), ("Pink", RGB(hex: "FFA3C7")),
        ("Blush", RGB(hex: "FBD2CC")), ("Coral", RGB(hex: "F17A66")),
        ("Orange", RGB(hex: "FF8A22")), ("Peach", RGB(hex: "FFBF90")),
        ("Gold", RGB(hex: "E4AE36")), ("Yellow", RGB(hex: "FFEF62")),
        ("Lime", RGB(hex: "B5DB47")), ("Green", RGB(hex: "29A548")),
        ("Forest green", RGB(hex: "285F3C")), ("Sage", RGB(hex: "8FB38C")),
        ("Mint", RGB(hex: "9DE3BE")), ("Teal", RGB(hex: "278D8C")),
        ("Turquoise", RGB(hex: "41DACA")), ("Aqua", RGB(hex: "94E4EF")),
        ("Sky blue", RGB(hex: "95C4F4")), ("Blue", RGB(hex: "2869EC")),
        ("Navy blue", RGB(hex: "263963")), ("Periwinkle", RGB(hex: "9199ED")),
        ("Purple", RGB(hex: "8D43C9")), ("Lavender", RGB(hex: "C9AEED")),
        ("Magenta", RGB(hex: "E524C0")), ("Plum", RGB(hex: "6D345F")),
        ("Brown", RGB(hex: "805037")), ("Dark brown", RGB(hex: "40241D")),
        ("Caramel", RGB(hex: "AF7048")), ("Tan", RGB(hex: "D5A87D"))
    ]

    static func name(hex: String) -> String {
        let value = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard value.count == 6, value.allSatisfy({ $0.isHexDigit }),
              UInt32(value, radix: 16) != nil else { return "Custom color" }
        return name(rgb: RGB(hex: value))
    }

    static func name(rgb: RGB) -> String {
        guard rgb.r.isFinite, rgb.g.isFinite, rgb.b.isFinite else { return "Custom color" }
        func distance(_ other: RGB) -> Double {
            let r = rgb.r - other.r, g = rgb.g - other.g, b = rgb.b - other.b
            return 2 * r * r + 3 * g * g + 2 * b * b
        }
        return swatches.min { distance($0.1) < distance($1.1) }?.0 ?? "Custom color"
    }

    static func words(_ key: String) -> String {
        var spoken = ""
        var previous: Character?
        for c in key {
            guard c.isLetter || c.isNumber else {
                if !spoken.isEmpty && spoken.last != " " { spoken.append(" ") }
                previous = nil
                continue
            }
            if let previous, (c.isUppercase && previous.isLowercase) || c.isNumber != previous.isNumber {
                spoken.append(" ")
            }
            spoken.append(c)
            previous = c
        }
        return spoken.trimmingCharacters(in: .whitespaces)
    }
}
