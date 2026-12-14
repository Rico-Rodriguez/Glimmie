import SwiftUI

/// Only moisture animates during drying, not the art or reveal mask.
struct WaterPaintDampOverlay: View {
    let trail: WaterPaintDampTrail
    let footprint: CGSize

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
            Canvas { ctx, _ in
                let now = ProcessInfo.processInfo.systemUptime
                for deposit in trail.deposits {
                    guard let pose = WaterPaintDampTrail.pose(age: now - deposit.time) else { continue }
                    var paper = ctx
                    paper.translateBy(x: deposit.point.x, y: deposit.point.y)
                    paper.scaleBy(x: footprint.width * pose.spread, y: footprint.height * pose.spread)
                    let edge = Path(ellipseIn: CGRect(x: -0.5, y: -0.5, width: 1, height: 1))
                    paper.fill(edge, with: .radialGradient(
                        Gradient(stops: [.init(color: .clear, location: 0.36),
                                         .init(color: Color(hex: 0x559EBD).opacity(pose.moisture), location: 0.74),
                                         .init(color: Color(hex: 0xB0E2EC).opacity(pose.moisture * 0.6), location: 0.9),
                                         .init(color: .clear, location: 1)]),
                        center: .zero, startRadius: 0, endRadius: 0.5))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Gloss only at the live brush tip. The dry reveal remains exactly the mask.
struct WaterPaintWetEdge: View {
    let footprint: CGSize
    let direction: Double
    let reduced: Bool
    var pigment: UInt32 = 0x7DCBE2

    var body: some View {
        Canvas { ctx, size in
            var ink = ctx
            ink.translateBy(x: size.width / 2, y: size.height / 2)
            ink.scaleBy(x: size.width, y: size.height)
            if !reduced {
                let lip = Path(ellipseIn: CGRect(x: -0.5, y: -0.5, width: 1, height: 1))
                ink.fill(lip, with: .radialGradient(
                    Gradient(stops: [.init(color: .clear, location: 0.59),
                                     .init(color: Color(hex: pigment).opacity(0.32), location: 0.80),
                                     .init(color: .clear, location: 1)]),
                    center: .zero, startRadius: 0, endRadius: 0.5
                ))
            }
            let angle = direction.isFinite ? direction : -.pi / 4
            var glint = Path()
            glint.addArc(center: .zero, radius: 0.39, startAngle: .radians(angle - 0.52),
                         endAngle: .radians(angle + 0.52), clockwise: false)
            ink.stroke(glint, with: .color(Color(hex: 0xEFFAFF)),
                       style: StrokeStyle(lineWidth: 0.025, lineCap: .round))
        }
        .frame(width: footprint.width, height: footprint.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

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
                Capsule()
                    .fill(Color(red: 0.72, green: 0.90, blue: 0.97))
                    .frame(width: d * 0.08, height: d * 0.18)
                    .rotationEffect(.degrees(-34))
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
