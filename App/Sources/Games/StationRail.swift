import SwiftUI

/// The three station games draw and hit-test in a centered 1024 × 834 canvas.
/// Use the excess width when available, without rescaling the play surface.
struct StationRailLayout {
    let vertical: Bool
    let side: CGFloat
    let center: CGPoint
    let gap: CGFloat
    let inset: CGFloat

    init(size: CGSize) {
        let map = GameStageMap(size: size)
        let wideSide = max(48, min(96, 108 * map.scale))
        // Use the whole side gutter before squeezing the stations into the header.
        // Four abbreviated station pictures were under 40 physical points on phones.
        let fitsBeside = map.origin.x >= wideSide + 28
        vertical = fitsBeside
        side = fitsBeside ? wideSide : max(48, 80 * map.scale)
        gap = fitsBeside ? 10 : 9 * map.scale
        inset = fitsBeside ? 7 : 6 * map.scale
        // Compact header leaves Home and stickers on the left and counters on the right.
        center = fitsBeside
            ? CGPoint(x: map.origin.x / 2, y: size.height / 2)
            : map.screen(CGPoint(x: 389, y: 51))
    }
}

/// A single mounted tray, sized in screen points outside the scene transform.
struct StationRail<Content: View>: View {
    @ViewBuilder var items: (CGFloat) -> Content

    var body: some View {
        GeometryReader { geo in
            let rail = StationRailLayout(size: geo.size)
            let stack = rail.vertical
                ? AnyLayout(VStackLayout(spacing: rail.gap))
                : AnyLayout(HStackLayout(spacing: rail.gap))
            GameTrayCard(cornerRadius: rail.side * 0.32, paddingH: rail.inset, paddingV: rail.inset) {
                stack { items(rail.side) }
            }
            .fixedSize()
            .position(rail.center)
        }
    }
}

struct StationTile<Picture: View>: View {
    let side: CGFloat
    let selected: Bool
    let label: String
    var wanted = false
    var complete = false
    let action: () -> Void
    @ViewBuilder var picture: () -> Picture

    var body: some View {
        Button(action: action) {
            GameDockTile(size: side, selected: selected,
                         tint: wanted ? Theme.lemonWash : Theme.cream, cornerRadius: side * 0.25) {
                picture().frame(width: side * 0.86, height: side * 0.86)
            }
            .overlay(alignment: .topTrailing) {
                if selected || wanted || complete {
                    ChromeIcon(name: wanted ? "heart.fill" : (selected ? "chevron.right" : "checkmark"),
                               size: side * 0.18)
                        .foregroundStyle(Theme.cream)
                        .frame(width: side * 0.29, height: side * 0.29)
                        .background(Circle().fill(wanted ? Theme.berryShade : (selected ? Theme.ink : Theme.eucalyptusShade)))
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                if wanted {
                    RoundedRectangle(cornerRadius: side * 0.25)
                        .strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 3, dash: [6, 3]))
                        .padding(3)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityValue(wanted ? "Requested" : (complete ? "Complete" : ""))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
