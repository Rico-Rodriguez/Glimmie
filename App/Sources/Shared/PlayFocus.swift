import SwiftUI

/// Always use original indices for selection, gestures and artwork. A page turn
/// replaces its siblings in place so two pages never slide through each other.
enum ChoicePage {
    static func indices(_ count: Int, page: Int, limit: Int = 3) -> [Int] {
        guard count > 0, limit > 0 else { return [] }
        let start = max(0, page) % pages(count, limit: limit) * limit
        return Array(start..<min(start + limit, count))
    }

    static func pages(_ count: Int, limit: Int = 3) -> Int {
        max(1, (count + limit - 1) / limit)
    }
}

struct MoreChoices: View {
    @Binding var page: Int
    let count: Int
    var limit = 3
    var size: CGFloat = 68

    var body: some View {
        let pages = ChoicePage.pages(count, limit: limit)
        if pages > 1 {
            Button {
                Sound.shared.tap()
                page = (page + 1) % pages
            } label: {
                ChromeIcon(name: "chevron.right", size: size * 0.44)
                    .foregroundStyle(Theme.ink)
                    .frame(width: size, height: size)
                    .background(Circle().fill(Theme.cream))
                    .overlay(Circle().strokeBorder(Theme.blush, lineWidth: 3))
                    .paperLedge()
            }
            .buttonStyle(Squish())
            .accessibilityLabel("More choices")
            .accessibilityValue("Page \(page % pages + 1) of \(pages)")
        }
    }
}

extension View {
    func nextCue(_ active: Bool = true, radius: CGFloat = 24) -> some View {
        overlay {
            if active {
                NextOutline(radius: radius)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    func quietChrome() -> some View { modifier(QuietChrome()) }
}

private struct NextOutline: View {
    @Environment(\.accessibilityReduceMotion) private var still
    let radius: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: still)) { tick in
            let wave = still ? 1 : 0.5 + 0.5 * sin(tick.date.timeIntervalSinceReferenceDate * 4)
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(Theme.lemonShade, lineWidth: 3 + CGFloat(wave) * 3)
                .padding(-3)
                .opacity(0.55 + wave * 0.45)
        }
    }
}

private struct QuietChrome: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var solid
    @State private var awake = true
    @State private var interaction = 0

    func body(content: Content) -> some View {
        content
            .opacity(awake || solid ? 1 : 0.36)
            .animation(.easeOut(duration: awake ? 0.12 : 0.55), value: awake)
            .simultaneousGesture(TapGesture().onEnded { interaction += 1 })
            .task(id: interaction) {
                awake = true
                do { try await Task.sleep(nanoseconds: 2_600_000_000) }
                catch { return }
                awake = false
            }
    }
}
