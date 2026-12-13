import SwiftUI

/// Every rendered control is routed through one bounded strip. Menus replace the
/// live strip; they never stack extra choices over the hero.
enum CharacterChoiceBudget {
    static let maximum = 4
    static let pageSize = 2

    static func page(_ index: Int, count: Int) -> Range<Int> {
        let total = max(0, count)
        let start = min(max(0, index), max(0, (total - 1) / pageSize)) * pageSize
        return start..<min(total, start + pageSize)
    }
}

struct CharacterChoice {
    let label: String
    let picture: AnyView
    let perform: () -> Void

    init(_ label: String, _ icon: String, tint: Color = Theme.ink, action: @escaping () -> Void) {
        self.init(label, action: action) {
            ChromeIcon(name: icon, size: 42).foregroundStyle(tint)
        }
    }

    init<V: View>(_ label: String, action: @escaping () -> Void, @ViewBuilder picture: () -> V) {
        self.label = label
        self.picture = AnyView(picture())
        self.perform = action
    }
}

/// This cue is informational, not a second call to action.
struct CharacterGoalChip<Picture: View>: View {
    let label: String
    let picture: () -> Picture

    init(label: String, @ViewBuilder picture: @escaping () -> Picture) {
        self.label = label
        self.picture = picture
    }

    var body: some View {
        picture()
            .frame(width: 44, height: 38)
            .padding(.horizontal, 5)
            .background(Capsule().fill(Theme.cream.opacity(0.9)))
            .overlay(Capsule().strokeBorder(Theme.blush, lineWidth: 2))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .allowsHitTesting(false)
    }
}

struct CharacterChoiceStrip: View {
    let choices: [CharacterChoice]
    var primary = 0
    var tile: CGFloat = 102
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revision = 0
    @State private var muted = false

    init(choices: [CharacterChoice], primary: Int = 0, tile: CGFloat = 102) {
        self.choices = choices
        self.primary = primary
        self.tile = tile
    }

    private var signature: String { choices.prefix(CharacterChoiceBudget.maximum).map(\.label).joined() + String(primary) + ":" + String(revision) }

    var body: some View {
        HStack(spacing: 13) {
            ForEach(Array(choices.prefix(CharacterChoiceBudget.maximum).enumerated()), id: \.offset) { index, choice in
                let guided = index == primary
                Button {
                    revision += 1
                    choice.perform()
                } label: {
                    let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                    ZStack {
                        shape.fill(guided ? Theme.cream : Theme.cream.opacity(muted ? 0.46 : 0.78))
                        choice.picture
                            .opacity(muted && !guided ? 0.72 : 1)
                            .padding(12)
                            .accessibilityHidden(true)
                    }
                    .frame(width: tile, height: tile)
                    .overlay(shape.strokeBorder(Theme.blush.opacity(muted && !guided ? 0.48 : 1), lineWidth: 2.5))
                    .overlay {
                        if guided {
                            TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { clock in
                                let wave = reduceMotion ? 1 : 0.73 + 0.27 * sin(clock.date.timeIntervalSinceReferenceDate * 5.0)
                                shape.strokeBorder(Theme.lemonShade.opacity(wave), lineWidth: 5)
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(Squish())
                .accessibilityLabel(choice.label)
                .accessibilityIdentifier(guided ? "simplicity.nextTap" : "simplicity.choice.\(index)")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(Theme.oat.opacity(muted ? 0.32 : 0.72)))
        .task(id: signature) {
            muted = false
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) { muted = true }
        }
    }
}

struct CharacterChoicePage: View {
    let choices: [CharacterChoice]
    let back: () -> Void
    var tile: CGFloat = 102
    @State private var page = 0

    init(choices: [CharacterChoice], back: @escaping () -> Void, tile: CGFloat = 102) {
        self.choices = choices
        self.back = back
        self.tile = tile
    }

    var body: some View {
        let visible = CharacterChoiceBudget.page(page, count: choices.count)
        var items = visible.map { choices[$0] }
        let canAdvance = choices.count > CharacterChoiceBudget.pageSize
        if canAdvance {
            items.append(CharacterChoice("More choices", "ellipsis") {
                page = visible.upperBound < choices.count ? visible.upperBound / CharacterChoiceBudget.pageSize : 0
            })
        }
        items.append(CharacterChoice("Back", "arrow.left", action: back))
        return CharacterChoiceStrip(choices: items, tile: tile)
    }
}
