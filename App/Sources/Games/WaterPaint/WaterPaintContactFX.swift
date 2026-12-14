import SwiftUI

/// A small local water response, not a trail. Keep one instance at the most
/// recent touch point; restart with a fresh identity on a new contact.
struct WaterPaintContactFX: View {
    let diameter: CGFloat
    let reduceMotion: Bool
    @State private var seated = false

    static func safeDiameter(_ diameter: CGFloat) -> CGFloat {
        diameter.isFinite ? min(120, max(12, diameter)) : 28
    }

    var body: some View {
        let d = Self.safeDiameter(diameter)
        ZStack {
            Circle()
                .fill(Color(red: 0.59, green: 0.86, blue: 0.97))
                .frame(width: d * 0.28, height: d * 0.28)
                .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
            if !reduceMotion {
                Circle()
                    .fill(Color(red: 0.50, green: 0.79, blue: 0.94))
                    .frame(width: d * 0.13, height: d * 0.13)
                    .offset(x: seated ? d * 0.40 : d * 0.20, y: seated ? -d * 0.32 : -d * 0.12)
                Image(systemName: "sparkle")
                    .font(.system(size: d * 0.22, weight: .semibold))
                    .foregroundStyle(.white)
                    .offset(x: seated ? -d * 0.38 : -d * 0.19, y: -d * 0.22)
            }
        }
        .frame(width: d, height: d)
        .scaleEffect(seated ? 0 : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.24)) { seated = true }
        }
    }
}
