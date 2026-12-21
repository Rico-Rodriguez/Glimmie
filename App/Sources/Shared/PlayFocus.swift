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

    static func moving(_ page: Int, by delta: Int, pages: Int) -> Int {
        let total = max(1, pages)
        return ((page + delta) % total + total) % total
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
            HStack(spacing: 5) {
                direction(-1, pages: pages)
                direction(1, pages: pages)
            }
        }
    }

    private func direction(_ delta: Int, pages: Int) -> some View {
        let side = max(46, size * 0.72)
        return Button {
            Sound.shared.tap()
            page = ChoicePage.moving(page, by: delta, pages: pages)
        } label: {
            ChromeIcon(name: delta < 0 ? "chevron.left" : "chevron.right", size: side * 0.48)
                .foregroundStyle(Theme.cream)
                .frame(width: side, height: size)
                .background(Capsule().fill(Theme.ink))
                .overlay(Capsule().strokeBorder(Theme.cream, lineWidth: 3))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(delta < 0 ? "Previous choices" : "Next choices")
        .accessibilityValue("Page \(page % pages + 1) of \(pages)")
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

    func roomHome(_ leave: @escaping () -> Void) -> some View {
        overlay(alignment: .topLeading) {
            HomeButton(size: 50, action: leave).padding(10)
        }
    }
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
